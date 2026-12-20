shrinkage_target <- function(covariance, target = c("diagonal", "constant_correlation")) {
  validate_covariance(covariance)
  target <- match.arg(target)
  N <- nrow(covariance)
  if (target == "diagonal" || N == 1) {
    F <- diag(diag(covariance), N)
  } else {
    if (any(diag(covariance) <= 0)) stop("Constant-correlation target requires positive variances.")
    correlation <- cov2cor(covariance)
    average <- mean(correlation[upper.tri(correlation)])
    F <- outer(sqrt(diag(covariance)), sqrt(diag(covariance))) * average
    diag(F) <- diag(covariance)
  }
  dimnames(F) <- dimnames(covariance)
  validate_covariance(F)
  F
}

shrink_covariance <- function(covariance, alpha, target = "diagonal") {
  stopifnot(length(alpha) == 1, is.finite(alpha), alpha >= 0, alpha <= 1)
  F <- shrinkage_target(covariance, target)
  (1 - alpha) * covariance + alpha * F
}

covariance_condition <- function(covariance) {
  values <- validate_covariance(covariance)
  if (min(values) <= 0) Inf else max(values) / min(values)
}
