# Airbnb Cross-City Pricing: Linear Models vs. Random Forest

**R · OLS · LASSO · Random Forest · Out-of-sample evaluation**
ECON 695 final project, Spring 2026

📄 **[Read the full report (PDF)](report/Airbnb_CrossCity_Pricing_Report.pdf)**

## Overview

This project studies which listing characteristics are associated with, and help predict, Airbnb listed nightly prices in **Seattle, Chicago, and Washington, D.C.** It compares four models on a held-out test set:

1. Baseline OLS
2. OLS with interaction terms (`accommodates × room_type`, `accommodates × city`)
3. LASSO (λ chosen by 10-fold cross-validation)
4. Random forest (500 trees)

**Data:** [Inside Airbnb](https://insideairbnb.com/get-the-data/) detailed listings files, scraped 22–25 September 2025. There are 22,030 raw listings, and 15,192 remain after cleaning. The outcome is log(price).

## Key results

| Model | Test RMSE | Test MAE | RMSE vs. OLS |
|---|---|---|---|
| OLS | 0.3716 | 0.2831 | — |
| OLS + interactions | 0.3689 | 0.2812 | −0.7% |
| LASSO | 0.3715 | 0.2830 | −0.0% |
| **Random forest** | **0.3140** | **0.2348** | **−15.5%** |

*Errors are on the log-price scale (n = 3,039 test listings).*

- The **random forest** cuts RMSE by 15.5% relative to OLS (bootstrap 95% interval: 13.6%–17.4%). The typical multiplicative prediction error falls from about 33% to about 26%, and the random forest beats OLS in every city.
- **Neighbourhood price level, room type, and property size** contribute most to predictive accuracy (test-set permutation importance). Superhost status contributes little.
- The **capacity–price slope differs by room type** but not detectably by city (joint F-test p = 0.70, with narrow confidence intervals).
- **Chicago has the largest RMSE but the highest R².** Its larger errors reflect more dispersed prices rather than weaker model fit.

<p align="center">
  <img src="figures/fig4_permutation_importance.png" width="75%"><br>
  <em>Test-set permutation importance for the random forest</em>
</p>

## Methodological checks

- **Leakage audit.** The neighbourhood median-price feature is computed from training data only. A check that recomputes it out of fold shows that the small within-training leakage does not change the conclusions: the random forest still beats OLS by 14.3%.
- **Uncertainty.** All headline metrics come with bootstrap intervals.
- **Sample attrition.** 31% of raw listings are excluded, mostly because of a missing price or review score. The report discusses the selection bias this creates against new listings.
- **Scope.** The models predict *listed* prices. Without demand-side data such as bookings or occupancy, they do not identify revenue-maximizing prices. The report discusses this limitation in detail.

## Repository structure

```
airbnb-pricing-ml/
├── code/
│   ├── 01_main_analysis.R              # cleaning, EDA, OLS / LASSO / RF, per-city models
│   ├── 02_robustness_checks.R          # attrition, F-test, bootstrap CIs, permutation importance, leakage check
│   └── 03_permutation_importance_plot.R
├── figures/                            # figures used in the report
├── report/Airbnb_CrossCity_Pricing_Report.pdf
└── data/                               # put the Inside Airbnb CSVs here (not tracked)
```

## How to reproduce

1. Download the detailed `listings.csv` files for Seattle, Chicago, and Washington, D.C. from [Inside Airbnb](https://insideairbnb.com/get-the-data/). Save them in `data/` as `listingsSeattle.csv`, `listingsChicago.csv`, and `listingsDC.csv`. Inside Airbnb replaces old snapshots over time, so newer files will give slightly different numbers.
2. Install the packages: `install.packages(c("tidyverse", "glmnet", "randomForest", "corrplot"))`
3. From this folder, run:

```bash
Rscript code/01_main_analysis.R
Rscript code/02_robustness_checks.R data data/robustness_output
Rscript code/03_permutation_importance_plot.R data/robustness_output/perm_importance.csv figures/fig4_permutation_importance.png
```

The results were reproduced with R 4.3.3, glmnet 4.1-8, and randomForest 4.7-1.1, using seed 42 for the train/test split.
