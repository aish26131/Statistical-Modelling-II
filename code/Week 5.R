# Week 5 - Residuals and diagnostics
# Enhanced diagnostics for Week 4 injury and Week 3 win models; base R only.
# Run from repository root; writes outputs/Week 5* only. No data are modified.
# Run from repository root. Put the course CSVs there, or supply paths:
# Rscript "code/Week 5.R" "path/to/league_players.csv" "path/to/ashford_matches.csv"
args <- commandArgs(trailingOnly = TRUE)
find_data <- function(candidates, i) {
  path <- if (length(args) >= i) args[i] else candidates[file.exists(candidates)][1]
  if (is.na(path) || !file.exists(path)) stop("Missing course CSV: ", candidates[1])
  path
}
players <- read.csv(find_data(c("league_players.csv", "league_players (2).csv"), 1))
matches <- read.csv(find_data(c("ashford_matches.csv", "ashford_matches (1).csv"), 2))
stopifnot(nrow(players) == 620, nrow(matches) == 46,
          all(c("injured", "training_load", "team", "position", "age", "prev_injuries") %in% names(players)),
          all(c("goals_scored", "goals_conceded", "home_away", "opponent_rank") %in% names(matches)),
          !anyNA(players), !anyNA(matches), all(players$injured %in% 0:1),
          all(players$training_load %in% 1:5), !anyDuplicated(players), !anyDuplicated(matches))
players$data_row <- seq_len(nrow(players))
matches$data_row <- seq_len(nrow(matches))
matches$home_away <- factor(matches$home_away, levels = c("Away", "Home"))
stopifnot(!anyNA(matches$home_away), all(table(matches$opponent_rank, matches$home_away) == 1))
stopifnot(length(unique(matches$opponent_rank)) == 23,
          all(matches$opponent_rank %in% 1:24),
          all(matches$goals_scored >= 0 & matches$goals_scored %% 1 == 0),
          all(matches$goals_conceded >= 0 & matches$goals_conceded %% 1 == 0))
matches$win <- as.integer(matches$goals_scored > matches$goals_conceded)
dir.create("outputs", showWarnings = FALSE)

# Exact model specifications from Weeks 4 and 3 respectively.
injury_model <- glm(injured ~ training_load, family = binomial, data = players)
win_model <- glm(win ~ opponent_rank + home_away, family = binomial, data = matches)

# Shared diagnostics: k includes intercept. Thresholds are screening rules only.
get_diagnostics <- function(model, data) {
  n <- nobs(model); k <- model$rank
  stopifnot(model$converged, !isTRUE(model$boundary), all(is.finite(coef(model))),
            all(fitted(model) > 0 & fitted(model) < 1))
  data.frame(data, fitted = fitted(model),
             pearson = residuals(model, type = "pearson"),
             deviance = residuals(model, type = "deviance"),
             std_pearson = rstandard(model, type = "pearson"),
             std_deviance = rstandard(model, type = "deviance"),
             leverage = hatvalues(model), cook = cooks.distance(model),
             high_leverage = hatvalues(model) > 2*k/n,
             high_cook = cooks.distance(model) > 8/(n-2*k),
             high_cook_4n = cooks.distance(model) > 4/n)
}
model_stats <- function(model, d) {
  y <- model.response(model.frame(model)); n <- nobs(model); k <- model$rank
  c(n = n, k = k, residual_df = df.residual(model),
    deviance = deviance(model), AIC = AIC(model), BIC = BIC(model),
    converged = as.integer(model$converged), min_fitted = min(d$fitted), max_fitted = max(d$fitted),
    McFadden_R2 = 1 - as.numeric(logLik(model))/as.numeric(logLik(update(model, . ~ 1))),
    pearson = sum(d$pearson^2), pearson_ratio = sum(d$pearson^2)/df.residual(model),
    brier = mean((y-d$fitted)^2), null_brier = mean((y-mean(y))^2),
    leverage_cutoff = 2*k/n, high_leverage = sum(d$high_leverage),
    max_leverage = max(d$leverage), cook_cutoff = 8/(n-2*k),
    high_cook = sum(d$high_cook), high_cook_4n = sum(d$high_cook_4n),
    max_cook = max(d$cook), std_deviance_over_2 = sum(abs(d$std_deviance)>2),
    std_pearson_over_2 = sum(abs(d$std_pearson)>2),
    std_deviance_over_3 = sum(abs(d$std_deviance)>3),
    high_both = sum(d$high_cook & d$high_leverage))
}
# Wald intervals, matching Week 4. Odds ratios are not probability ratios.
get_or <- function(model, label) {
  b <- coef(model); se <- sqrt(diag(vcov(model)))
  data.frame(sample = label, n = nobs(model), term = names(b),
             odds_ratio = unname(exp(b)), lower_95 = unname(exp(b-1.96*se)),
             upper_95 = unname(exp(b+1.96*se)),
             p_value = unname(2*pnorm(-abs(b/se))))
}
inj <- get_diagnostics(injury_model, players)
win <- get_diagnostics(win_model, matches)
metrics <- rbind(injury = model_stats(injury_model, inj), win = model_stats(win_model, win))
write.csv(metrics, "outputs/Week 5 diagnostics summary.csv")
write.csv(inj, "outputs/Week 5 injury residuals.csv", row.names = FALSE)
write.csv(win, "outputs/Week 5 win residuals.csv", row.names = FALSE)

# A. Grouped goodness-of-fit: only five distinct training load values.
# Expected injury count at level 1 is small; chi-square p-values are approximate.
g <- data.frame(training_load = 1:5,
                n = as.vector(table(players$training_load)),
                observed = as.vector(tapply(players$injured, players$training_load, sum)))
g$probability <- predict(injury_model, newdata = g, type = "response")
g$expected <- g$n*g$probability
g$observed_rate <- g$observed/g$n
g$grouped_pearson <- (g$observed-g$expected)/sqrt(g$n*g$probability*(1-g$probability))
X2 <- sum(g$grouped_pearson^2)
gof <- c(Pearson = X2, df = nrow(g)-injury_model$rank,
         p_approx = pchisq(X2, df = nrow(g)-injury_model$rank, lower.tail = FALSE))
# Wilson intervals for observed proportions (descriptive, assuming independent players).
z <- qnorm(.975); den <- 1 + z^2/g$n
center <- (g$observed_rate + z^2/(2*g$n))/den
half <- z*sqrt(g$observed_rate*(1-g$observed_rate)/g$n + z^2/(4*g$n^2))/den
g$observed_lower <- center-half; g$observed_upper <- center+half
write.csv(g, "outputs/Week 5 injury calibration.csv", row.names = FALSE)

# Parametric bootstrap of grouped Pearson statistic. Simulate independent binomial
# counts at the five fixed predictor levels and refit each simulated dataset.
# Grouped counts are exactly equivalent to simulating individual Bernoulli outcomes.
# Compare statistics only, not grouped and individual-data AIC values.
set.seed(6134)
B <- 10000L
simulate_stat <- function() {
  sim <- g
  sim$observed <- rbinom(nrow(sim), size = sim$n, prob = g$probability)
  fit <- glm(cbind(observed, n-observed) ~ training_load, family = binomial, data = sim)
  if (!fit$converged || isTRUE(fit$boundary) || any(!is.finite(coef(fit))) ||
      any(fitted(fit) <= 0 | fitted(fit) >= 1)) return(NA_real_)
  sum((sim$observed - sim$n*fitted(fit))^2/(sim$n*fitted(fit)*(1-fitted(fit))))
}
boot_stat <- replicate(B, simulate_stat())
valid <- is.finite(boot_stat)
if (!all(valid)) stop("Bootstrap refit failure; inspect before interpreting results.")
exceed <- sum(boot_stat >= X2)
boot_p <- (1+exceed)/(B+1)
boot <- data.frame(B = B, seed = 6134, observed_statistic = X2,
                   exceedances = exceed, p_bootstrap = boot_p,
                   MCSE = sqrt(boot_p*(1-boot_p)/B), failed = sum(!valid))
write.csv(boot, "outputs/Week 5 bootstrap summary.csv", row.names = FALSE)
write.csv(data.frame(replicate = seq_len(B), Pearson = boot_stat),
          "outputs/Week 5 bootstrap replicates.csv", row.names = FALSE)
png("outputs/Week 5 bootstrap.png", width = 1200, height = 800, res = 140)
hist(boot_stat, breaks = 45, col = "grey80", border = "white",
     main = "Parametric bootstrap: grouped Pearson goodness of fit",
     xlab = "Refitted Pearson statistic")
abline(v = X2, col = "red", lwd = 2)
legend("topright", sprintf("Observed = %.3f; bootstrap p = %.3f", X2, boot_p),
       lwd = 2, col = "red", bty = "n")
invisible(dev.off())
# Compare constant log-odds increment with unrestricted level effects.
injury_factor <- glm(injured ~ factor(training_load), family = binomial, data = players)
injury_lrt <- anova(injury_model, injury_factor, test = "Chisq")
# Sensitivity only: retain original observations in primary model.
injury_sensitivity <- update(injury_model, data = players[!inj$high_cook, ])
injury_sensitivity_4n <- update(injury_model, data = players[!inj$high_cook_4n, ])
injury_or <- rbind(get_or(injury_model, "All players"),
                   get_or(injury_sensitivity, "Excluding Cook > 8/(n-2k)"),
                   get_or(injury_sensitivity_4n, "Excluding Cook > 4/n"))
# Bridge to final Analysis 1, same observations and Bernoulli likelihood.
# Association, not causation. Final-model diagnostics are already in group notes.
injury_adjusted <- update(injury_model, . ~ . + age + prev_injuries)
bridge_lrt <- anova(injury_model, injury_adjusted, test = "Chisq")
bridge <- data.frame(model = c("Training load only", "Adjusted: age and previous injuries"),
                     n = c(nobs(injury_model), nobs(injury_adjusted)),
                     deviance = c(deviance(injury_model), deviance(injury_adjusted)),
                     AIC = c(AIC(injury_model), AIC(injury_adjusted)),
                     BIC = c(BIC(injury_model), BIC(injury_adjusted)),
                     LR = bridge_lrt$Deviance, df_added = bridge_lrt$Df,
                     p_value = bridge_lrt[["Pr(>Chi)"]])
write.csv(bridge, "outputs/Week 5 adjusted model comparison.csv", row.names = FALSE)
write.csv(rbind(get_or(injury_model, "Unadjusted"), get_or(injury_adjusted, "Adjusted")),
          "outputs/Week 5 adjusted odds ratios.csv", row.names = FALSE)
write.csv(injury_or, "outputs/Week 5 injury sensitivity.csv", row.names = FALSE)

# B. Week 3 match-winning model. Draws and losses both count as non-wins.
# Quadratic rank term tests a departure from linearity on the logit scale.
win_quadratic <- update(win_model, . ~ . + I(opponent_rank^2))
win_lrt <- anova(win_model, win_quadratic, test = "Chisq")
model_comparison <- data.frame(comparison = c("Injury: numeric vs factor", "Win: linear vs quadratic rank"),
  AIC_original = c(AIC(injury_model), AIC(win_model)),
  AIC_alternative = c(AIC(injury_factor), AIC(win_quadratic)),
  LR = c(injury_lrt$Deviance[2], win_lrt$Deviance[2]),
  df = c(injury_lrt$Df[2], win_lrt$Df[2]),
  p_value = c(injury_lrt[["Pr(>Chi)"]][2], win_lrt[["Pr(>Chi)"]][2]))
write.csv(model_comparison, "outputs/Week 5 model specification.csv", row.names = FALSE)
# Descriptive calibration within venue and broad rank bands (small groups).
win$rank_band <- cut(win$opponent_rank, c(0,8,16,24), labels = c("1-8","9-16","17-24"))
win$n <- 1
wg <- aggregate(cbind(n, win, fitted) ~ home_away + rank_band, data = win, FUN = sum)
names(wg)[names(wg) == "win"] <- "observed_wins"
names(wg)[names(wg) == "fitted"] <- "expected_wins"
wg$observed_rate <- wg$observed_wins/wg$n
wg$predicted_rate <- wg$expected_wins/wg$n
write.csv(wg, "outputs/Week 5 win calibration.csv", row.names = FALSE)
# Each opponent appears twice; omit its pair rather than just one fixture.
max_rank <- matches$opponent_rank[which.max(win$cook)]
win_sensitivity <- update(win_model, data = subset(matches, opponent_rank != max_rank))
win_or <- rbind(get_or(win_model, "All matches"),
                get_or(win_sensitivity, paste("Excluding opponent", max_rank)))
write.csv(win_or, "outputs/Week 5 win sensitivity.csv", row.names = FALSE)
# Leave every opponent pair out once to assess stability across the entire season.
loo <- do.call(rbind, lapply(sort(unique(matches$opponent_rank)), function(r) {
  z <- update(win_model, data = subset(matches, opponent_rank != r))
  stopifnot(z$converged, !isTRUE(z$boundary), all(is.finite(coef(z))))
  a <- get_or(z, "Pair omitted"); h <- a[a$term == "home_awayHome", ]; q <- a[a$term == "opponent_rank", ]
  data.frame(omitted_rank = r, home_OR = h$odds_ratio, home_lower = h$lower_95,
             home_upper = h$upper_95, home_p = h$p_value, rank_OR = q$odds_ratio,
             rank_lower = q$lower_95, rank_upper = q$upper_95, rank_p = q$p_value)
}))
write.csv(loo, "outputs/Week 5 win leave pair out.csv", row.names = FALSE)

# Diagnostic plots: binary responses produce bands, not normal residual clouds.
# Point area reflects the multiplicity of identical residual/fitted pairs.
plot_residuals <- function(d, main) {
  z <- aggregate(rep(1, nrow(d)), list(fitted = d$fitted, residual = d$std_deviance), sum)
  plot(z$fitted, z$residual, pch = 19, cex = 0.8+sqrt(z$x)/5,
       col = rgb(0.15,0.35,0.6,0.55), xlab = "Fitted probability",
       ylab = "Standardised deviance residual", main = main)
  abline(h = 0, col = "grey50", lty = 2)
}
plot_influence <- function(d, main, k) {
  plot(d$leverage, d$cook, pch = 19, col = rgb(0.15,0.35,0.6,0.55),
       xlab = "Leverage", ylab = "Cook's distance", main = main,
       xlim = range(c(d$leverage, 2*k/nrow(d))),
       ylim = c(0, 1.08*max(d$cook, 8/(nrow(d)-2*k), 4/nrow(d))))
  abline(v = 2*k/nrow(d), col = "grey50", lty = 2)
  abline(h = 8/(nrow(d)-2*k), col = "red", lty = 2)
  abline(h = 4/nrow(d), col = "darkorange", lty = 3)
  i <- which.max(d$cook)
  text(d$leverage[i], d$cook[i], labels = paste("Row", d$data_row[i]), pos = 4, cex = .75)
  legend("topright", c("2k/n", "8/(n-2k)", "4/n"), col = c("grey50", "red", "darkorange"),
         lty = c(2,2,3), bty = "n", cex = .7)
}
png("outputs/Week 5 injury diagnostics.png", width = 1500, height = 1100, res = 150)
par(mfrow = c(2,2), mar = c(4.5,4.5,3,1))
plot_residuals(inj, "A. Residuals vs fitted")
plot_influence(inj, "B. Influence and leverage", injury_model$rank)
plot(g$training_load, g$observed_rate, pch = 19, ylim = c(0,max(.4,g$observed_upper)),
     xlab = "Training load", ylab = "Injury proportion", main = "C. Grouped calibration")
arrows(g$training_load, g$observed_lower, g$training_load, g$observed_upper,
       angle = 90, code = 3, length = .04, col = "grey50")
lines(g$training_load, g$probability, col = "red", lwd = 2)
legend("topleft", c("Observed", "Fitted"), pch = c(19,NA), lty = c(NA,1), col = c("black","red"), bty = "n", cex = .8)
plot(g$training_load, g$grouped_pearson, type = "h", lwd = 3,
     ylim = c(-2,2), xlab = "Training load", ylab = "Grouped Pearson residual", main = "D. Grouped residuals")
points(g$training_load, g$grouped_pearson, pch = 19); abline(h = 0, lty = 2)
invisible(dev.off())
png("outputs/Week 5 win diagnostics.png", width = 1500, height = 1100, res = 150)
par(mfrow = c(2,2), mar = c(4.5,4.5,3,1))
plot_residuals(win, "A. Residuals vs fitted")
plot_influence(win, "B. Influence and leverage", win_model$rank)
plot(wg$predicted_rate, wg$observed_rate, xlim = c(0,1), ylim = c(0,1), pch = 19,
     xlab = "Mean predicted win probability", ylab = "Observed win proportion", main = "C. Calibration by venue/rank")
abline(0,1,lty = 2, col = "grey50")
text(wg$predicted_rate, wg$observed_rate, paste(substr(wg$home_away,1,1), wg$rank_band), pos = 3, cex = .7)
plot(loo$omitted_rank, loo$home_OR, pch = 19, xlab = "Opponent rank omitted",
     ylab = "Home vs away odds ratio", main = "D. Leave-one-opponent-pair-out")
abline(h = exp(coef(win_model)["home_awayHome"]), col = "red", lty = 2)
invisible(dev.off())

# Confidence intervals for each paired deletion, displayed on the log-OR scale.
png("outputs/Week 5 pair stability.png", width = 1350, height = 1100, res = 150)
par(mfrow = c(2,1), mar = c(4.5,4.5,3,1))
for (term in c("home", "rank")) {
  est <- loo[[paste0(term, "_OR")]]; lo <- loo[[paste0(term, "_lower")]]
  hi <- loo[[paste0(term, "_upper")]]
  full <- exp(coef(win_model)[if (term == "home") "home_awayHome" else "opponent_rank"])
  plot(loo$omitted_rank, est, log = "y", ylim = range(c(lo,hi,1)), pch = 19,
       xlab = "Omitted opponent rank", ylab = "Odds ratio (95% Wald CI)",
       main = if (term == "home") "Home versus away" else "Opponent rank per place")
  arrows(loo$omitted_rank, lo, loo$omitted_rank, hi, code = 3, angle = 90, length = .035)
  abline(h = 1, lty = 3, col = "grey50"); abline(h = full, lty = 2, col = "red")
}
invisible(dev.off())

# Save readable output alongside all numerical tables and plots.
output <- capture.output({
  cat("WEEK 5 - Residuals and diagnostics\n\n")
  print(summary(injury_model)); print(summary(win_model)); print(round(metrics, 5))
  cat("\nInjury grouped calibration and approximate goodness-of-fit\n"); print(g); print(gof); print(boot)
  print(injury_lrt); print(AIC(injury_model, injury_factor))
  cat("\nInfluential injury observations\n"); print(inj[inj$high_cook, c("data_row","team","position","training_load","injured","fitted","cook")]); print(injury_or); print(bridge); print(bridge_lrt)
  print(summary(injury_adjusted))
  cat("\nWin model quadratic term test\n"); print(win_lrt); print(AIC(win_model, win_quadratic))
  cat("\nWin calibration and most influential fixture\n"); print(wg); print(win[which.max(win$cook), ]); print(win_or)
  print(loo); print(sapply(loo[c("home_OR","rank_OR","home_p","rank_p")], range))
  print(c(home_p_below_05 = sum(loo$home_p < .05), rank_p_below_05 = sum(loo$rank_p < .05)))
  print(model_comparison)
  cat("\nPearson ratios for individual Bernoulli data are descriptive, not formal goodness-of-fit tests.\n")
  cat("Convergence and finite estimates are screening checks, not proof of no separation.\n")
  cat("The bootstrap assumes independent players and the fitted numerical logit specification.\n")
  cat("Influence thresholds are heuristics; all valid observations remain in primary fits.\n")
  cat("Opponent pairs may be dependent; pair deletion is sensitivity, not a correction to standard errors.\n")
  print(sessionInfo())
})
writeLines(output, "outputs/Week 5.txt")
writeLines(c("R-generated output from code/Week 5.R.", "Bootstrap uses R RNG; Python verification uses an independent RNG.", "See Week 5.txt for session information."), "outputs/Week 5 provenance.txt")
cat(paste(output, collapse = "\n"), "\n")
