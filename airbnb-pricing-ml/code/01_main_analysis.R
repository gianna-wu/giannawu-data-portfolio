rm(list=ls())

# Step 1: Load Libraries

# install.packages("tidyverse")

# install.packages("glmnet")
# install.packages("randomForest")
# install.packages("corrplot")

library(tidyverse)

library(glmnet)
library(randomForest)
library(corrplot)

# Step 2: Read Data (R can read .gz directly, no need to unzip)

seattle    <- read_csv("data/listingsSeattle.csv")
chicago    <- read_csv("data/listingsChicago.csv")
washington <- read_csv("data/listingsDC.csv")

# Add city label to each
seattle$city    <- "Seattle"
chicago$city    <- "Chicago"
washington$city <- "Washington DC"

# Step 3: Select Relevant Columns

keep_cols <- c(
  "city",
  "price",                  # Target variable
  "room_type",              # Entire home / Private room / Shared
  "accommodates",           # How many guests
  "bedrooms",
  "bathrooms_text",         # e.g. "1 bath", needs cleaning
  "number_of_reviews",
  "review_scores_rating",
  "minimum_nights",
  "availability_365",
  "neighbourhood_cleansed", # Cleaned neighbourhood name
  "host_is_superhost",
  "instant_bookable"
)

seattle    <- seattle    %>% select(any_of(keep_cols))
chicago    <- chicago    %>% select(any_of(keep_cols))
washington <- washington %>% select(any_of(keep_cols))

# Step 4: Merge All Cities
df <- bind_rows(seattle, chicago, washington)

# Step 5: Clean Price Column  "$1,200.00" → 1200
df <- df %>%
  mutate(price = as.numeric(gsub("[$,]", "", price)))

# Step 6: Clean Bathrooms  "1 bath" → 1
df <- df %>%
  mutate(bathrooms = case_when(
    str_detect(bathrooms_text, "[Hh]alf") ~ 0.5,
    TRUE ~ as.numeric(str_extract(bathrooms_text, "[0-9]+\\.?[0-9]*"))
  )) %>%
  select(-bathrooms_text)

# Step 7: Convert Categorical Variables
df <- df %>%
  mutate(
    room_type         = as.factor(room_type),
    city              = as.factor(city),
    host_is_superhost = as.numeric(host_is_superhost),
    instant_bookable  = as.numeric(instant_bookable)
  )

# Step 8: Remove Missing & Outliers

df <- df %>%
  filter(!is.na(price), price > 10, price < 1000) %>%
  filter(!is.na(bedrooms), !is.na(bathrooms), !is.na(review_scores_rating)) %>%
  filter(!is.na(host_is_superhost), !is.na(instant_bookable))

# Step 9: Quick Check

dim(df)
summary(df$price)
table(df$city)

# EDA 1: EDA - Price Distribution by City
ggplot(df, aes(x = price, fill = city)) +
  geom_histogram(bins = 50, alpha = 0.7) +
  facet_wrap(~city) +
  labs(title = "Price Distribution by City",
       x = "Price (USD)", y = "Count") +
  theme_minimal()

# EDA 2: Log-transform price & visualize
df <- df %>%
  mutate(log_price = log(price))

ggplot(df, aes(x = log_price, fill = city)) +
  geom_histogram(bins = 50, alpha = 0.7) +
  facet_wrap(~city) +
  labs(title = "Log(Price) Distribution by City",
       x = "log(Price)", y = "Count") +
  theme_minimal()

# EDA 3: Boxplot - Price by City and Room Type
ggplot(df, aes(x = city, y = log_price, fill = city)) +
  geom_boxplot(alpha = 0.7) +
  facet_wrap(~room_type) +
  labs(title = "Log(Price) by City and Room Type",
       x = "City", y = "log(Price)") +
  theme_minimal() +
  theme(legend.position = "none",
        axis.text.x = element_text(angle = 15, hjust = 1))

ggplot(df, aes(x = accommodates, y = log_price, color = city)) +
  geom_smooth(method = "lm", se = FALSE) +
  labs(title = "Accommodates vs Log(Price) by City",
       x = "Number of Guests", y = "log(Price)") +
  theme_minimal()

df %>%
  group_by(city, room_type) %>%
  summarise(mean_price = mean(price), .groups = "drop") %>%
  ggplot(aes(x = room_type, y = mean_price, fill = city)) +
  geom_bar(stat = "identity", position = "dodge") +
  labs(title = "Mean Price by Room Type and City",
       x = "Room Type", y = "Mean Price (USD)") +
  theme_minimal() +
  theme(axis.text.x = element_text(angle = 15, hjust = 1))
#EDA 4 heatmap between variables
num_vars <- df %>%
  select(log_price, accommodates, bedrooms, bathrooms,
         number_of_reviews, review_scores_rating,
         minimum_nights, availability_365)

cor_matrix <- cor(num_vars, use = "complete.obs")

corrplot(cor_matrix, 
         method = "color",
         type = "upper",
         tl.cex = 0.8,
         addCoef.col = "black",
         number.cex = 0.7,
         title = "Correlation Heatmap of Some Variables",
         mar = c(0,0,1,0))

# EDA 5 Neighborhood Top 10
df %>%
  group_by(city, neighbourhood_cleansed) %>%
  summarise(median_price = median(price), n = n()) %>%
  filter(n >= 10) %>%
  group_by(city) %>%
  slice_max(median_price, n = 10) %>%
  ggplot(aes(x = reorder(neighbourhood_cleansed, median_price), 
             y = median_price, fill = city)) +
  geom_col() + coord_flip() +
  facet_wrap(~city, scales = "free_y") +
  labs(title = "Top 10 Most Expensive Neighbourhoods by City")

#EDA 6 Superhost vs Price
df %>%
  filter(!is.na(host_is_superhost)) %>%
  ggplot(aes(x = factor(host_is_superhost), y = log_price, fill = city)) +
  geom_boxplot(alpha = 0.7) +
  facet_wrap(~city) +
  labs(title = "Log(Price) by Superhost Status",
       x = "Is Superhost (1 = Yes)")

# Model
# Step 10: Train/Test Split
set.seed(42)
train_index <- sample(seq_len(nrow(df)), size = 0.8 * nrow(df))
train <- df[train_index, ]
test  <- df[-train_index, ]

# calculate neighbourhood median with train data
neighbourhood_lookup <- train %>%
  group_by(city, neighbourhood_cleansed) %>%
  summarise(neighbourhood_median_price = median(price, na.rm = TRUE),
            .groups = "drop")

train <- train %>%
  left_join(neighbourhood_lookup, by = c("city", "neighbourhood_cleansed"))

test <- test %>%
  left_join(neighbourhood_lookup, by = c("city", "neighbourhood_cleansed")) %>%
  group_by(city) %>%
  mutate(neighbourhood_median_price = ifelse(
    is.na(neighbourhood_median_price),
    median(train$neighbourhood_median_price[train$city == first(city)], na.rm = TRUE),
    neighbourhood_median_price
  )) %>%
  ungroup()

# Step 11: Preparation（OLS&LASSO）

features <- c("accommodates", "bedrooms", "bathrooms",
              "number_of_reviews", "review_scores_rating",
              "minimum_nights", "availability_365",
              "host_is_superhost", "instant_bookable",
              "room_type", "city", "neighbourhood_median_price")

X_train <- model.matrix(~ . - 1, data = train[, features])
X_test  <- model.matrix(~ . - 1, data = test[, features])

# Align columns: ensure X_test has same columns as X_train (same order)
missing_cols <- setdiff(colnames(X_train), colnames(X_test))
for (col in missing_cols) X_test <- cbind(X_test, setNames(data.frame(0), col))
X_test <- X_test[, colnames(X_train)]

y_train <- train$log_price
y_test  <- test$log_price

# Step 12: Model 1 — OLS Baseline
ols_model <- lm(log_price ~ accommodates + bedrooms + bathrooms +
                  number_of_reviews + review_scores_rating +
                  minimum_nights + availability_365 +
                  host_is_superhost + instant_bookable +
                  room_type + city + neighbourhood_median_price,
                data = train)

summary(ols_model)

# Estimate
ols_pred <- predict(ols_model, newdata = test)

ols_rmse <- sqrt(mean((ols_pred - y_test)^2))
ols_mae  <- mean(abs(ols_pred - y_test))

cat("OLS RMSE:", round(ols_rmse, 4), "\n")
cat("OLS MAE: ", round(ols_mae,  4), "\n")

# Step 13: Model 2 — LASSO
set.seed(42)

lasso_cv <- cv.glmnet(X_train, y_train, alpha = 1)

# best lambda
best_lambda <- lasso_cv$lambda.min
cat("Best lambda:", round(best_lambda, 5), "\n")

# Estimate
lasso_pred <- predict(lasso_cv, s = best_lambda, newx = X_test)

lasso_rmse <- sqrt(mean((lasso_pred - y_test)^2))
lasso_mae  <- mean(abs(lasso_pred - y_test))

cat("LASSO RMSE:", round(lasso_rmse, 4), "\n")
cat("LASSO MAE: ", round(lasso_mae,  4), "\n")

lasso_coef <- coef(lasso_cv, s = best_lambda)
print(lasso_coef)

# Step 14: Model 3 — Random Forest
set.seed(42)

rf_model <- randomForest(log_price ~ accommodates + bedrooms + bathrooms +
                           number_of_reviews + review_scores_rating +
                           minimum_nights + availability_365 +
                           host_is_superhost + instant_bookable +
                           room_type + city + neighbourhood_median_price,
                         data = train,
                         ntree = 500,
                         importance = TRUE)

# Estimate
rf_pred <- predict(rf_model, newdata = test)

rf_rmse <- sqrt(mean((rf_pred - test$log_price)^2))
rf_mae  <- mean(abs(rf_pred - test$log_price))

cat("RF RMSE:", round(rf_rmse, 4), "\n")
cat("RF MAE: ", round(rf_mae,  4), "\n")

# Step 15: Model Comparison
results <- data.frame(
  Model = c("OLS", "LASSO", "Random Forest"),
  RMSE  = c(ols_rmse, lasso_rmse, rf_rmse),
  MAE   = c(ols_mae,  lasso_mae,  rf_mae)
)

print(results)

# Visualization
results_long <- results %>%
  pivot_longer(cols = c(RMSE, MAE), 
               names_to = "Metric", 
               values_to = "Value")

ggplot(results_long, aes(x = Model, y = Value, fill = Model)) +
  geom_col() +
  facet_wrap(~Metric, scales = "free_y") +
  labs(title = "Model Comparison: RMSE and MAE") +
  theme_minimal() +
  theme(legend.position = "none")

# Step 16: Variable Importance Plot (Random Forest)
varImpPlot(rf_model,
           type = 1,
           main = "Variable Importance (Random Forest)")

# Step 17: Per-City Analysis
cities <- c("Seattle", "Chicago", "Washington DC")
city_results <- data.frame()

for (city_name in cities) {
  
  train_city <- train %>% filter(city == city_name)
  test_city  <- test  %>% filter(city == city_name)
  
  # OLS
  m <- lm(log_price ~ accommodates + bedrooms + bathrooms +
            number_of_reviews + review_scores_rating +
            minimum_nights + availability_365 +
            host_is_superhost + instant_bookable + 
            room_type + neighbourhood_median_price,
          data = train_city)
  
  pred <- predict(m, newdata = test_city)
  rmse <- sqrt(mean((pred - test_city$log_price)^2))
  mae  <- mean(abs(pred - test_city$log_price))
  
  city_results <- rbind(city_results,
                        data.frame(City  = city_name,
                                   Model = "OLS",
                                   RMSE  = round(rmse, 4),
                                   MAE   = round(mae,  4)))
  
  # Random Forest
  set.seed(42)
  rf <- randomForest(log_price ~ accommodates + bedrooms + bathrooms +
                       number_of_reviews + review_scores_rating +
                       minimum_nights + availability_365 +
                       host_is_superhost + instant_bookable + 
                       room_type + neighbourhood_median_price,
                     data = train_city,
                     ntree = 500)
  
  pred_rf <- predict(rf, newdata = test_city)
  rmse_rf <- sqrt(mean((pred_rf - test_city$log_price)^2))
  mae_rf  <- mean(abs(pred_rf - test_city$log_price))
  
  city_results <- rbind(city_results,
                        data.frame(City  = city_name,
                                   Model = "Random Forest",
                                   RMSE  = round(rmse_rf, 4),
                                   MAE   = round(mae_rf,  4)))
}

print(city_results)

# Visualization
ggplot(city_results, aes(x = City, y = RMSE, fill = Model)) +
  geom_col(position = "dodge") +
  labs(title = "RMSE by City and Model") +
  theme_minimal()

# City Comparison
for (city_name in cities) {
  train_city <- train %>% filter(city == city_name)
  m <- lm(log_price ~ accommodates + bedrooms + bathrooms +
            number_of_reviews + review_scores_rating +
            minimum_nights + availability_365 +
            host_is_superhost + instant_bookable + 
            room_type + neighbourhood_median_price,
          data = train_city)
  cat("\n===", city_name, "===\n")
  print(round(coef(m), 4))
}

## try different ols with interaction
ols_interact <- lm(log_price ~ accommodates + bedrooms + bathrooms +
                     number_of_reviews + review_scores_rating +
                     minimum_nights + availability_365 +
                     host_is_superhost + instant_bookable +
                     room_type + city + neighbourhood_median_price +
                     accommodates:room_type +   # interaction 1
                     accommodates:city,         # interaction 2
                   data = train)

summary(ols_interact)

pred_interact <- predict(ols_interact, newdata = test)
rmse_interact <- sqrt(mean((pred_interact - y_test)^2))
mae_interact  <- mean(abs(pred_interact - y_test))

cat("OLS with Interaction RMSE:", round(rmse_interact, 4), "\n")
cat("OLS with Interaction MAE: ", round(mae_interact, 4), "\n")

