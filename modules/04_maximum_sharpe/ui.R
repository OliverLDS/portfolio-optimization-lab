title <- "04 · Maximum Sharpe"
controls <- list(rf = slider("Annual risk-free rate (%)", 0, 12, 2, .25), correlation = slider("Correlation shift", -1, 1, 0, .1))
module_ui <- function(id) experiment_ui(id, "The tangency portfolio maximizes excess return per unit of volatility. The dashed capital allocation line uses the selected risk-free rate.",
  "maximize (μ′w − rf)/√(w′Σw)", "R/maximum_sharpe.R", controls)
