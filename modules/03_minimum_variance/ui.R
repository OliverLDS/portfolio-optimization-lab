title <- "03 · Minimum variance"
controls <- list(correlation = slider("Correlation shift", -1, 1, 0, .1), vol = slider("Treasury volatility multiplier", .3, 3, 1, .1), long_only = toggle("Long-only"))
module_ui <- function(id) experiment_ui(id, "Minimize portfolio variance using covariance alone. Compare the minimum-risk point and its allocation as bond volatility and correlations vary.",
  "minimize w′Σw; 1′w = 1", "R/minimum_variance.R", controls)
