suppressPackageStartupMessages(library(tidyverse))
args <- commandArgs(trailingOnly = TRUE)
pi <- read_csv(args[1], show_col_types = FALSE)
p <- ggplot(pi, aes(x = reorder(variable, mean_inc), y = mean_inc)) +
  geom_col(fill = "#4C72B0", width = 0.7) +
  geom_errorbar(aes(ymin = mean_inc - sd_inc, ymax = mean_inc + sd_inc), width = 0.25, colour = "grey30") +
  coord_flip() +
  labs(x = NULL, y = "Increase in test-set RMSE when the variable is permuted (log points)") +
  theme_minimal(base_size = 12)
ggsave(args[2], p, width = 7.5, height = 4.2, dpi = 220, bg = "white")
