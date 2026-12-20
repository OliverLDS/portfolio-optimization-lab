validate_covariance <- function(covariance, N = nrow(covariance),
                                positive_definite = FALSE, tolerance = 1e-10) {
  if (!is.matrix(covariance) || !is.numeric(covariance) ||
      !identical(dim(covariance), c(as.integer(N), as.integer(N))) ||
      any(!is.finite(covariance)) || !isSymmetric(unname(covariance), tol = tolerance))
    stop("Covariance must be a finite symmetric N by N matrix.")
  values <- eigen(covariance, symmetric = TRUE, only.values = TRUE)$values
  scale <- max(abs(values), .Machine$double.eps)
  if (min(values) < -tolerance * scale ||
      (positive_definite && min(values) <= tolerance * scale))
    stop(if (positive_definite) "Covariance must be positive definite." else
      "Covariance must be positive semidefinite.")
  invisible(values)
}

regularize_covariance <- function(covariance, ridge) {
  validate_covariance(covariance)
  stopifnot(length(ridge) == 1, is.finite(ridge), ridge > 0)
  covariance + diag(ridge, nrow(covariance))
}

check_weights <- function(w, long_only = TRUE, tolerance = 1e-7) {
  if (!is.numeric(w) || !length(w) || any(!is.finite(w)) ||
      abs(sum(w) - 1) > tolerance || (long_only && min(w) < -tolerance))
    stop("Portfolio weights violate constraints.")
  invisible(w)
}

validate_problem <- function(mu, covariance, positive_definite = FALSE) {
  stopifnot(is.numeric(mu), length(mu) > 0, all(is.finite(mu)))
  validate_covariance(covariance, length(mu), positive_definite)
}

# quadprog minimizes (1/2) w'Dw - d'w, subject to A'w >= b.
portfolio_qp <- function(D, d, long_only = TRUE, target = NULL, mu = NULL) {
  N <- length(d)
  validate_covariance(D, N, positive_definite = TRUE)
  A <- matrix(1, N, 1)
  b <- 1
  equalities <- 1
  if (!is.null(target)) {
    stopifnot(length(mu) == N, is.finite(target))
    if (long_only && (target < min(mu) - 1e-9 || target > max(mu) + 1e-9))
      stop("Target return is infeasible.")
    if (diff(range(mu)) < 1e-12) {
      if (abs(target - mu[1]) > 1e-9) stop("Target return is infeasible.")
    } else {
      A <- cbind(A, mu)
      b <- c(b, target)
      equalities <- 2
    }
  }
  if (long_only) {
    A <- cbind(A, diag(N))
    b <- c(b, rep(0, N))
  }
  result <- quadprog::solve.QP(D, d, A, b, meq = equalities)
  w <- setNames(result$solution, names(d))
  check_weights(w, long_only)
  if (!is.null(target) && abs(sum(w * mu) - target) > 1e-7)
    stop("Target return residual exceeds tolerance.")
  w
}
