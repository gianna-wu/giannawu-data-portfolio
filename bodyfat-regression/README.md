# Predicting Body Fat from Simple Body Measurements

**R · Multiple linear regression · Variable selection · Diagnostics · Post-selection inference**
STAT 333 group project (4 members), Spring 2026

📄 **[Read the report (PDF)](report/STAT333_BodyFat_Report.pdf)** · 💻 **[R code](code/bodyfat_analysis.R)**

## Overview

Accurate body-fat measurement, such as underwater weighing, is costly and inconvenient. This project builds a **simple, interpretable regression model** that predicts body fat percentage from easy-to-take measurements: tape-measure circumferences, weight, height, and age. The data cover 252 adult men.

**My role:** co-primary author of the R code. I also led the **model diagnostics** section of both the report and the presentation.

## Approach

1. **Data cleaning.** Five implausible records were removed, leaving 247. Two had physiologically impossible body fat (0.0% and 1.9%). Two had recorded body fat more than 5 points away from the value implied by Siri's density equation. One had a recorded height of 29.5 inches.
2. **Sample splitting for honest inference.** The data were split 50/50. One half was used only for variable selection and diagnostics. The other half was held back for the final p-values, confidence intervals, and F-test, so that selecting variables does not bias the inference.
3. **Variable selection** (model-selection half only):
   - VIF screening to remove multicollinearity, ending with 8 predictors whose VIFs are all below 4
   - Best-subset selection by adjusted R², compared with backward stepwise AIC
   - Both methods support the same **5 predictors: abdomen, neck, biceps, wrist, and age**. We chose this model over a 7-predictor model that had only a marginally higher adjusted R².
4. **Diagnostics.** We checked linearity, constant variance, and normality using residual plots. We screened outliers with standardized residuals, leverage (threshold 2(p+1)/n), and Cook's distance (threshold 4/n). A sensitivity refit without the most influential observation, ID 216, left the coefficients stable, so it was kept.

<p align="center">
  <img src="figures/fig2_bodyfat_vs_abdomen.png" width="45%">
  <img src="figures/fig3_diagnostics_full.png" width="50%">
</p>

## Results (inference half)

**Final model:**
BODYFAT = −1.95 + 0.63·ABDOMEN − 0.48·NECK + 0.05·BICEPS − 1.37·WRIST + 0.09·AGE

- **Overall fit:** adjusted R² = 0.645; overall F = 45.63, p < 0.001.
- **Abdomen** is the key predictor: each additional centimetre is associated with **+0.63 percentage points** of body fat, holding the other predictors fixed. Wrist (negative) and age (positive) are also significant at the 5% level. Neck and biceps are not.
- **Example:** a 35-year-old man with abdomen 92 cm, neck 38 cm, biceps 32 cm, and wrist 18 cm has a predicted body fat of **18.1%** (95% prediction interval 9.5%–26.6%).

## How to run

The script expects `BodyFat.csv` in the working directory; the dataset is not included in this repository. It is the classic body fat dataset of 252 men. Install the packages with `install.packages(c("car", "leaps"))`, then run `code/bodyfat_analysis.R`.
