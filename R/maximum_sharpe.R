maximum_sharpe <- function(mu, covariance, rf = .02, long_only = TRUE) {
  validate_problem(mu, covariance, positive_definite = TRUE)
  stopifnot(length(rf) == 1, is.finite(rf))
  excess <- mu - rf
  N <- length(mu)
  if (N == 1 || all(excess == 0)) return(setNames(equal_weight(N), names(mu)))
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
    # Scaling the excess vector changes x's units but not the normalized w.
    # It prevents a tiny positive excess return from demanding huge x.
    scaled_excess <- excess / max(excess)
    if (any(!is.finite(scaled_excess))) stop("Tangency scaling overflow.")
    x <- quadprog::solve.QP(2 * covariance, rep(0, N),
                            cbind(scaled_excess, diag(N)), c(1, rep(0, N)), meq = 1)$solution
    if (any(!is.finite(x)) || abs(sum(x * scaled_excess) - 1) > 1e-7 ||
        min(x) < -1e-7 || sum(x) <= 0) stop("Tangency constraint residual.")
    w <- x / sum(x)
  }
  check_weights(w, long_only)
  setNames(w, names(mu))
}
