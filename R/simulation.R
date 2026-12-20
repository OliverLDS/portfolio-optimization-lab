allocation_methods <- function(mu, covariance, T, lambda, rf, delta, alpha) {
  N <- length(mu)
  prior <- equilibrium_returns(covariance, equal_weight(N), 2 * lambda, rf)
  # An illustrative fixed relative view, independent of evaluation data.
  P <- matrix(c(1, -1, rep(0, N - 2)), 1)
  posterior <- black_litterman(prior, covariance, P, .02, matrix(.0004, 1))$mu
  shape <- mean_uncertainty_shape(covariance, T)
  list("Equal weight" = equal_weight(N),
       "Mean variance" = mean_variance(mu, covariance, lambda),
       "Minimum variance" = minimum_variance(covariance),
       "Maximum Sharpe" = maximum_sharpe(mu, covariance, rf),
       "Shrinkage" = mean_variance(mu, shrink_covariance(covariance, alpha), lambda),
       "Black-Litterman" = mean_variance(posterior, covariance, lambda),
       "Box robust" = box_robust(mu, covariance, delta * sqrt(diag(shape)), lambda),
       "Ellipsoid robust" = ellipsoid_robust(mu, covariance, shape, delta, lambda)$weights)
}

comparative_simulation <- function(T = 60, repetitions = 40, evaluation_T = 120,
                                   seed = 42, lambda = 3, rf = .02, delta = 1,
                                   alpha = .5, market = synthetic_market()) {
  N <- length(market$mu)
  stopifnot(N >= 2, T > N, repetitions >= 2, evaluation_T >= 2)
  set.seed(seed)
  oracle <- list("Oracle MV" = mean_variance(market$mu, market$covariance, lambda),
                 "Oracle GMV" = minimum_variance(market$covariance),
                 "Oracle Sharpe" = maximum_sharpe(market$mu, market$covariance, rf))
  rows <- vector("list", repetitions)
  allocations <- vector("list", repetitions)
  previous <- NULL
  for (i in seq_len(repetitions)) {
    train <- estimate_moments(simulate_returns(T, market$mu, market$covariance))
    test <- estimate_moments(simulate_returns(evaluation_T, market$mu, market$covariance))
    methods <- c(allocation_methods(train$mu, train$covariance, T, lambda, rf, delta, alpha), oracle)
    allocations[[i]] <- do.call(rbind, methods)
    colnames(allocations[[i]]) <- names(market$mu)
    rows[[i]] <- do.call(rbind, lapply(names(methods), function(method) {
      w <- methods[[method]]
      ins <- portfolio_metrics(w, train$mu, train$covariance, rf)
      pop <- portfolio_metrics(w, market$mu, market$covariance, rf)
      out <- portfolio_metrics(w, test$mu, test$covariance, rf)
      data.frame(repetition = i, method = method, T = T,
                 in_sample_sharpe = unname(ins["sharpe"]),
                 population_return = unname(pop["return"]),
                 population_volatility = unname(pop["volatility"]),
                 population_sharpe = unname(pop["sharpe"]),
                 out_of_sample_return = unname(out["return"]),
                 out_of_sample_volatility = unname(out["volatility"]),
                 out_of_sample_sharpe = unname(out["sharpe"]),
                 concentration = unname(pop["concentration"]),
                 max_weight = unname(pop["max_weight"]),
                 effective_assets = unname(pop["effective_assets"]),
                 weight_instability = if (is.null(previous)) NA_real_ else sum(abs(w - previous[[method]])),
                 mean_error = sqrt(sum((train$mu - market$mu)^2)),
                 covariance_error = norm(train$covariance - market$covariance, "F"))
    }))
    previous <- methods
  }
  list(performance = do.call(rbind, rows),
       weights = simplify2array(allocations))
}
