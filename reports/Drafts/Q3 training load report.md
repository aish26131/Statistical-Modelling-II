## Analysis 3: Which player characteristics are associated with training load?

**Why this question.** Training load is one of the few player characteristics that a club controls directly, and Analysis 1 shows that higher training load is associated with higher odds of injury. Knowing which players tend to carry the highest training loads would therefore help the club decide where workload monitoring is most needed. This question also uses the player data with a different, ordered response, so it complements the injury and goals analyses rather than repeating them.

**Data.** We used data on all 620 players across the 24 clubs in the league. Training load is recorded on an ordered scale from 1 (lowest) to 5 (highest): most players were at level 3 (38.5%), and 36.8% had a high load (level 4 or 5). Table 4 shows that the percentage of players with a high load rises with minutes played, from 29% in the lowest third to 47% in the highest third. Looked at alone, position suggests that goalkeepers have the highest loads (48%) and that forwards and defenders do not differ (both 34%). However, position and minutes are closely linked: goalkeepers played the most minutes on average (3335) and forwards the fewest (2108). Within each third of minutes played, forwards generally have a higher percentage of high loads than defenders. Position and minutes therefore need to be modelled together. Some groups are small (only 3 goalkeepers are in the lowest third of minutes), so percentages for those groups are unreliable.

*Table 4: Percentage of players with a high training load (level 4 or 5) by position, overall and within thirds of minutes played.*

| Position | Players | Mean minutes | All | Low minutes | Medium minutes | High minutes |
|---|---|---|---|---|---|---|
| Defender | 216 | 2711 | 34% | 20% | 36% | 39% |
| Forward | 136 | 2108 | 34% | 30% | 33% | 62% |
| Goalkeeper | 62 | 3335 | 48% | 33% | 17% | 53% |
| Midfielder | 206 | 2407 | 38% | 33% | 35% | 51% |

**Modelling approach.** Training load is ordered, but the gaps between levels are not necessarily equal, so a linear model is not appropriate, and a multinomial model would ignore the ordering. We therefore used a proportional odds (cumulative logit) model. For player *i* with training load *Yᵢ*,

log{ P(Yᵢ ≤ j) / P(Yᵢ > j) } = θⱼ − (β₁Fᵢ + β₂Gᵢ + β₃Mᵢ + β₄xᵢ),  j = 1, 2, 3, 4,

where Fᵢ, Gᵢ and Mᵢ equal 1 if the player is a forward, goalkeeper or midfielder respectively (defenders are the reference group), xᵢ is minutes played in thousands, and θ₁ < θ₂ < θ₃ < θ₄ are cut-points between levels. Each exp(β) is an odds ratio for being in a higher training load category, assumed to be the same at every cut-point. Players are assumed independent; because players in the same club may be similar, we also assessed a random intercept for club.

**Model selection.** We started from a model containing position, age, minutes played, BMI and previous injuries, and used likelihood ratio tests (LRTs) at the 5% level, with the null hypothesis at each step that the simpler model is adequate (Table 5). Age, BMI and previous injuries were not needed. Position and minutes were both kept, and neither an interaction between them, a quadratic term for minutes, nor a random intercept for club improved the model.

*Table 5: Model selection by likelihood ratio tests. Club was tested as a random intercept; its p-value is halved because a variance cannot be negative.*

| Step | LR statistic (df) | p-value | Decision |
|---|---|---|---|
| Remove age, BMI and previous injuries | 4.74 (3) | 0.19 | Removed |
| Remove position | 11.68 (3) | 0.009 | Kept |
| Remove minutes played | 33.72 (1) | < 0.001 | Kept |
| Add position × minutes interaction | 3.72 (3) | 0.29 | Not added |
| Add quadratic term for minutes | 1.56 (1) | 0.21 | Not added |
| Add random intercept for club | 2.32 (1) | 0.06 | Not added |

**Goodness of fit.** Because each player has their own value of minutes played, the residual deviance cannot be used as a goodness-of-fit test, and residual plots are not informative for an ordered response with five levels. Instead, we used the Lipsitz test, which groups players into ten groups by their fitted training load and tests whether group indicators improve the model: there was no evidence of lack of fit (LR = 12.46 on 9 df, p = 0.19). An LRT against a multinomial model, which does not assume proportional odds, gave no evidence against that assumption (17.41 on 12 df, p = 0.14). Observed and predicted percentages of high load agreed well within each third of minutes played (for example, 47% observed and 47% predicted in the top third), with slight over-prediction for forwards (38% predicted, 34% observed). Removing the 10 players with fewer than 1000 minutes changed the odds ratios very little.

**Results.** Table 6 gives the odds ratios from the final model.

*Table 6: Odds ratios for being in a higher training load category from the final model (n = 620), with 95% profile-likelihood confidence intervals.*

| Comparison | Odds ratio | 95% CI |
|---|---|---|
| Each additional 1000 minutes played | 2.02 | (1.59, 2.56) |
| Forwards vs defenders, same minutes | 1.97 | (1.30, 2.98) |
| Midfielders vs defenders, same minutes | 1.59 | (1.11, 2.27) |
| Goalkeepers vs defenders, same minutes | 1.21 | (0.70, 2.07) |

Each additional 1000 minutes played is associated with roughly double the odds of being in a higher training load category, for players in the same position. Among players with the same minutes, forwards have about twice the odds of a higher load than defenders, and midfielders about 59% higher odds. The interval for goalkeepers is wide (0.70 to 2.07), so the data cannot tell whether their odds are higher or lower than those of defenders. To make this concrete, at 2500 minutes the estimated probability of a high load (level 4 or 5) is 28.5% for a defender, 38.7% for a midfielder and 43.9% for a forward; for a defender it rises from 16.5% at 1500 minutes to 44.6% at 3500 minutes.

The model reverses the impression given by position alone. Goalkeepers appear to have the highest loads only because they play the most minutes, while forwards, who play the fewest minutes, have the highest odds of a high load once playing time is taken into account. One possible explanation is that forwards' training involves more high-intensity work, or that clubs maintain their training loads to compensate for less match time, but the data cannot confirm either explanation.

**Limitations.** The data are observational, so the associations are not causal: minutes played and training load may both reflect a player's role in the squad. The model explains only a small part of the variation in training load (McFadden's pseudo-R² = 0.02), so factors not recorded in the data are likely to matter. Treating club as a fixed effect gave weak evidence of differences between clubs (LR = 36.84 on 23 df, p = 0.03), so club differences cannot be ruled out, although including club did not change the estimates for position and minutes.

### R code for Analysis 3

```r
#Analysis 3: Which player characteristics are associated with training load?
#proportional odds model (training load 1-5 is an ordered response)

#read in data
players<-read.csv("league_players.csv",header=T)
players$position<-factor(players$position)
players$team<-factor(players$team)
players$load<-factor(players$training_load, levels = 1:5, ordered = TRUE)
#minutes in thousands so odds ratios are easier to interpret
players$minutes_1000<-players$minutes_played/1000
library(MASS)     #polr
library(nnet)     #multinom
library(ordinal)  #clm, clmm (install.packages("ordinal") if needed)

#---- exploratory analysis (Table 4) ----
round(100 * prop.table(table(players$load)), 1)        #% at each level
players$min_group <- cut(players$minutes_played,
                         quantile(players$minutes_played, c(0, 1/3, 2/3, 1)),
                         include.lowest = TRUE, labels = c("Low", "Medium", "High"))
round(100 * tapply(players$training_load >= 4, players$min_group, mean), 1)
eda_table <- cbind(
  n = table(players$position),
  mean_minutes = round(tapply(players$minutes_played, players$position, mean)),
  pct_high_all = round(100 * tapply(players$training_load >= 4, players$position, mean), 1),
  round(100 * tapply(players$training_load >= 4,
                     list(players$position, players$min_group), mean)))
eda_table
table(players$position, players$min_group)             #group sizes

#---- model selection by likelihood ratio tests (Table 5) ----
po_full <- polr(load ~ position + age + minutes_1000 + bmi + prev_injuries,
                data = players, Hess = TRUE)
po_red <- polr(load ~ position + minutes_1000, data = players, Hess = TRUE)
anova(po_red, po_full)              #remove age, bmi, prev_injuries jointly
drop1(po_red, test = "Chisq")       #remove position; remove minutes
po_int <- polr(load ~ position * minutes_1000, data = players, Hess = TRUE)
anova(po_red, po_int)               #position x minutes interaction
po_quad <- polr(load ~ position + minutes_1000 + I(minutes_1000^2),
                data = players, Hess = TRUE)
anova(po_red, po_quad)              #quadratic term for minutes
#random intercept for club: p-value halved (variance tested on boundary)
clm_fit  <- clm(load ~ position + minutes_1000, data = players)
clmm_fit <- clmm(load ~ position + minutes_1000 + (1 | team), data = players)
summary(clmm_fit)
lr_re <- 2 * (as.numeric(logLik(clmm_fit)) - as.numeric(logLik(clm_fit)))
c(LR = lr_re, p_boundary = 0.5 * pchisq(lr_re, df = 1, lower.tail = FALSE))

#---- goodness of fit ----
#Lipsitz test: 10 groups by fitted mean training load
pred <- predict(po_red, type = "probs")
score <- as.vector(pred %*% 1:5)
players$lip_group <- factor(ceiling(10 * rank(score, ties.method = "first") / nrow(players)))
po_lip <- polr(load ~ position + minutes_1000 + lip_group, data = players, Hess = TRUE)
anova(po_red, po_lip)
#proportional odds assumption: compare with multinomial model
mn_red <- multinom(load ~ position + minutes_1000, data = players, trace = FALSE)
LR <- deviance(po_red) - deviance(mn_red)
df_po <- length(coef(mn_red)) - (length(coef(po_red)) + length(po_red$zeta))
c(LR = LR, df = df_po, p.value = 1 - pchisq(LR, df_po))
#observed vs predicted % with high load, by minutes third and by position
round(100 * rbind(
  observed  = tapply(players$training_load >= 4, players$min_group, mean),
  predicted = tapply(pred[, "4"] + pred[, "5"], players$min_group, mean)))
round(100 * rbind(
  observed  = tapply(players$training_load >= 4, players$position, mean),
  predicted = tapply(pred[, "4"] + pred[, "5"], players$position, mean)))
#sensitivity: exclude players with fewer than 1000 minutes
po_sens <- polr(load ~ position + minutes_1000,
                data = subset(players, minutes_played >= 1000), Hess = TRUE)
round(cbind(original = exp(coef(po_red)), excluding = exp(coef(po_sens))), 3)

#---- results (Table 6) ----
exp(cbind(odds_ratio = coef(po_red), confint(po_red)))
#fitted probabilities of a high training load (4 or 5)
new_players <- data.frame(position = c("DEF", "MID", "FWD", "DEF", "DEF"),
                          minutes_1000 = c(2.5, 2.5, 2.5, 1.5, 3.5))
pr_new <- predict(po_red, new_players, type = "probs")
cbind(new_players, p_high_load = round(100 * (pr_new[, "4"] + pr_new[, "5"]), 1))

#---- limitations ----
#McFadden pseudo R-squared
po_null <- polr(load ~ 1, data = players, Hess = TRUE)
1 - po_red$deviance / po_null$deviance
#club as a fixed effect
po_red_team <- polr(load ~ position + minutes_1000 + team, data = players, Hess = TRUE)
anova(po_red, po_red_team)
```
