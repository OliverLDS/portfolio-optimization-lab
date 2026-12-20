maximum_sharpe <- function(mu, covariance, rf = .02, long_only = TRUE) {
  validate_problem(mu, covariance, positive_definite = TRUE)
  stopifnot(length(rf) == 1, is.finite(rf))
  excess <- mu - rf
  N <- length(mu)
  if (!long_only) {
    direction <- solve(covariance, excess)
    if (sum(direction) <= 0) stop("No finite positive-direction fully invested tangency portfolio.")
    w <- direction / sum(direction)
  } else if (max(excess) <= 0) {
    # With nonpositive excess returns, a single asset attains the maximum
    # because portfolio volatility <= weighted sum of individual volatilities.
    w <- rep(0, N)
    w[which.max(excess / sqrt(diag(covariance)))] <- 1
  } else {
    # Homogeneous transformation: minimize x'Σx with excess'x=1, x>=0.
    x <- quadprog::solve.QP(2 * covariance, rep(0, N),
                            cbind(excess, diag(N)), c(1, rep(0, N)), meq = 1)$solution
    if (abs(sum(x * excess) - 1) > 1e-7) stop("Tangency constraint residual.")
    w <- x / sum(x)
  }
  check_weights(w, long_only)
  setNames(w, names(mu))
}
