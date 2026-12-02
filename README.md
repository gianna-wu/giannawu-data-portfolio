# Gianna Wu — Data Portfolio

Selected projects in statistical modelling, machine learning, data visualization, UX design, and web development.

| Project | What it shows | Tools |
|---|---|---|
| [**Airbnb Cross-City Pricing**](airbnb-pricing-ml/) | Predicts listed prices in three U.S. cities with OLS, LASSO, and random forest; includes a leakage audit, bootstrap intervals, and permutation importance | R, glmnet, randomForest |
| [**Body Fat Prediction**](bodyfat-regression/) | Interpretable regression with VIF screening, best-subset vs. backward AIC, full diagnostics, and sample splitting for honest post-selection inference | R, car, leaps |
| [**Homeless Shelter Capacity Dashboard**](homeless-shelter-dashboard/) | Tableau dashboard and policy brief on seasonal shelter demand, cross-city occupancy, and bed allocation | Tableau |
| [**TripFlow UX Case Study**](tripflow-ux/) | Trip-planning app for college students, from contextual inquiries and affinity mapping to a high-fidelity Figma prototype | Figma, FigJam |
| [**Multi-Page Website + ML Demo**](web-design/) | Hand-coded website with an embedded Teachable Machine classifier, deployed on GitHub Pages | HTML, CSS, JavaScript, TensorFlow.js |

---

### 1. Airbnb Cross-City Pricing: Linear Models vs. Random Forest
*ECON 695 · Spring 2026* · [Project page](airbnb-pricing-ml/) · [Report (PDF)](airbnb-pricing-ml/report/Airbnb_CrossCity_Pricing_Report.pdf)

Uses 15,192 Inside Airbnb listings from Seattle, Chicago, and Washington, D.C. A random forest reduces test RMSE by **15.5%** relative to OLS (95% bootstrap interval 13.6–17.4%). Neighbourhood price level, room type, and property size drive most of the predictive accuracy. The project includes reproducible R code and robustness checks.

<p align="center"><img src="airbnb-pricing-ml/figures/fig4_permutation_importance.png" width="65%"></p>

### 2. Predicting Body Fat from Simple Body Measurements
*STAT 333 · Spring 2026 · group project* · [Project page](bodyfat-regression/) · [Report (PDF)](bodyfat-regression/report/STAT333_BodyFat_Report.pdf)

A five-predictor linear model (abdomen, neck, biceps, wrist, age) for 252 adult men. Variables were selected on one half of the data, and inference was done on the other half, so the p-values and intervals are not biased by model selection. The model explains about 64% of the variance in body fat on the held-out half (adjusted R² = 0.645). I co-led the R code and led the diagnostics.

<p align="center"><img src="bodyfat-regression/figures/fig2_bodyfat_vs_abdomen.png" width="45%"></p>

### 3. Homeless Shelter Capacity and Seasonal Demand Across U.S. Cities
*LIS 407* · [Project page](homeless-shelter-dashboard/) · [Dashboard (PDF)](homeless-shelter-dashboard/dashboard.pdf) · [Policy brief (PDF)](homeless-shelter-dashboard/policy-brief.pdf)

A Tableau dashboard and six-page policy brief on shelter data from ten U.S. cities. Occupancy rises in autumn and winter, and the highest occupancy pressure is in Phoenix, Dallas, and Chicago. Some shelters are full while others have many empty beds, which points to coordination gaps rather than a shortage of total capacity.

<p align="center"><img src="homeless-shelter-dashboard/dashboard-preview.png" width="75%"></p>

### 4. TripFlow — UX Case Study
*LIS 470 · Spring 2026 · team of 5* · [Project page](tripflow-ux/) · [Case study (Medium)](https://medium.com/@jwu758/tripflow-ux-case-study-992238467526) · [Figma prototype](https://www.figma.com/design/5TmsinNEBb3pQAUbM8C4sJ/Interactive-Design?node-id=0-1&t=B1giaixuAQHttpqX-1)

A centralized, collaborative trip-planning app for college students. I proposed the concept and led paper prototyping. The work moved from five contextual inquiries and affinity mapping through storyboards and wireframes to a high-fidelity interactive Figma prototype.

### 5. Multi-Page Website + Teachable Machine Integration
*LIS 500* · [Project page](web-design/) · [Live site](https://earthtogabi.github.io/LIS500-project2-website/)

A hand-coded multi-page website extended with a custom Teachable Machine classifier that runs in the browser through TensorFlow.js. The site also includes a project statement on data, bias, and model limitations.

---

**Skills:** R (tidyverse, glmnet, randomForest, car, leaps) · Regression & machine learning · Tableau · UX research & Figma · HTML / CSS / JavaScript · Git & GitHub
