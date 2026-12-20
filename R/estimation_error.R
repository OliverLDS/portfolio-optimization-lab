estimation_experiment <- function(T = 60, repetitions = 100, lambda = 3,
                                  seed = 1, market = synthetic_market()) {
  stopifnot(T > length(market$mu), repetitions >= 2)
  set.seed(seed)
  N <- length(market$mu)
  means <- weights <- matrix(NA_real_, repetitions, N, dimnames = list(NULL, market$assets))
  results <- matrix(NA_real_, repetitions, 5, dimnames = list(NULL,
    c("in_sample", "population", "out_of_sample", "mean_error", "covariance_error")))
  sensitivity <- matrix(NA_real_, repetitions, 3,
                        dimnames = list(NULL, c("Mean", "Variance", "Correlation")))
  oracle <- mean_variance(market$mu, market$covariance, lambda)
  for (i in seq_len(repetitions)) {
    est <- estimate_moments(simulate_returns(T, market$mu, market$covariance))
    evaluation <- estimate_moments(simulate_returns(T, market$mu, market$covariance))
    w <- mean_variance(est$mu, est$covariance, lambda)
    means[i, ] <- est$mu
    weights[i, ] <- w
    results[i, ] <- c(portfolio_metrics(w, est$mu, est$covariance, .02)["sharpe"],
                      portfolio_metrics(w, market$mu, market$covariance, .02)["sharpe"],
                      portfolio_metrics(w, evaluation$mu, evaluation$covariance, .02)["sharpe"],
                      sqrt(sum((est$mu - market$mu)^2)),
                      norm(est$covariance - market$covariance, "F"))
    sd_est <- sqrt(diag(est$covariance))
    sd_true <- sqrt(diag(market$covariance))
    isolated <- list(mean_variance(est$mu, market$covariance, lambda),
      mean_variance(market$mu, outer(sd_est, sd_est) * market$correlation, lambda),
      mean_variance(market$mu, outer(sd_true, sd_true) * cov2cor(est$covariance), lambda))
    sensitivity[i, ] <- vapply(isolated, function(x) sum(abs(x - oracle)), numeric(1))
  }
  list(means = means, weights = weights, performance = results,
       sensitivity = sensitivity, oracle = oracle)
}
