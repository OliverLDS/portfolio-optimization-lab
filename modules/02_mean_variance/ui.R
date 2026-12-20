title <- "02 · Mean–variance"
controls <- list(lambda = slider("Risk aversion", .2, 15, 3, .2), correlation = slider("Correlation shift", -1, 1, 0, .1), long_only = toggle("Long-only"))
module_ui <- function(id) experiment_ui(id, "Choose a trade-off between expected return and variance. The upper branch is the efficient frontier; the dashed curve has constant utility.",
  "maximize μ′w − λ w′Σw; 1′w = 1", "R/mean_variance.R; R/constraints.R", controls)
