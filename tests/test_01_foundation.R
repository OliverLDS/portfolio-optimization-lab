market <- synthetic_market()
stopifnot(isSymmetric(market$covariance), all(eigen(market$covariance)$values > 0))
a <- simulate_returns(20, market$mu, market$covariance, seed = 42)
b <- simulate_returns(20, market$mu, market$covariance, seed = 42)
stopifnot(identical(a, b), nrow(a) == 20)
stopifnot(isSymmetric(estimate_moments(a)$covariance))
stopifnot(portfolio_metrics(rep(.2, 5), market$mu, market$covariance)["variance"] >= 0)
fails <- function(expr) inherits(try(force(expr), silent = TRUE), "try-error")
stopifnot(fails(validate_covariance(matrix(c(1, 2, 2, 1), 2))),
          fails(validate_covariance(matrix(1, 2, 2), positive_definite = TRUE)),
          fails(check_weights(c(-.1, 1.1))),
          fails(estimate_moments(a[1, , drop = FALSE])),
          fails(portfolio_qp(diag(2), c(0, 0), target = 2, mu = c(0, 1))))
stopifnot(is.na(portfolio_metrics(c(.5, .5), c(0, 0), matrix(0, 2, 2))["sharpe"]))
# Identical assets and zero-volatility population can be simulated, but QP
# requires explicit regularization for singular covariance.
identical_cov <- matrix(.01, 2, 2)
stopifnot(fails(portfolio_qp(identical_cov, c(0,0))),
          all(eigen(regularize_covariance(identical_cov, 1e-5))$values > 0))
identical_draws <- simulate_returns(20, c(.05,.05), identical_cov, seed=1)
stopifnot(max(abs(identical_draws[,1]-identical_draws[,2])) < 1e-12)
