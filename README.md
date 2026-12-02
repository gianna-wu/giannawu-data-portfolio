# Gianna Wu — Data Portfolio

Selected projects in statistical modelling, machine learning, data visualization, and web development.

| Project | What it shows | Tools |
|---|---|---|
| [**Airbnb Cross-City Pricing**](airbnb-pricing-ml/) | Predicts listed prices in three U.S. cities with OLS, LASSO, and random forest; includes a leakage audit, bootstrap intervals, and permutation importance | R, glmnet, randomForest |
| [**Homeless Shelter Capacity Dashboard**](homeless-shelter-dashboard/) | Tableau dashboard and policy brief on seasonal shelter demand, cross-city occupancy, and bed allocation | Tableau |
| [**Multi-Page Website + ML Demo**](web-design/) | Hand-coded website with an embedded Teachable Machine classifier, deployed on GitHub Pages | HTML, CSS, JavaScript, TensorFlow.js |

---

### 1. Airbnb Cross-City Pricing: Linear Models vs. Random Forest
*ECON 695 · Spring 2026* · [Project page](airbnb-pricing-ml/) · [Report (PDF)](airbnb-pricing-ml/report/Airbnb_CrossCity_Pricing_Report.pdf)

Uses 15,192 Inside Airbnb listings from Seattle, Chicago, and Washington, D.C. A random forest reduces test RMSE by **15.5%** relative to OLS (95% bootstrap interval 13.6–17.4%). Neighbourhood price level, room type, and property size drive most of the predictive accuracy. The project includes reproducible R code and robustness checks.

<p align="center"><img src="airbnb-pricing-ml/figures/fig4_permutation_importance.png" width="65%"></p>

### 2. Homeless Shelter Capacity and Seasonal Demand Across U.S. Cities
*LIS 407* · [Project page](homeless-shelter-dashboard/) · [Dashboard (PDF)](homeless-shelter-dashboard/dashboard.pdf) · [Policy brief (PDF)](homeless-shelter-dashboard/policy-brief.pdf)

A Tableau dashboard and six-page policy brief on shelter data from ten U.S. cities. Occupancy rises in autumn and winter, and the highest occupancy pressure is in Phoenix, Dallas, and Chicago. Some shelters are full while others have many empty beds, which points to coordination gaps rather than a shortage of total capacity.

<p align="center"><img src="homeless-shelter-dashboard/dashboard-preview.png" width="75%"></p>

### 3. Multi-Page Website + Teachable Machine Integration
*LIS 500* · [Project page](web-design/) · [Live site](https://earthtogabi.github.io/LIS500-project2-website/)

A hand-coded multi-page website extended with a custom Teachable Machine classifier that runs in the browser through TensorFlow.js. The site also includes a project statement on data, bias, and model limitations.

---

**Skills:** R (tidyverse, glmnet, randomForest) · Statistical modelling & machine learning · Tableau · HTML / CSS / JavaScript · Git & GitHub
