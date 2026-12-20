equilibrium_returns <- function(covariance, market_weights, risk_aversion = 3, rf = 0) {
  validate_covariance(covariance, length(market_weights))
  check_weights(market_weights)
  stopifnot(risk_aversion > 0, is.finite(rf))
  setNames(rf + risk_aversion * drop(covariance %*% market_weights), colnames(covariance))
}

black_litterman <- function(prior, covariance, P, Q, Omega, tau = .05) {
  validate_problem(prior, covariance, positive_definite = TRUE)
  stopifnot(is.matrix(P), ncol(P) == length(prior), nrow(P) == length(Q),
            length(Q) > 0, all(is.finite(P)), all(is.finite(Q)), tau > 0)
  validate_covariance(Omega, length(Q), positive_definite = TRUE)
  C <- tau * covariance
  # Conditional Gaussian mean and covariance of the latent expected return.
  gain <- C %*% t(P) %*% solve(P %*% C %*% t(P) + Omega)
  posterior <- prior + drop(gain %*% (Q - P %*% prior))
  uncertainty <- C - gain %*% P %*% C
  list(mu = setNames(posterior, names(prior)), mean_covariance = uncertainty)
}
