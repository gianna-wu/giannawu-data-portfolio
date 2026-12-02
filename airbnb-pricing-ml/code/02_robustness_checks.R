suppressPackageStartupMessages({
  library(tidyverse); library(glmnet); library(randomForest)
})
# Robustness checks for "Airbnb Cross-City Pricing Study" (ECON 695, Spring 2026)
# Reproduces the main results and adds: attrition table, joint F-test, bootstrap CIs,
# test-set permutation importance, VIFs, out-of-fold neighbourhood medians, per-city R^2.
# Usage: Rscript code/02_robustness_checks.R [data_dir] [output_dir]
args <- commandArgs(trailingOnly = TRUE)
ddir <- if (length(args) >= 1) args[1] else "data"
odir <- if (length(args) >= 2) args[2] else file.path(ddir, "robustness_output")
dir.create(odir, showWarnings = FALSE)

rd <- function(f) suppressWarnings(read_csv(file.path(ddir, f), show_col_types = FALSE))
seattle <- rd("listingsSeattle.csv"); chicago <- rd("listingsChicago.csv"); washington <- rd("listingsDC.csv")
seattle$city <- "Seattle"; chicago$city <- "Chicago"; washington$city <- "Washington DC"
cat("raw n:", nrow(seattle), nrow(chicago), nrow(washington), "total", nrow(seattle)+nrow(chicago)+nrow(washington), "\n")
cat("superhost class:", class(seattle$host_is_superhost), "\n")

keep_cols <- c("city","price","room_type","accommodates","bedrooms","bathrooms_text",
  "number_of_reviews","review_scores_rating","minimum_nights","availability_365",
  "neighbourhood_cleansed","host_is_superhost","instant_bookable")
raw <- bind_rows(seattle %>% select(any_of(keep_cols)), chicago %>% select(any_of(keep_cols)),
                 washington %>% select(any_of(keep_cols)))
df <- raw %>% mutate(price = as.numeric(gsub("[$,]", "", price)))
df <- df %>% mutate(bathrooms = case_when(str_detect(bathrooms_text, "[Hh]alf") ~ 0.5,
       TRUE ~ suppressWarnings(as.numeric(str_extract(bathrooms_text, "[0-9]+\\.?[0-9]*"))))) %>% select(-bathrooms_text)
df <- df %>% mutate(room_type = as.factor(room_type), city = as.factor(city),
       host_is_superhost = as.numeric(host_is_superhost), instant_bookable = as.numeric(instant_bookable))
df_all <- df

# ---- Attrition by step (sequential) ----
att <- function(d, lab) { t <- table(d$city); cat(sprintf("%-45s total=%6d  Chi=%5d Sea=%5d DC=%5d\n", lab, nrow(d), t["Chicago"], t["Seattle"], t["Washington DC"])) }
att(df, "raw")
s1 <- df %>% filter(!is.na(price)); att(s1, "price non-missing")
s2 <- s1 %>% filter(price > 10, price < 1000); att(s2, "10 < price < 1000")
s3 <- s2 %>% filter(!is.na(bedrooms)); att(s3, "bedrooms non-missing")
s4 <- s3 %>% filter(!is.na(bathrooms)); att(s4, "bathrooms non-missing")
s5 <- s4 %>% filter(!is.na(review_scores_rating)); att(s5, "review_scores_rating non-missing")
s6 <- s5 %>% filter(!is.na(host_is_superhost), !is.na(instant_bookable)); att(s6, "superhost/instant non-missing")

df <- df %>% filter(!is.na(price), price > 10, price < 1000) %>%
  filter(!is.na(bedrooms), !is.na(bathrooms), !is.na(review_scores_rating)) %>%
  filter(!is.na(host_is_superhost), !is.na(instant_bookable))
cat("final n:", nrow(df), "\n"); print(table(df$city)); print(summary(df$price))
df <- df %>% mutate(log_price = log(price))

# retained vs excluded among listings with a price (descriptive)
cmp <- df_all %>% filter(!is.na(price), price > 10, price < 1000) %>%
  mutate(kept = !is.na(bedrooms) & !is.na(bathrooms) & !is.na(review_scores_rating) & !is.na(host_is_superhost) & !is.na(instant_bookable)) %>%
  group_by(kept) %>% summarise(n = n(), med_price = median(price), mean_reviews = mean(number_of_reviews, na.rm=TRUE),
    share_zero_reviews = mean(number_of_reviews == 0, na.rm=TRUE), med_avail = median(availability_365, na.rm=TRUE),
    share_entire = mean(room_type == "Entire home/apt"))
print(cmp)
cat("raw rows with missing price:", sum(is.na(df_all$price)), " missing review score:", sum(is.na(df_all$review_scores_rating)), "\n")
cat("missing price & zero reviews overlap: share of missing-price rows with 0 reviews:", mean(df_all$number_of_reviews[is.na(df_all$price)]==0), "\n")

# ---- Split as in original ----
set.seed(42)
train_index <- sample(seq_len(nrow(df)), size = 0.8 * nrow(df))
train <- df[train_index, ]; test <- df[-train_index, ]
cat("train/test:", nrow(train), nrow(test), "\n"); print(table(test$city))

add_nb <- function(train, test) {
  lk <- train %>% group_by(city, neighbourhood_cleansed) %>%
    summarise(neighbourhood_median_price = median(price, na.rm = TRUE), .groups = "drop")
  tr <- train %>% left_join(lk, by = c("city", "neighbourhood_cleansed"))
  te <- test %>% left_join(lk, by = c("city", "neighbourhood_cleansed"))
  nmiss <- sum(is.na(te$neighbourhood_median_price))
  te <- te %>% group_by(city) %>% mutate(neighbourhood_median_price = ifelse(is.na(neighbourhood_median_price),
      median(tr$neighbourhood_median_price[tr$city == first(city)], na.rm = TRUE), neighbourhood_median_price)) %>% ungroup()
  list(train = tr, test = te, nmiss = nmiss, lk = lk)
}
nb <- add_nb(train, test); train <- nb$train; test <- nb$test
cat("test listings with unseen neighbourhood:", nb$nmiss, "\n")
cat("neighbourhoods:", nrow(nb$lk), " median train listings per nbhd:", median(table(paste(train$city, train$neighbourhood_cleansed))), "\n")
cat("nbhds with <=5 train listings:", sum(table(paste(train$city, train$neighbourhood_cleansed)) <= 5), "\n")

features <- c("accommodates","bedrooms","bathrooms","number_of_reviews","review_scores_rating",
  "minimum_nights","availability_365","host_is_superhost","instant_bookable","room_type","city","neighbourhood_median_price")
mk_X <- function(tr, te) {
  Xtr <- model.matrix(~ . - 1, data = tr[, features]); Xte <- model.matrix(~ . - 1, data = te[, features])
  for (col in setdiff(colnames(Xtr), colnames(Xte))) Xte <- cbind(Xte, setNames(data.frame(0), col))
  list(Xtr = Xtr, Xte = as.matrix(Xte[, colnames(Xtr)]))
}
X <- mk_X(train, test); y_test <- test$log_price
fml <- log_price ~ accommodates + bedrooms + bathrooms + number_of_reviews + review_scores_rating +
  minimum_nights + availability_365 + host_is_superhost + instant_bookable + room_type + city + neighbourhood_median_price
rmse <- function(p, y) sqrt(mean((p - y)^2)); mae <- function(p, y) mean(abs(p - y))

ols <- lm(fml, data = train); ols_pred <- predict(ols, newdata = test)
cat("\n=== OLS summary ===\n"); print(summary(ols)$coefficients |> round(5)); cat("R2:", summary(ols)$r.squared, "\n")
set.seed(42); lasso_cv <- cv.glmnet(X$Xtr, train$log_price, alpha = 1)
lasso_pred <- as.numeric(predict(lasso_cv, s = lasso_cv$lambda.min, newx = X$Xte))
cat("lambda.min:", lasso_cv$lambda.min, " lambda.1se:", lasso_cv$lambda.1se, " nfolds default\n")
print(coef(lasso_cv, s = lasso_cv$lambda.min))
set.seed(42)
rf <- randomForest(fml, data = train, ntree = 500, importance = TRUE)
print(rf)  # shows mtry
rf_pred <- predict(rf, newdata = test)
inter <- lm(update(fml, . ~ . + accommodates:room_type + accommodates:city), data = train)
inter_pred <- predict(inter, newdata = test)
cat("\n=== Interaction summary (interaction rows) ===\n")
ci <- summary(inter)$coefficients; print(round(ci[grep(":", rownames(ci)), ], 5))
inter_rt <- lm(update(fml, . ~ . + accommodates:room_type), data = train)
cat("\nJoint F-test of accommodates:city (2 restrictions):\n"); print(anova(inter_rt, inter))
cat("CI for city-slope differences:\n"); print(round(confint(inter)[grep("accommodates:city", names(coef(inter))), ], 4))

res <- tibble(Model = c("OLS","OLS+inter","LASSO","RF"),
  RMSE = c(rmse(ols_pred,y_test), rmse(inter_pred,y_test), rmse(lasso_pred,y_test), rmse(rf_pred,y_test)),
  MAE  = c(mae(ols_pred,y_test), mae(inter_pred,y_test), mae(lasso_pred,y_test), mae(rf_pred,y_test)))
cat("\n=== Table 1 reproduction ===\n"); print(res, digits = 6)

# ---- Bootstrap CIs on test set ----
set.seed(2026); B <- 2000; n <- length(y_test)
bs <- replicate(B, { i <- sample.int(n, n, TRUE)
  c(ols = rmse(ols_pred[i], y_test[i]), rf = rmse(rf_pred[i], y_test[i]),
    diff = rmse(ols_pred[i], y_test[i]) - rmse(rf_pred[i], y_test[i]),
    pct = 1 - rmse(rf_pred[i], y_test[i]) / rmse(ols_pred[i], y_test[i]),
    inter_diff = rmse(ols_pred[i], y_test[i]) - rmse(inter_pred[i], y_test[i])) })
cat("\n=== Bootstrap 95% CIs (test set, B=2000) ===\n"); print(round(apply(bs, 1, quantile, c(.025,.975)), 4))

# ---- Test-set permutation importance for RF ----
set.seed(7)
vars <- c("accommodates","bedrooms","bathrooms","number_of_reviews","review_scores_rating","minimum_nights",
  "availability_365","host_is_superhost","instant_bookable","room_type","city","neighbourhood_median_price")
base <- rmse(rf_pred, y_test)
pi <- map_dfr(vars, function(v) { inc <- replicate(10, { tt <- test; tt[[v]] <- sample(tt[[v]]); rmse(predict(rf, tt), y_test) - base })
  tibble(variable = v, mean_inc = mean(inc), sd_inc = sd(inc)) }) %>% arrange(desc(mean_inc))
cat("\n=== Test-set permutation importance (RMSE increase, 10 perms) ===\n"); print(pi, n = 20)
write_csv(pi, file.path(odir, "perm_importance.csv"))
cat("\n=== randomForest OOB %IncMSE (her varImpPlot type=1) ===\n"); print(round(importance(rf, type = 1)[order(-importance(rf, type=1)[,1]), , drop=FALSE], 2))

# ---- VIFs ----
num <- c("accommodates","bedrooms","bathrooms","number_of_reviews","review_scores_rating","minimum_nights","availability_365","neighbourhood_median_price")
vif <- sapply(num, function(v) { r2 <- summary(lm(reformulate(setdiff(num, v), v), data = train))$r.squared; 1/(1-r2) })
cat("\n=== VIFs (numeric predictors) ===\n"); print(round(vif, 2))

# ---- Leakage check: out-of-fold neighbourhood medians in training ----
set.seed(42); K <- 5; fold <- sample(rep(1:K, length.out = nrow(train)))
oof <- numeric(nrow(train))
for (k in 1:K) {
  lk <- train[fold != k, ] %>% group_by(city, neighbourhood_cleansed) %>% summarise(m = median(price), .groups = "drop")
  cm <- train[fold != k, ] %>% group_by(city) %>% summarise(cmed = median(price), .groups = "drop")
  sub <- train[fold == k, c("city","neighbourhood_cleansed")] %>% left_join(lk, by = c("city","neighbourhood_cleansed")) %>% left_join(cm, by = "city")
  oof[fold == k] <- ifelse(is.na(sub$m), sub$cmed, sub$m)
}
train_oof <- train; train_oof$neighbourhood_median_price <- oof
cat("\ncor(in-fold vs OOF nbhd median) in train:", cor(train$neighbourhood_median_price, oof), "\n")
ols_o <- lm(fml, data = train_oof); Xo <- mk_X(train_oof, test)
set.seed(42); lasso_o <- cv.glmnet(Xo$Xtr, train_oof$log_price, alpha = 1)
set.seed(42); rf_o <- randomForest(fml, data = train_oof, ntree = 500)
po <- c(OLS = rmse(predict(ols_o, test), y_test), LASSO = rmse(as.numeric(predict(lasso_o, s = lasso_o$lambda.min, newx = Xo$Xte)), y_test), RF = rmse(predict(rf_o, test), y_test))
pm <- c(OLS = mae(predict(ols_o, test), y_test), LASSO = mae(as.numeric(predict(lasso_o, s = lasso_o$lambda.min, newx = Xo$Xte)), y_test), RF = mae(predict(rf_o, test), y_test))
cat("=== Test RMSE with OOF encoding ===\n"); print(round(po, 4)); print(round(pm, 4))
cat("LASSO CV error min: original", min(lasso_cv$cvm), " oof", min(lasso_o$cvm), " lambda oof", lasso_o$lambda.min, "\n")
cat("OLS coef nbhd original", coef(ols)["neighbourhood_median_price"], " oof", coef(ols_o)["neighbourhood_median_price"], "\n")
cat("RF OOB MSE original", tail(rf$mse,1), " oof", tail(rf_o$mse,1), " test MSE orig", mean((rf_pred-y_test)^2), "\n")

# ---- Per-city models exactly as her Step 17 ----
cat("\n=== Per-city (separate models per city, as in original) ===\n")
fml_c <- update(fml, . ~ . - city)
pc <- map_dfr(c("Seattle","Chicago","Washington DC"), function(cn) {
  trc <- train %>% filter(city == cn); tec <- test %>% filter(city == cn)
  m <- lm(fml_c, data = trc); set.seed(42); r <- randomForest(fml_c, data = trc, ntree = 500)
  po <- predict(m, tec); pr <- predict(r, tec); sdy <- sd(tec$log_price)
  tibble(city = cn, n_train = nrow(trc), n_test = nrow(tec), sd_logp_test = sdy,
    ols_rmse = rmse(po, tec$log_price), rf_rmse = rmse(pr, tec$log_price),
    ols_mae = mae(po, tec$log_price), rf_mae = mae(pr, tec$log_price),
    ols_r2 = 1 - mean((po-tec$log_price)^2)/mean((tec$log_price-mean(tec$log_price))^2),
    rf_r2  = 1 - mean((pr-tec$log_price)^2)/mean((tec$log_price-mean(tec$log_price))^2),
    within_nb_sd = { g <- trc %>% group_by(neighbourhood_cleansed) %>% filter(n() >= 5) %>% mutate(d = log_price - mean(log_price)); sd(g$d) },
    pooled_rf_rmse = rmse(rf_pred[test$city == cn], y_test[test$city == cn]),
    pooled_ols_rmse = rmse(ols_pred[test$city == cn], y_test[test$city == cn]))
})
print(pc, width = Inf)
write_csv(pc, file.path(odir, "per_city.csv"))
saveRDS(list(res = res, bs = bs, pi = pi, vif = vif, po = po, pm = pm, pc = pc), file.path(odir, "results.rds"))
