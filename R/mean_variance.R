mean_variance <- function(mu, covariance, lambda = 3, long_only = TRUE) {
  validate_problem(mu, covariance, positive_definite = TRUE)
  stopifnot(length(lambda) == 1, is.finite(lambda), lambda > 0)
  if (long_only) return(portfolio_qp(2 * lambda * covariance, mu))
  # First-order conditions: 2λΣw = μ − η1; determine η from sum(w)=1.
  a <- solve(covariance, mu)
  b <- solve(covariance, rep(1, length(mu)))
  eta <- (sum(a) - 2 * lambda) / sum(b)
  w <- setNames((a - eta * b) / (2 * lambda), names(mu))
  check_weights(w, FALSE)
  w
}

efficient_frontier <- function(mu, covariance, long_only = TRUE, points = 40) {
  w_min <- minimum_variance(covariance, long_only)
  lower <- sum(w_min * mu)
  targets <- seq(lower, max(mu), length.out = points)
  weights <- vapply(targets, function(target)
    portfolio_qp(2 * covariance, rep(0, length(mu)), long_only, target, mu),
    numeric(length(mu)))
  data.frame(return = targets, volatility = sqrt(colSums(weights * (covariance %*% weights))))
}
