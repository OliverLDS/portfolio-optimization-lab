# The closed-form problem can be written as a linear objective with cones:
# minimize −μ'w + δt + λs, ||Bw|| <= t, ||(2Rw, s−1)|| <= s+1
# where B'B = C and R'R = Σ. The second cone is equivalent to w'Σw <= s.
conic_residuals <- function(w, covariance, shape, t, s) {
  R <- chol(covariance)
  c(budget = abs(sum(w) - 1), long_only = max(0, -min(w)),
    uncertainty_cone = max(0, sqrt(max(0, sum(w * (shape %*% w)))) - t),
    variance_cone = max(0, sqrt(sum((2 * R %*% w)^2) + (s - 1)^2) - (s + 1)))
}

conic_comparison <- function(mu, covariance, shape, delta, lambda = 3) {
  fit <- ellipsoid_robust(mu, covariance, shape, delta, lambda)
  w <- fit$weights
  worst <- ellipsoid_worst(w, mu, shape, delta)
  t <- sqrt(max(0, sum(w * (shape %*% w))))
  s <- sum(w * (covariance %*% w))
  list(weights = w, objectives = c(worst_case = worst$return - lambda * s,
       counterpart = fit$objective, conic_epigraph = sum(mu * w) - delta * t - lambda * s),
       residuals = conic_residuals(w, covariance, shape, t, s),
       status = fit$status, iterations = fit$iterations, gap = fit$gap)
}

# Optional genuine SOCP using ECOS. ECOS expects h-Gx in the cone;
# x = (w, t, s). First N slacks are the nonnegative weights.
solve_socp <- function(mu, covariance, shape, delta, lambda = 3) {
  if (!requireNamespace("ECOSolveR", quietly = TRUE))
    stop("Install optional ECOSolveR to solve the conic formulation.")
  validate_problem(mu, covariance, positive_definite = TRUE)
  N <- length(mu)
  validate_covariance(shape, N)
  stopifnot(delta >= 0, lambda > 0)
  B <- uncertainty_factor(shape)
  R <- chol(covariance)
  G <- rbind(cbind(-diag(N), 0, 0),
             c(rep(0, N), -1, 0), cbind(-B, 0, 0),
             c(rep(0, N), 0, -1), cbind(-2 * R, 0, 0),
             c(rep(0, N), 0, -1))
  h <- c(rep(0, 2 * N + 1), 1, rep(0, N), -1)
  result <- ECOSolveR::ECOS_csolve(c = c(-mu, delta, lambda), G = G, h = h,
    dims = list(l = N, q = c(N + 1L, N + 2L), e = 0L),
    A = matrix(c(rep(1, N), 0, 0), 1), b = 1)
  if (result$retcodes[[1]] != 0) stop("ECOS failed to report optimal convergence.")
  w <- result$x[seq_len(N)]
  residuals <- conic_residuals(w, covariance, shape, result$x[N+1], result$x[N+2])
  if (max(residuals) > 1e-6) stop("ECOS cone or portfolio residual exceeds tolerance.")
  list(weights = w, objective = sum(mu*w) - delta*result$x[N+1] - lambda*result$x[N+2],
       residuals = residuals, status = result$retcodes, solver_summary = result$summary,
       info = result$infostring)
}
