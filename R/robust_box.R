box_worst_return <- function(w, mu, bounds) {
  stopifnot(length(w) == length(mu), length(bounds) == length(mu),
            all(is.finite(bounds)), all(bounds >= 0))
  sum(w * mu) - sum(abs(w) * bounds)
}

box_robust <- function(mu, covariance, bounds, lambda = 3) {
  stopifnot(length(bounds) == length(mu), all(is.finite(bounds)), all(bounds >= 0))
  # For w >= 0 we can absorb the absolute-value penalty into the mean.
  mean_variance(mu - bounds, covariance, lambda)
}
