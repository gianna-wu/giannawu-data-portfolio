rm(list=ls())

# 1. Read the data and check the variables
bodyfat <- read.csv("BodyFat.csv") #Read the csv
print(head(bodyfat))
print(summary(bodyfat))
all_vars <- c("BODYFAT","ABDOMEN","ADIPOSITY","WEIGHT",
              "HEIGHT","NECK","CHEST","HIP","THIGH",
              "KNEE","ANKLE","BICEPS","FOREARM","WRIST","AGE")

summary_stats <- data.frame(
  Variable = names(bodyfat[, all_vars]),
  Mean = round(colMeans(bodyfat[, all_vars]), 2),
  SD = round(apply(bodyfat[, all_vars], 2, sd), 2)
)
print(summary_stats)

# 2. Clean Data
bodyfat$BODYFAT_siri <- round(495 / bodyfat$DENSITY - 450, 1)
bodyfat$siri_diff <- round(abs(bodyfat$BODYFAT - bodyfat$BODYFAT_siri), 1)

print(bodyfat[bodyfat$siri_diff > 5,
              c("IDNO", "BODYFAT", "BODYFAT_siri", "siri_diff", "DENSITY")])

print(bodyfat[bodyfat$BODYFAT <= 2, c("IDNO", "BODYFAT", "DENSITY")])
print(bodyfat[bodyfat$HEIGHT < 60, c("IDNO", "HEIGHT", "WEIGHT")])

bodyfat_clean <- bodyfat[!(bodyfat$IDNO %in% c(42, 48, 96, 172, 182)), ]

cat("\nOriginal dataset rows:", nrow(bodyfat), "\n")
cat("Cleaned dataset rows:", nrow(bodyfat_clean), "\n")
cat("Rows removed:", nrow(bodyfat) - nrow(bodyfat_clean), "\n")

# 3. Exploratory plots
cor_vals <- cor(bodyfat_clean[, all_vars])
print(round(sort(cor_vals["BODYFAT",], decreasing = TRUE), 2))

pairs(bodyfat_clean[, c("BODYFAT", "ABDOMEN", "ADIPOSITY", 
                        "CHEST", "HIP", "WEIGHT")],
      main = "Scatterplot Matrix: Top 5 Correlated Variables with BODYFAT",
      pch = 19,
      col = "steelblue",
      cex = 0.5)

hist(bodyfat_clean$BODYFAT,
     main = "Distribution of Body Fat %",
     xlab = "Body Fat (%)",
     col  = "steelblue",
     breaks = 20)

plot(bodyfat_clean$ABDOMEN, bodyfat_clean$BODYFAT,
     main = "BODYFAT vs ABDOMEN",
     xlab = "ABDOMEN",
     ylab = "BODYFAT")
abline(lm(BODYFAT ~ ABDOMEN, data = bodyfat_clean), col = "red", lwd = 2)


# 4. Sample Splitting
set.seed(100)

randomIndex <- sample(1:nrow(bodyfat_clean))
modelsampleIndex <- randomIndex[1:floor(nrow(bodyfat_clean) * 0.5)]
infersampleIndex <- randomIndex[(floor(nrow(bodyfat_clean) * 0.5) + 1):length(randomIndex)]

bodyfat_model <- bodyfat_clean[modelsampleIndex, ]
bodyfat_infer <- bodyfat_clean[infersampleIndex, ]

cat("\nModel selection sample size:", nrow(bodyfat_model), "\n")
cat("Inference sample size:", nrow(bodyfat_infer), "\n")


# 5. Model Building / Variable Selection
# Use ONLY bodyfat_model for selection

full_model <- lm(BODYFAT ~ ABDOMEN + ADIPOSITY + CHEST + HIP + WEIGHT + 
                   THIGH + KNEE + NECK + BICEPS + FOREARM + 
                   WRIST + AGE + ANKLE, 
                 data = bodyfat_model)
# HEIGHT excluded from full model due to near-zero correlation with BODYFAT (r = -0.05)
summary(full_model)

library(car)

print(vif(full_model))

# Step 1: Remove variables with high multicollinearity
# Remove WEIGHT (highest VIF)
model_v2 <- lm(BODYFAT ~ ABDOMEN + ADIPOSITY + CHEST + HIP +
                 THIGH + KNEE + NECK + BICEPS + FOREARM + WRIST + AGE + ANKLE,
               data = bodyfat_model)
print(vif(model_v2))

# Remove ADIPOSITY (highest VIF after removing WEIGHT)
model_v3 <- lm(BODYFAT ~ ABDOMEN + CHEST + HIP +
                 THIGH + KNEE + NECK + BICEPS + FOREARM + WRIST + AGE + ANKLE,
               data = bodyfat_model)
print(vif(model_v3))

# Remove HIP
model_v4 <- lm(BODYFAT ~ ABDOMEN + CHEST + THIGH + 
                 KNEE + NECK + BICEPS + FOREARM + WRIST + AGE + ANKLE,
               data = bodyfat_model)
print(vif(model_v4))

# Remove CHEST
model_v5 <- lm(BODYFAT ~ ABDOMEN + THIGH + KNEE + 
                 NECK + BICEPS + FOREARM + WRIST + AGE + ANKLE,
               data = bodyfat_model)
print(vif(model_v5))

# Remove THIGH
model_v6 <- lm(BODYFAT ~ ABDOMEN + KNEE + NECK + 
                 BICEPS + FOREARM + WRIST + AGE + ANKLE,
               data = bodyfat_model)
print(vif(model_v6))


# Step 2: Best subset using adjusted R-squared
library(leaps)

X <- model.matrix(model_v6)[, -1]

best_sub <- regsubsets(X, bodyfat_model$BODYFAT, nvmax = 8)
best_summary <- summary(best_sub)

print(best_summary$adjr2)

plot(best_summary$adjr2,
     xlab = "Number of Variables",
     ylab = "Adjusted R²",
     main = "Best Subsets - Adjusted R²",
     type = "b", pch = 19, col = "steelblue")

best_n <- which.max(best_summary$adjr2)

points(best_n, best_summary$adjr2[best_n],
       col = "red", pch = 19, cex = 1.5)

cat("\nBest number of variables by adjusted R-squared:", best_n, "\n")
cat("Variables selected by best subset:\n")
print(names(coef(best_sub, best_n)))


# Step 3: Backward AIC
step_model <- step(model_v6, direction = "backward")

print(formula(step_model))
summary(step_model)


# 6. Diagnostics on selected model using ONLY the model-selection sample
# The model-selection sample is used for:
# variable selection, diagnostics, and decisions about influential observations.

selected_model <- step_model

print(formula(selected_model))
summary(selected_model)

par(mfrow = c(2, 2))
plot(selected_model)
par(mfrow = c(1, 1))

# Standardized residuals
std_res <- rstandard(selected_model)
outliers_y <- which(abs(std_res) > 3)
cat("\n=== Outliers in Y from model-selection sample ===\n")
print(bodyfat_model[outliers_y, c("IDNO", "BODYFAT")])

# Leverage
hat_values <- hatvalues(selected_model)
n <- nrow(bodyfat_model)
p <- length(coef(selected_model)) - 1
threshold_lev <- 2 * (p + 1) / n
outliers_x <- which(hat_values > threshold_lev)
cat("\n=== High leverage points from model-selection sample ===\n")
print(bodyfat_model[outliers_x, c("IDNO", "BODYFAT")])

# Cook's distance
cooks_d <- cooks.distance(selected_model)
threshold_cooks <- 4 / n
outliers_inf <- which(cooks_d > threshold_cooks)
cat("\n=== Influential points from model-selection sample ===\n")
print(bodyfat_model[outliers_inf, c("IDNO", "BODYFAT")])

plot(cooks_d, type = "h",
     main = "Cook's Distance: Model-Selection Sample",
     ylab = "Cook's Distance",
     xlab = "Index")
abline(h = threshold_cooks, col = "red", lty = 2)
text(which(cooks_d > threshold_cooks),
     cooks_d[cooks_d > threshold_cooks],
     labels = bodyfat_model$IDNO[cooks_d > threshold_cooks],
     pos = 3, cex = 0.7)

# Remove IDNO 216: flagged as both high leverage and influential (Cook's D > 4 / n)
bodyfat_model_clean <- bodyfat_model[bodyfat_model$IDNO != 216, ]

# Refit the same selected formula without IDNO 216
selected_model_without_influential <- lm(formula(selected_model),
                                         data = bodyfat_model_clean)

# Compare coefficients and metrics before vs after removal
comparison <- cbind(
  Before = coef(selected_model),
  After  = coef(selected_model_without_influential)
)
print(round(comparison, 4))

cat("\nAdj-R² Before:", round(summary(selected_model)$adj.r.squared, 4))
cat("\nAdj-R² After: ", round(summary(selected_model_without_influential)$adj.r.squared, 4))
cat("\nRSE Before:", round(summary(selected_model)$sigma, 4))
cat("\nRSE After: ", round(summary(selected_model_without_influential)$sigma, 4), "\n")

# Diagnostic plots after removal
par(mfrow = c(2, 2))
plot(selected_model_without_influential)
par(mfrow = c(1, 1))

# 7. Honest inference using ONLY the inference sample
final_formula <- formula(selected_model)

final_model_infer <- lm(final_formula, data = bodyfat_infer)

summary_final <- summary(final_model_infer)
print(summary_final)

cat("\n=== Overall F-test on Inference Sample ===\n")
cat("H0: All coefficients = 0\n")
cat("H1: At least one coefficient is not 0\n")
cat("F-statistic:", summary_final$fstatistic[1], "\n")
cat("p-value:", pf(summary_final$fstatistic[1],
                   summary_final$fstatistic[2],
                   summary_final$fstatistic[3],
                   lower.tail = FALSE), "\n")

cat("\n=== 95% Confidence Intervals from Inference Sample ===\n")
print(round(confint(final_model_infer, level = 0.95), 3))

# 8. Prediction
new_person <- data.frame(
  ABDOMEN = 92.0,
  NECK    = 38.0,
  BICEPS  = 32.0,
  WRIST   = 18.0,
  AGE     = 35
)

pred <- predict(final_model_infer,
                newdata  = new_person,
                interval = "prediction",
                level    = 0.95)

cat("\n=== Prediction for new individual ===\n")
print(new_person)
cat("Predicted BODYFAT:", round(pred[1], 2), "%\n")
cat("95% Prediction Interval: (",
    round(pred[2], 2), "%,",
    round(pred[3], 2), "%)\n")