minimum_variance <- function(covariance, long_only = TRUE) {
  validate_covariance(covariance, positive_definite = TRUE)
  N <- nrow(covariance)
  if (long_only) return(setNames(portfolio_qp(2 * covariance, rep(0, N)), colnames(covariance)))
  a <- solve(covariance, rep(1, N))
  w <- a / sum(a)
  check_weights(w, FALSE)
  setNames(w, colnames(covariance))
}
