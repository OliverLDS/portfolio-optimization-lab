# The experiment engine calls the educational core methods. The matrix
# evaluator below is vectorized across portfolios, with the same definitions
# as portfolio_metrics(). It avoids validating the same moments repeatedly.
research_methods <- c("1/N", "Markowitz", "GMV", "Maximum Sharpe", "Shrinkage",
                      "Black-Litterman", "Box robust", "Ellipsoid robust", "Oracle MV")

parameter_name <- function(lambda, delta) sprintf("lambda=%g,delta=%g", lambda, delta)

research_metric_names <- c("in_sample_return", "in_sample_volatility", "in_sample_sharpe",
  "population_return", "population_volatility", "population_sharpe",
  "realized_return", "realized_volatility", "realized_sharpe",
  "concentration", "max_weight", "effective_assets", "sharpe_optimism",
  "evaluation_utility_regret", "training_oracle_L1", "mean_error",
  "covariance_error", "mean_only_L1", "covariance_only_L1", "robust_gap")

research_metrics <- function(W, moments, rf) {
  expected <- drop(crossprod(moments$mu, W))
  volatility <- sqrt(pmax(0, colSums(W * (moments$covariance %*% W))))
  sharpe <- rep(NA_real_, ncol(W))
  valid <- which(is.finite(volatility) & volatility > 0)
  sharpe[valid] <- (expected[valid] - rf) / volatility[valid]
  cbind(return = expected, volatility = volatility, sharpe = sharpe)
}

# Capture failures per method with their exact messages; never substitute
# another portfolio or silently discard a failed repetition.
research_allocations <- function(train, T, config, grid, evaluation_oracles, training_oracles,
                                 training_market) {
  mu <- train$mu
  S <- train$covariance
  N <- length(mu)
  lambda <- config$lambda
  delta <- config$delta
  grid_names <- parameter_name(grid$lambda, grid$delta)
  methods <- c(research_methods, grid_names)
  W <- matrix(NA_real_, N, length(methods), dimnames = list(names(mu), methods))
  errors <- setNames(rep("", length(methods)), methods)
  gap <- setNames(rep(NA_real_, length(methods)), methods)
  fit <- function(name, expression) {
    result <- tryCatch({
      value <- force(expression)
      w <- if (is.list(value)) value$weights else value
      check_weights(w)
      if (length(w) != N) stop("Wrong allocation dimension.")
      W[, name] <<- w
      if (is.list(value)) gap[name] <<- value$gap
      TRUE
    }, error = function(e) {
      errors[name] <<- conditionMessage(e)
      FALSE
    })
    invisible(result)
  }
  copy_fit <- function(from, to) {
    W[, to] <<- W[, from]
    errors[to] <<- errors[from]
    gap[to] <<- gap[from]
  }
  fit("1/N", equal_weight(N))
  fit("Markowitz", mean_variance(mu, S, lambda))
  fit("GMV", minimum_variance(S))
  fit("Maximum Sharpe", maximum_sharpe(mu, S, config$rf))
  fit("Shrinkage", mean_variance(mu, shrink_covariance(S, config$alpha), lambda))
  fit("Black-Litterman", {
    prior <- equilibrium_returns(S, equal_weight(N), 2 * lambda, config$rf)
    P <- matrix(c(1, -1, rep(0, N - 2)), 1)
    posterior <- black_litterman(prior, S, P, .02, matrix(.0004, 1))$mu
    mean_variance(posterior, S, lambda)
  })
  fit("Box robust", box_robust(mu, S, delta * sqrt(diag(mean_uncertainty_shape(S, T))), lambda))
  fit("Ellipsoid robust", iid_ellipsoid_robust(mu, S, T, delta, lambda))
  fit("Oracle MV", evaluation_oracles[, as.character(lambda)])
  for (j in seq_len(nrow(grid))) {
    l <- grid$lambda[j]
    d <- grid$delta[j]
    name <- grid_names[j]
    if (l == lambda && d == 0) {
      copy_fit("Markowitz", name)
    } else if (l == lambda && d == delta) {
      copy_fit("Ellipsoid robust", name)
    } else if (d == 0) {
      fit(name, mean_variance(mu, S, l))
    } else {
      fit(name, iid_ellipsoid_robust(mu, S, T, d, l))
    }
  }
  # Isolate the effect of errors in the mean and covariance for Markowitz.
  oracle <- training_oracles[, as.character(lambda)]
  isolation_errors <- c(mean_only_L1 = "", covariance_only_L1 = "")
  isolated <- function(name, expression) {
    tryCatch(sum(abs(force(expression) - oracle)), error = function(e) {
      isolation_errors[name] <<- conditionMessage(e)
      NA_real_
    })
  }
  mean_only <- isolated("mean_only_L1", mean_variance(mu, training_market$covariance, lambda))
  covariance_only <- isolated("covariance_only_L1", mean_variance(training_market$mu, S, lambda))
  list(weights = W, errors = errors, gaps = gap, isolation_errors = isolation_errors,
       mean_only_L1 = mean_only, covariance_only_L1 = covariance_only)
}

evaluate_research_allocations <- function(fit, train, test, scenario, config, grid, oracles) {
  W <- fit$weights
  ins <- research_metrics(W, train, config$rf)
  pop <- research_metrics(W, scenario$evaluation, config$rf)
  realized <- research_metrics(W, test, config$rf)
  lambdas <- c(rep(config$lambda, length(research_methods)), grid$lambda)
  evaluation_oracle <- oracles$evaluation[, as.character(lambdas), drop = FALSE]
  train_oracle <- oracles$training[, as.character(lambdas), drop = FALSE]
  oracle_metrics <- research_metrics(evaluation_oracle, scenario$evaluation, config$rf)
  regret <- oracle_metrics[, "return"] - lambdas * oracle_metrics[, "volatility"]^2 -
    (pop[, "return"] - lambdas * pop[, "volatility"]^2)
  concentration <- colSums(W^2)
  values <- cbind(ins, pop, realized, concentration, apply(W, 2, max),
                  1 / concentration, ins[, "sharpe"] - pop[, "sharpe"], regret,
                  colSums(abs(W - train_oracle)),
                  sqrt(sum((train$mu - scenario$train$mu)^2)),
                  norm(train$covariance - scenario$train$covariance, "F"),
                  NA_real_, NA_real_, fit$gaps)
  colnames(values) <- research_metric_names
  rownames(values) <- colnames(W)
  values["Markowitz", "mean_only_L1"] <- fit$mean_only_L1
  values["Markowitz", "covariance_only_L1"] <- fit$covariance_only_L1
  values
}

run_scenario <- function(name, scenario, config, progress = TRUE) {
  # Same independent training/evaluation draw per repetition; T uses a prefix
  # of the same 240-month training draw. Separate L'Ecuyer streams by repetition.
  RNGkind("L'Ecuyer-CMRG", normal.kind = "Inversion", sample.kind = "Rejection")
  set.seed(config$seeds[[name]])
  stream <- .Random.seed
  R <- config$repetitions
  N <- length(scenario$train$mu)
  grid <- if (name == "gaussian") config$parameter_grid else config$parameter_grid[FALSE, ]
  methods <- c(research_methods, parameter_name(grid$lambda, grid$delta))
  lambdas <- sort(unique(c(config$lambda, grid$lambda)))
  make_oracles <- function(market) {
    W <- vapply(lambdas, function(lambda) mean_variance(market$mu, market$covariance, lambda),
                numeric(N))
    colnames(W) <- as.character(lambdas)
    W
  }
  oracles <- list(training = make_oracles(scenario$train), evaluation = make_oracles(scenario$evaluation))
  windows <- config$training_sizes
  records <- setNames(lapply(windows, function(T) list(
    values = array(NA_real_, c(R, length(methods), length(research_metric_names)),
                   dimnames = list(NULL, methods, research_metric_names)),
    weights = array(NA_real_, c(N, length(methods), R),
                    dimnames = list(scenario$train$assets, methods, NULL)),
    training_eigenvalues = matrix(NA_real_, R, N),
    errors = matrix("", R, length(methods), dimnames = list(NULL, methods)),
    isolation_errors = matrix("", R, 2, dimnames = list(NULL, c("mean_only_L1", "covariance_only_L1"))))),
    as.character(windows))
  draw <- function(T, market) simulate_returns(T, market$mu, market$covariance,
    periods = config$periods, distribution = scenario$distribution,
    df = if (is.null(scenario$df)) 5 else scenario$df)
  for (i in seq_len(R)) {
    assign(".Random.seed", stream, envir = .GlobalEnv)
    stream <- parallel::nextRNGStream(stream)
    training <- draw(max(windows), scenario$train)
    test <- estimate_moments(draw(config$evaluation_T, scenario$evaluation), config$periods)
    for (index in seq_along(windows)) {
      T <- windows[index]
      train <- estimate_moments(training[seq_len(T), , drop = FALSE], config$periods)
      records[[index]]$training_eigenvalues[i, ] <- eigen(train$covariance, symmetric = TRUE, only.values = TRUE)$values
      fit <- research_allocations(train, T, config, grid, oracles$evaluation,
                                  oracles$training, scenario$train)
      records[[index]]$values[i, , ] <- evaluate_research_allocations(
        fit, train, test, scenario, config, grid, oracles)
      records[[index]]$weights[, , i] <- fit$weights
      records[[index]]$errors[i, ] <- fit$errors
      records[[index]]$isolation_errors[i, ] <- fit$isolation_errors
    }
    if (progress && (i %% 100L == 0 || i == R))
      cat(sprintf("%s: %d/%d repetitions completed\n", name, i, R))
  }
  records
}
