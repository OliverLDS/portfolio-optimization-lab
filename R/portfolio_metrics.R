portfolio_metrics <- function(w, mu, covariance, rf = 0) {
  validate_problem(mu, covariance)
  stopifnot(length(w) == length(mu), length(rf) == 1, is.finite(rf))
  check_weights(w, long_only = FALSE)
  variance <- max(0, drop(crossprod(w, covariance %*% w)))
  risk <- sqrt(variance)
  expected <- sum(w * mu)
  concentration <- sum(w^2)
  c(return = expected, variance = variance, volatility = risk,
    sharpe = if (risk > 0) (expected - rf) / risk else NA_real_,
    concentration = concentration, max_weight = max(w),
    effective_assets = 1 / concentration)
}
