mean_uncertainty_shape <- function(covariance, T, periods = 12) {
  validate_covariance(covariance)
  stopifnot(T > 0, periods > 0)
  periods * covariance / T
}

confidence_radius <- function(level, N, T = NULL) {
  stopifnot(level > 0, level < 1, N >= 1)
  if (is.null(T)) return(sqrt(qchisq(level, N)))
  # Gaussian observations with estimated covariance; T > N is necessary.
  stopifnot(T > N)
  sqrt(N * (T - 1) / (T - N) * qf(level, N, T - N))
}

# Numerical square root B with B'B = shape. Treat eigenvalues at
# roundoff scale as zero, including the analytically singular restriction.
uncertainty_factor <- function(shape) {
  validate_covariance(shape)
  decomposition <- eigen(shape, symmetric = TRUE)
  values <- decomposition$values
  values[abs(values) <= 10 * .Machine$double.eps * max(abs(values))] <- 0
  diag(sqrt(pmax(values, 0)), nrow(shape)) %*% t(decomposition$vectors)
}

ellipsoid_worst <- function(w, mu, shape, delta) {
  validate_problem(mu, shape)
  stopifnot(length(w) == length(mu), delta >= 0, is.finite(delta))
  B <- uncertainty_factor(shape)
  Bw <- drop(B %*% w)
  scale <- max(abs(Bw))
  norm_w <- if (scale > 0) scale * sqrt(sum((Bw / scale)^2)) else 0
  adjustment <- if (norm_w > 0) -delta * drop(crossprod(B, Bw / norm_w)) else rep(0, length(w))
  list(mu = mu + adjustment, return = sum(w * mu) - delta * norm_w,
       penalty = delta * norm_w)
}

# Minimize λw'Σw − μ'w + δ||Bw||, where B'B = shape.
# ||Bw|| = min_{t>0} (||Bw||²/t + t)/2; partial minimization
# over the simplex gives a convex scalar objective in t.
ellipsoid_robust <- function(mu, covariance, shape, delta, lambda = 3,
                             tolerance = 1e-8, max_iterations = 200) {
  validate_problem(mu, covariance, positive_definite = TRUE)
  validate_covariance(shape, length(mu))
  stopifnot(delta >= 0, is.finite(delta), lambda > 0, tolerance > 0,
            max_iterations >= 1)
  objective <- function(w) sum(w * mu) -
    lambda * sum(w * (covariance %*% w)) - delta * sqrt(max(0, sum(w * (shape %*% w))))
  if (delta == 0 || max(diag(shape)) == 0) {
    w <- mean_variance(mu, covariance, lambda)
    return(list(weights = w, objective = objective(w), gap = 0, iterations = 0,
                status = "nominal QP"))
  }
  # Use the same factorization as the worst-case calculation.
  B <- uncertainty_factor(shape)
  shape <- crossprod(B)
  upper <- max(sqrt(diag(shape)))
  lower <- upper * 1e-6
  solve_at <- function(t) {
    w <- portfolio_qp(2 * lambda * covariance + delta * shape / t, mu)
    list(weights = w, t = t, value = lambda * sum(w * (covariance %*% w)) - sum(mu * w) +
           delta * (sum((B %*% w)^2) / t + t) / 2)
  }
  # Golden-section search on the convex partially minimized objective.
  a <- lower
  b <- upper
  ratio <- (sqrt(5) - 1) / 2
  x <- b - ratio * (b - a)
  y <- a + ratio * (b - a)
  fx <- solve_at(x)
  fy <- solve_at(y)
  iterations <- 0L
  while (b - a > tolerance * upper && iterations < max_iterations) {
    if (fx$value < fy$value) {
      b <- y
      y <- x
      fy <- fx
      x <- b - ratio * (b - a)
      fx <- solve_at(x)
    } else {
      a <- x
      x <- y
      fx <- fy
      y <- a + ratio * (b - a)
      fy <- solve_at(y)
    }
    iterations <- iterations + 1L
  }
  if (b - a > tolerance * upper) stop("Robust scalar search did not converge.")
  candidates <- list(fx, fy, solve_at(lower), solve_at(upper))
  best <- candidates[[which.min(vapply(candidates, function(z) z$value, numeric(1)))]]
  w <- best$weights
  # A feasible norm dual vector gives a lower bound via a second QP.
  dual_bound <- function(candidate) {
    Bw <- drop(B %*% candidate$weights)
    u <- Bw / max(sqrt(sum(Bw^2)), candidate$t)
    adjusted <- mu - delta * drop(crossprod(B, u))
    dual_w <- mean_variance(adjusted, covariance, lambda)
    lambda * sum(dual_w * (covariance %*% dual_w)) - sum(adjusted * dual_w)
  }
  lower_bound <- max(vapply(candidates, dual_bound, numeric(1)))
  gap <- max(0, -objective(w) - lower_bound)
  if (gap > 1e-5) stop(sprintf("Robust optimality gap %.3g exceeds tolerance.", gap))
  check_weights(w)
  list(weights = w, objective = objective(w), gap = gap, iterations = iterations,
       status = "converged scalar search and QP; dual bound checked")
}

# Faster solver for C = (periods/T)Σ, the iid mean-estimation shape.
# The robust objective is μ'w - λσ² - kσ, k = δ sqrt(periods/T).
# For fixed t > 0, minimize λσ² - μ'w + k(σ²/t + t)/2.
# The partial minimum is convex in t; its derivative has the sign of
# t - σ(w(t)). At its root the quadratic subproblem gives the robust optimum.
iid_ellipsoid_robust <- function(mu, covariance, T, delta, lambda = 3, periods = 12) {
  validate_problem(mu, covariance, positive_definite = TRUE)
  stopifnot(length(T) == 1, T > 0, length(delta) == 1, is.finite(delta),
            delta >= 0, lambda > 0, periods > 0)
  if (delta == 0) {
    w <- mean_variance(mu, covariance, lambda)
    return(list(weights = w, objective = sum(w * mu) - lambda * sum(w * (covariance %*% w)),
                gap = 0, iterations = 0L, status = "nominal QP"))
  }
  k <- delta * sqrt(periods / T)
  N <- length(mu)
  # The bounds follow from ||w||² >= 1/N and the triangle inequality.
  lower <- sqrt(min(eigen(covariance, symmetric = TRUE, only.values = TRUE)$values) / N)
  upper <- max(sqrt(diag(covariance)))
  # Reuse the Cholesky factor for each QP: quadprog expects R^-1 when
  # factorized=TRUE and the quadratic matrix is R'R = Σ.
  inverse_R <- backsolve(chol(covariance), diag(N))
  A <- cbind(rep(1, N), diag(N))
  b <- c(1, rep(0, N))
  solve_at <- function(t) {
    score <- mu / (2 * lambda + k / t)
    w <- quadprog::solve.QP(inverse_R, score, A, b, meq = 1, factorized = TRUE)$solution
    check_weights(w)
    w
  }
  residual <- function(t) {
    w <- solve_at(t)
    t - sqrt(sum(w * (covariance %*% w)))
  }
  left <- residual(lower)
  right <- residual(upper)
  if (abs(left) < 1e-12) {
    root <- lower
    iterations <- 0L
  } else if (abs(right) < 1e-12) {
    root <- upper
    iterations <- 0L
  } else {
    fit <- uniroot(residual, c(lower, upper), f.lower = left, f.upper = right,
                   tol = 1e-11, check.conv = TRUE)
    root <- fit$root
    iterations <- fit$iter
  }
  w <- setNames(solve_at(root), names(mu))
  Sw <- drop(covariance %*% w)
  sigma <- sqrt(sum(w * Sw))
  # Concavity gives an independent global certificate on the simplex:
  # f(v)-f(w) <= grad'(v-w) <= max(grad)-grad'w.
  gradient <- mu - (2 * lambda + k / sigma) * Sw
  gap <- max(0, max(gradient) - sum(gradient * w))
  if (gap > 1e-7) stop(sprintf("IID robust optimality gap %.3g exceeds tolerance.", gap))
  list(weights = w, objective = sum(w * mu) - lambda * sigma^2 - k * sigma,
       gap = gap, iterations = iterations, status = "converged root and QP; gradient bound checked")
}
