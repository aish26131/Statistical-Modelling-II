#Question 3: extra numbers used in the report section
#(exploratory table, goodness-of-fit test, club random-intercept test)

#read in data and fit final model
players<-read.csv("league_players.csv",header=T)
players$position<-factor(players$position)
players$team<-factor(players$team)
players$load<-factor(players$training_load, levels = 1:5, ordered = TRUE)
players$minutes_1000<-players$minutes_played/1000
library(MASS)
library(ordinal)
po_red <- polr(load ~ position + minutes_1000, data = players, Hess = TRUE)

#exploratory: position and minutes played together
#minutes played thirds
players$min_group <- cut(players$minutes_played,
                         quantile(players$minutes_played, c(0, 1/3, 2/3, 1)),
                         include.lowest = TRUE, labels = c("Low", "Medium", "High"))
#% with high training load (4 or 5) by position, overall and within minutes thirds
eda_table <- cbind(
  n = table(players$position),
  mean_minutes = round(tapply(players$minutes_played, players$position, mean)),
  pct_high_all = round(100 * tapply(players$training_load >= 4, players$position, mean), 1),
  round(100 * tapply(players$training_load >= 4,
                     list(players$position, players$min_group), mean)))
eda_table
#group sizes within each position and minutes third (some are small)
table(players$position, players$min_group)
#% with high load by minutes third
round(100 * tapply(players$training_load >= 4, players$min_group, mean), 1)

#goodness of fit: Lipsitz test for ordinal regression
#split players into 10 equal groups by predicted mean training load,
#add group indicators to the model and test them with a likelihood ratio test
pred <- predict(po_red, type = "probs")
score <- as.vector(pred %*% 1:5)
players$lip_group <- factor(ceiling(10 * rank(score, ties.method = "first") / nrow(players)))
po_lip <- polr(load ~ position + minutes_1000 + lip_group, data = players, Hess = TRUE)
anova(po_red, po_lip)

#club: random intercept likelihood ratio test
#the variance is tested on the boundary of its range (variance = 0),
#so the p-value is halved
clm_fit  <- clm(load ~ position + minutes_1000, data = players)
clmm_fit <- clmm(load ~ position + minutes_1000 + (1 | team), data = players)
lr_re <- 2 * (as.numeric(logLik(clmm_fit)) - as.numeric(logLik(clm_fit)))
c(LR = lr_re, p_boundary = 0.5 * pchisq(lr_re, df = 1, lower.tail = FALSE))

#save
write.csv(eda_table, "q3_eda_position_minutes.csv")
