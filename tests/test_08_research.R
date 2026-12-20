m <- synthetic_market()
# Near-zero excess returns must be scaled before homogeneous QP. For mixed
# or negative excess returns compare independently against a fine simplex grid.
S <- matrix(c(.04, .01, .01, .09), 2)
grid <- seq(0, 1, length.out = 20001)
W <- rbind(grid, 1 - grid)
for (mu in list(c(.07, .01), c(.01, .018), .02 + c(1e-12, 2e-12), c(.02, .02))) {
  w <- maximum_sharpe(mu, S, .02)
  grid_sharpe <- drop(crossprod(mu - .02, W)) / sqrt(colSums(W * (S %*% W)))
  stopifnot(portfolio_metrics(w, mu, S, .02)["sharpe"] >= max(grid_sharpe) - 1e-8)
  check_weights(w)
}
fails <- function(expr) inherits(try(force(expr), silent = TRUE), "try-error")
stopifnot(fails(maximum_sharpe(c(.04,.05), matrix(.01, 2, 2))),
          fails(maximum_sharpe(c(.04,.05), diag(c(1e-14,.04)))),
          fails(iid_ellipsoid_robust(c(.04,.05), matrix(.01, 2, 2), 24, 1)))
check_weights(maximum_sharpe(c(.04,.05), diag(c(1e-8,.04))))

# Compare the optimized proportional-shape solver with the general solver
# at fixed and estimated moments, including corner solutions.
for (seed in c(42, 123, 991)) {
  est <- estimate_moments(simulate_returns(24, m$mu, m$covariance, seed = seed))
  for (T in c(24, 240)) for (lambda in c(1, 3, 5)) for (delta in c(0, .5, 2, 4)) {
    general <- ellipsoid_robust(est$mu, est$covariance,
                                mean_uncertainty_shape(est$covariance,T), delta, lambda)
    fast <- iid_ellipsoid_robust(est$mu, est$covariance, T, delta, lambda)
    stopifnot(max(abs(general$weights - fast$weights)) < 2e-5,
              fast$gap < 1e-7)
    if (delta == 0) stopifnot(identical(fast$weights, mean_variance(est$mu, est$covariance, lambda)))
    if (delta > 0) stopifnot(abs(general$objective - fast$objective) < 1e-8)
  }
}
if (requireNamespace("ECOSolveR", quietly = TRUE)) {
  for (delta in c(.5, 2, 4)) {
    fast <- iid_ellipsoid_robust(est$mu, est$covariance, 24, delta)
    conic <- solve_socp(est$mu, est$covariance, mean_uncertainty_shape(est$covariance, 24), delta)
    stopifnot(abs(conic$objective - fast$objective) < 1e-6, max(conic$residuals) < 1e-6)
  }
}

# The Student-t generator preserves the supplied moments and reproducibility.
t_draws <- simulate_returns(200000, m$mu, m$covariance, seed = 53,
                            distribution = "student_t", df = 5)
t_est <- estimate_moments(t_draws)
stopifnot(max(abs(t_est$mu - m$mu)) < .01,
          norm(t_est$covariance - m$covariance, "F") / norm(m$covariance, "F") < .05,
          identical(t_draws[1:5, ], simulate_returns(200000, m$mu, m$covariance,
            seed = 53, distribution = "student_t", df = 5)[1:5, ]),
          fails(simulate_returns(10, m$mu, m$covariance, distribution = "student_t", df = 2)))

sys.source("experiments/configurations.R", envir = environment())
sys.source("experiments/experiment_engine.R", envir = environment())
sys.source("experiments/summarize_results.R", envir = environment())
config <- experiment_config(4L)
scenarios <- experiment_scenarios()
a <- run_scenario("gaussian", scenarios$gaussian, config, progress = FALSE)
b <- run_scenario("gaussian", scenarios$gaussian, config, progress = FALSE)
stopifnot(identical(a, b))
first <- a[["24"]]
stopifnot(identical(first$values[, "Markowitz", "population_sharpe"],
                    first$values[, parameter_name(3, 0), "population_sharpe"]))
# Recover the first shared training prefix and independent evaluation draw
# without using the experiment's metric/solver orchestration.
RNGkind("L'Ecuyer-CMRG", normal.kind = "Inversion", sample.kind = "Rejection")
set.seed(config$seeds[["gaussian"]])
training <- simulate_returns(240, m$mu, m$covariance)
test <- estimate_moments(simulate_returns(240, m$mu, m$covariance))
train <- estimate_moments(training[1:24, ])
w <- mean_variance(train$mu, train$covariance)
stopifnot(max(abs(first$weights[, match("Markowitz", dimnames(first$values)[[2]]), 1] - w)) < 1e-10)
for (method in research_methods) {
  j <- match(method, dimnames(first$values)[[2]])
  w <- first$weights[, j, 1]
  expected <- portfolio_metrics(w, m$mu, m$covariance, config$rf)
  realized <- portfolio_metrics(w, test$mu, test$covariance, config$rf)
  stopifnot(abs(first$values[1, method, "population_sharpe"] - expected["sharpe"]) < 1e-10,
            abs(first$values[1, method, "realized_sharpe"] - realized["sharpe"]) < 1e-10)
}
# The same out-of-sample path is used for 1/N across all T.
stopifnot(identical(first$values[, "1/N", "realized_sharpe"],
                    a[["240"]]$values[, "1/N", "realized_sharpe"]))
summary <- summarize_scenario("gaussian", a, config)
stopifnot(nrow(summary$parameters) == 90, all(summary$metadata$unique_allocations_failed == 0))
# The raw export must preserve even adjacent doubles for strict comparisons.
raw_path <- tempfile("raw-research-")
dir.create(raw_path)
a[["24"]]$values[1, "Markowitz", "population_sharpe"] <- 1
a[["24"]]$values[1, "Ellipsoid robust", "population_sharpe"] <- 1 + .Machine$double.eps
write_replicates(a, "gaussian", raw_path)
raw <- read.csv(gzfile(file.path(raw_path, "replicates_gaussian.csv.gz")))
nom <- raw$population_sharpe[raw$T == 24 & raw$method == "Markowitz"]
rob <- raw$population_sharpe[raw$T == 24 & raw$method == "Ellipsoid robust"]
stopifnot(identical(nom, a[["24"]]$values[, "Markowitz", "population_sharpe"]),
          identical(rob, a[["24"]]$values[, "Ellipsoid robust", "population_sharpe"]),
          rob[1] > nom[1])
unlink(raw_path, recursive = TRUE)
d <- c(1, 2, 3, NA)
s <- paired_summary(d, c(0, 0, 0, 0))
stopifnot(s["n"] == 3, s["mean"] == 2,
          abs(s["ci_low"] - (2 - qt(.975, 2) / sqrt(3))) < 1e-12)

# Inject a singular estimate. Failures must stay in the result alongside
# viable methods; the engine may not insert fallback allocations.
S_bad <- matrix(.01, 5, 5)
oracle <- matrix(mean_variance(m$mu, m$covariance), ncol = 1,
                 dimnames = list(NULL, "3"))
bad <- research_allocations(list(mu = m$mu, covariance = S_bad), 24, config,
                            config$parameter_grid[FALSE, ], oracle, oracle, m)
stopifnot(nzchar(bad$errors["Markowitz"]), nzchar(bad$errors["Maximum Sharpe"]),
          nzchar(bad$errors["Ellipsoid robust"]), all(is.na(bad$weights[, "Markowitz"])),
          !nzchar(bad$errors["1/N"]), !nzchar(bad$errors["Shrinkage"]))
