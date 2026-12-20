# A synthetic, fixed population; values are illustrative.
synthetic_market <- function() {
  assets <- c("US equities", "International equities", "Emerging-market equities",
              "US Treasuries", "Corporate bonds")
  mu <- setNames(c(.08, .075, .10, .035, .05), assets)
  volatility <- setNames(c(.16, .18, .24, .065, .09), assets)
  correlation <- matrix(c(
    1, .75, .65, -.15, .30,
    .75, 1, .70, -.10, .35,
    .65, .70, 1, -.05, .35,
    -.15, -.10, -.05, 1, .45,
    .30, .35, .35, .45, 1
  ), 5, 5, byrow = TRUE, dimnames = list(assets, assets))
  covariance <- outer(volatility, volatility) * correlation
  validate_covariance(covariance, positive_definite = TRUE)
  list(mu = mu, covariance = covariance, volatility = volatility,
       correlation = correlation, assets = assets)
}

simulate_returns <- function(T, mu, covariance, periods = 12, seed = NULL,
                             distribution = c("normal", "student_t"), df = 5) {
  distribution <- match.arg(distribution)
  if (distribution == "student_t") stopifnot(length(df) == 1, is.finite(df), df > 2)
  validate_covariance(covariance, length(mu))
  stopifnot(is.numeric(mu), all(is.finite(mu)), length(T) == 1,
            T >= 1, T == as.integer(T), periods > 0)
  if (!is.null(seed)) set.seed(seed)
  decomposition <- eigen(covariance / periods, symmetric = TRUE)
  # Roundoff-sized negative eigenvalues are permitted by covariance validation.
  root <- decomposition$vectors %*% diag(sqrt(pmax(decomposition$values, 0)),
                                           nrow = length(mu))
  draws <- matrix(rnorm(T * length(mu)), T, length(mu)) %*% t(root)
  # A common scale per observation gives a multivariate t with exactly
  # the supplied covariance when df > 2: E[(df-2)/chi_squared(df)] = 1.
  if (distribution == "student_t")
    draws <- draws * sqrt((df - 2) / rchisq(T, df))
  returns <- sweep(draws, 2, mu / periods, "+")
  colnames(returns) <- names(mu)
  returns
}

estimate_moments <- function(returns, periods = 12) {
  stopifnot(is.matrix(returns), nrow(returns) >= 2, all(is.finite(returns)), periods > 0)
  list(mu = colMeans(returns) * periods, covariance = cov(returns) * periods)
}
