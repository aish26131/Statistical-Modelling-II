# Week 5 — Residuals and diagnostics

**MTH6134 Statistical Modelling II | Supporting analysis | 11 December 2026**

**Verification status:** The numerical results and figures below were independently generated from the supplied group datasets with Python/statsmodels. `code/Week 5.R` implements the equivalent analysis in base R but has not been executed in R here. The bootstrap uses a different random-number generator in R, so its simulated p-value will differ slightly. Update the bootstrap result after running the R script. This is exploratory workspace material, not a replacement for the four-page group report.

## 1. Objective and scope

The Week 5 Data Brief asks us to return to a fitted model and examine its residuals and diagnostics. This analysis revisits the original Week 4 injury model and the Week 3 match-winning model. The purpose is to assess fit, functional form, influence and robustness, not simply to produce diagnostic plots. The final adjusted injury model already has diagnostics documented in the group's decision log; the comparison here establishes the link between the original unadjusted analysis and that final model, without duplicating the existing work.

Both datasets are simulated. The player dataset contains 620 players across 24 clubs (115 injuries, 505 non-injuries). The match dataset contains 46 games (22 wins, 24 non-wins), one home and one away match against each of 23 opponents. All required variables were complete, with no exact duplicate rows. The two extra individual-report variables were not used. Away is the reference category. CSV row numbers refer to data rows, excluding the header.

## 2. Methodology

Both outcomes are binary. For independent observations conditional on the covariates, Y_i ~ Bernoulli(p_i), with logit(p_i) = x_i' beta. The logit maps the real-valued linear predictor onto (0,1). Model coefficients are estimated by maximum likelihood. Wald confidence intervals for odds ratios are exp(beta_hat ± 1.96 SE). These intervals use ordinary model-based standard errors, conditional on model specification and independence.

The Pearson residual is (y_i − p_hat_i)/sqrt(p_hat_i(1 − p_hat_i)). For binary outcomes, the deviance residual is sqrt(−2 log(p_hat_i)) when y_i = 1 and −sqrt(−2 log(1 − p_hat_i)) when y_i = 0. Standardised residuals divide the corresponding residual by sqrt(1 − h_i), where h_i is the diagonal element of the weighted hat matrix H = W^(1/2) X (X' W X)^(-1) X' W^(1/2), with W_ii = p_hat_i(1 − p_hat_i). Approximate Cook's distance is D_i = r_P,i² h_i/[k(1 − h_i)²], where k includes the intercept. It measures how much an observation may affect the fitted model; leverage measures unusual predictor combinations, not necessarily influence.

Screening rules: |standardised deviance residual| > 2 (also count > 3); h_i > 2k/n; D_i > 8/(n−2k) and > 4/n. These are heuristics, not formal significance tests or deletion rules. In particular, the two residual bands are intrinsic to binary responses; normality and constant raw-response variance are not assumptions of logistic regression. Individual Bernoulli Pearson/df ratios are descriptive only, not a valid general chi-squared goodness-of-fit test.

Nested models are compared by the likelihood-ratio statistic 2(log L_large − log L_small), using its approximate chi-squared reference distribution with degrees of freedom equal to the parameter difference. AIC and BIC are compared only across models fitted to the same data and likelihood. Calibration is assessed in-sample and therefore does not establish predictive validity. Brier scores measure mean squared probability error; lower is better. McFadden's pseudo-R² is 1 − log L_model/log L_null, not a proportion of variance explained.

## 3. Analysis A — Week 4 injury model

The fitted logit is −2.6431 + 0.3513(training load). The odds ratio per one-level increase is 1.421 (95% Wald CI 1.156–1.746; p = 0.00083). The association is unadjusted, not causal. A constant increment on the log-odds scale does not mean a constant change in probability.

### 3.1 Residuals, calibration and fit

| Load | n | Injured | Observed % | Fitted % | Expected injured | Group Pearson residual |
|---:|---:|---:|---:|---:|---:|---:|
| 1 | 20 | 3 | 15.00 | 9.18 | 1.836 | 0.901 |
| 2 | 133 | 15 | 11.28 | 12.56 | 16.704 | −0.446 |
| 3 | 239 | 38 | 15.90 | 16.95 | 40.511 | −0.433 |
| 4 | 158 | 41 | 25.95 | 22.48 | 35.520 | 1.044 |
| 5 | 70 | 18 | 25.71 | 29.18 | 20.428 | −0.638 |

**Figure 1.** Injury diagnostic panels (residuals, influence, calibration with observed Wilson 95% intervals, grouped residuals).

![Injury diagnostic panels](../outputs/Week%205%20injury%20diagnostics.png)

The fitted probabilities take only five values; the residual plot has two bands at these levels, as expected. Eighteen players have |standardised deviance residual| > 2 (3 at load 1 and 15 at load 2); none exceeds 3. Fifty-six exceed the analogous Pearson threshold. These counts are not expected to follow the normal 95% rule. Level 4 shows the largest grouped Pearson residual (1.044): the model modestly underpredicts observed injuries. All fitted proportions fall within the corresponding observed Wilson intervals; these are descriptive rather than simultaneous confidence bands or independent validation.

The grouped Pearson statistic sums (O_j − n_j p_hat_j)^2/[n_j p_hat_j(1−p_hat_j)] over the five levels. It equals 2.696625 on 5 − 2 = 3 degrees of freedom (approximate p = 0.440801). Expected injuries at level 1 equal only 1.836, so the asymptotic reference distribution is questionable. This motivates a parametric bootstrap rather than mechanically accepting the chi-squared result.

### 3.2 Parametric bootstrap

Under the fitted null model, independently simulate the five injury counts as Binomial(n_j, p_hat_j), retaining the observed training-load group sizes. This is equivalent to independent Bernoulli simulations for players within each group. Refit the intercept and slope for each simulated dataset, then recalculate its grouped Pearson statistic using the **refitted** probabilities. This accounts for parameter estimation. Use 10,000 replications, a fixed seed (6134) and the Monte Carlo estimate (1 + number of simulated statistics at least as large as observed)/(B + 1).

In the independent Python implementation, all 10,000 refits converged; 4,387 statistics equalled or exceeded the observed value. The bootstrap p-value is 0.438756, with Monte Carlo standard error 0.004962 (approximately ±0.010 for 95% simulation precision). Five vectorised refits were cross-checked against conventional GLM fits. This agrees closely with the approximate p = 0.441 and provides no strong evidence of lack of fit across training-load levels. It does not prove the model is true; it assumes independent player outcomes and the fitted numerical logit specification. The R bootstrap value should replace the Python value in any R-based reporting after execution.

**Figure 2.** Simulated null distribution with the observed statistic indicated.

![Bootstrap distribution](../outputs/Week%205%20bootstrap.png)

### 3.3 Functional form and prediction

The categorical training-load model permits an unrestricted probability at each level. Relative to the numerical model, the likelihood-ratio statistic is 2.5614 on 3 df (p = 0.4643); AIC increases from 587.269 to 590.708. There is insufficient evidence to justify three additional parameters. This is not proof of exact linearity, especially given only 20 players at level 1.

In-sample Brier score = 0.148288, versus 0.151080 for an intercept-only model. McFadden's pseudo-R² = 0.019244. The improvement in probability prediction is modest; acceptable grouped fit and strong evidence for an association do not imply useful individual risk prediction. The individual Pearson/df ratio is 1.003881 and is reported descriptively.

### 3.4 Leverage and influence

The leverage cutoff is 2(2)/620 = 0.006452. Seventy players exceed this, all at load 5; maximum leverage = 0.007953. The three players exceeding Cook's D > 8/(620−4) = 0.012987 are injured despite a fitted injury probability of 9.18%. Each has D = 0.031542: rows 101 (Dunmore Athletic, DEF), 238 (Jarrow Athletic, FWD) and 281 (Kelwick Town, GK). None of the three exceeds the leverage threshold. The alternative D > 4/620 = 0.006452 identifies 36 players. Identical predictor/response patterns naturally have identical diagnostics in this model.

| Model fitted to | n | Load OR | 95% Wald CI | Wald p |
|---|---:|---:|---|---:|
| All players | 620 | 1.421 | 1.156–1.746 | 0.000830 |
| Excluding 3 (8/(n−2k)) | 617 | 1.534 | 1.241–1.896 | 0.0000762 |
| Excluding 36 (4/n) | 584 | 1.534 | 1.188–1.981 | 0.00105 |

The association stays positive in all three fits. The estimated OR increases by about 8%, and the more aggressive deletion reduces precision. The exclusions depend on observed outcomes; removing them can systematically strengthen an association and distort inference. The sensitivity-model CIs are descriptive conditional on these selected samples, not independent confirmation. Retain all 620 players: there is no evidence of measurement error, and influence alone is not a justification for exclusion. Do not compare AIC across the deleted samples.

### 3.5 Link to the final group injury model

| Model | n | Deviance | AIC | BIC |
|---|---:|---:|---:|---:|
| Training load only | 620 | 583.269 | 587.269 | 596.128 |
| Age + training load + previous injuries | 620 | 539.270 | 547.270 | 564.989 |

The adjusted model improves fit substantially (LR = 43.999 on 2 df, p = 2.79 × 10^−10; ΔAIC = −39.999). The training-load OR changes to 1.377 (95% CI 1.110–1.709) after adjustment. Age and injury history offer additional information; changes in odds ratios cannot by themselves quantify confounding because odds ratios are non-collapsible. The adjusted model is already the group's selected Analysis 1; its separate diagnostic and club random-intercept assessments are documented in the existing decision notes. The bootstrap here pertains only to the simpler model. Retain the adjusted model as the final injury analysis rather than proposing a competing final model.

## 4. Analysis B — Week 3 win model

The fitted logit is −2.0201 + 0.0884(rank) + 1.5869(home), with home = 1 for home games. Higher numerical rank means a lower-placed opponent. Draws and defeats are collapsed into non-wins; this model does not estimate expected goals or distinguish draws from losses.

| Predictor | OR | 95% Wald CI | p |
|---|---:|---|---:|
| Home vs away | 4.889 | 1.313–18.207 | 0.0180 |
| Rank per additional place | 1.092 | 0.993–1.202 | 0.0699 |

At fixed rank, the estimated odds of winning at home are about 4.9 times those away, with considerable uncertainty. Evidence for a rank association is weaker under the ordinary Wald test.

### 4.1 Model fit and specification

Residual deviance = 54.409 (43 residual df); AIC = 60.409. Pearson/df = 1.041259, descriptive only. No standardised deviance residual exceeds 2, while one standardised Pearson residual does. Brier score = 0.204350 (null = 0.249527) and McFadden pseudo-R² = 0.145615. These in-sample measures indicate improvement over the intercept-only fit, not validated forecasting ability.

| Venue | Opponent rank | Matches | Observed win % | Mean fitted win % |
|---|---|---:|---:|---:|
| Away | 1–8 | 8 | 12.5 | 16.7 |
| Away | 9–16 | 7 | 28.6 | 29.6 |
| Away | 17–24 | 8 | 50.0 | 44.9 |
| Home | 1–8 | 8 | 62.5 | 49.1 |
| Home | 9–16 | 7 | 57.1 | 67.1 |
| Home | 17–24 | 8 | 75.0 | 79.7 |

**Figure 3.** Match diagnostic panels.

![Win diagnostic panels](../outputs/Week%205%20win%20diagnostics.png)

The largest observed-minus-fitted discrepancy is among home fixtures against ranks 1–8 (13.4 percentage points). With only 7–8 games per band, these are noisy descriptive calibration comparisons; do not treat them as a formal grouped chi-squared test because individual fitted probabilities within bands differ and cells are sparse. A quadratic rank term gives LR = 1.112 on 1 df (p = 0.292), increasing AIC from 60.409 to 61.297; retain the linear rank term. Small sample size limits power to detect nonlinearity and other misspecification.

### 4.2 Influence and paired sensitivity

Maximum leverage = 0.112975, below 2(3)/46 = 0.130435. No match exceeds D > 8/(46−6) = 0.200, but one exceeds 4/46 = 0.086957. This is row 27: the 2–1 away win against rank 6, fitted win probability 0.183987, Cook's distance 0.096535. Its large Pearson residual reflects an unexpected victory rather than an invalid observation. The 8–0 home win against rank 24 is not the most influential match in this binary model: all wins are encoded as 1. Influence depends on the outcome and specification.

Exclude both rank-6 fixtures temporarily to preserve the pairing: home OR = 5.857 (95% CI 1.419–24.168; p = 0.0145), rank OR = 1.122 (95% CI 1.010–1.246; p = 0.0313). Then repeat for all 23 opponent pairs.

| Predictor | Range of OR | Range of ordinary Wald p | Fits with p < 0.05 |
|---|---|---|---:|
| Home vs away | 4.230–6.889 | 0.00734–0.03302 | 23/23 |
| Rank | 1.073–1.122 | 0.03127–0.16559 | 2/23 |

**Figure 4.** Pair-deletion sensitivity, showing individual 95% Wald intervals; red dashed lines are full-sample estimates, grey dotted lines indicate OR = 1.

![Pair-deletion coefficient stability](../outputs/Week%205%20pair%20stability.png)

The direction of both associations is stable, but home advantage has more consistent ordinary Wald evidence. Rank crosses the 5% threshold after removing ranks 6 or 17 only. These overlapping fits are not independent tests or a multiple-testing procedure; the p-value counts describe sensitivity only. Pair deletion preserves the two fixtures per opponent but does not correct the standard errors for within-opponent dependence. The group's Week 9 matched analysis offers complementary evidence and should not be confused with these ordinary logistic fits. Retain all 46 matches. This analysis complements the final scoring-rate question but is not a substitute for its Poisson model, which answers a different question.

## 5. Assumptions and limitations

| Issue | Evidence and conclusion |
|---|---|
| Binary response and link | Both outcomes verified 0/1; logit ensures valid probabilities. |
| Logit functional form | Numeric vs factor load and linear vs quadratic rank comparisons favour parsimony. These tests do not establish the absence of all misspecification. |
| Independence | Player outcomes may be correlated within clubs; matches may be correlated within opponent pairs. Residual plots do not verify independence. The bootstrap and ordinary Wald intervals assume independence. The final group's mixed model assessment is separate. |
| Separation and numerical fit | Both primary fits converged, with finite coefficients and probabilities away from 0 and 1 (injury 0.092–0.292; win 0.127–0.844). These are reassuring numerical checks, not a formal general separation test. |
| Influence | Thresholds are descriptive. Investigate observations, retain valid data and report sensitivity. |
| Calibration and prediction | In-sample fit, not held-out validation; small subgroups are noisy. |
| Causal interpretation | Simulated observational data; no causal conclusions, no generalisation to real leagues. |

## 6. Conclusions and relevance to the brief

The numerical training-load model is a reasonable parsimonious description of observed injury proportions, including under a simulation-based goodness-of-fit check. Both influence thresholds lead to the same direction of association, but effect sizes are sensitive. Age and previous injuries substantially improve the fit, supporting the group's already-selected adjusted model. For match wins, the home association remains positive and statistically significant under ordinary Wald inference across all single-pair exclusions; the opponent-rank evidence is weaker. Neither analysis warrants deleting observations or claiming predictive validity. The final report should retain its three established questions and use this as supporting evidence; the four-page narrative limit still applies.

## 7. Reproduction and sources

Run `source("code/Week 5.R")` from the repository root with the original two group CSVs present (see README). The code generates the tables, figures, text and bootstrap records. `verification/verify_week5.py` independently reproduces the supplied Python output. No individual-report dataset is needed.

Source basis: MTH6134 Data Brief (p. 2, Week 5); Group Project Brief (pp. 1–3, model assessment, uncertainty, reproducibility and contribution evidence); Working as a Group (pp. 1–2, retain code/outputs and decision notes); Writing Tips (pp. 1–2, model justification, interpretation, confidence intervals and non-causal language). Repository sources: [Week 4 R](https://github.com/aish26131/Statistical-Modelling-II/blob/main/code/Week%204.R), [Week 3 R](https://github.com/aish26131/Statistical-Modelling-II/blob/main/code/Week%203.R), [decision log](https://github.com/aish26131/Statistical-Modelling-II/blob/main/notes/decision-notes.md). Analysis design, independent computation and draft were AI-assisted; verify and discuss before committing under your own name.
