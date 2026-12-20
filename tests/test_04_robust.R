m <- synthetic_market()
C <- mean_uncertainty_shape(m$covariance, 60)
w <- equal_weight(5)
nominal <- mean_variance(m$mu, m$covariance)
stopifnot(isTRUE(all.equal(box_robust(m$mu, m$covariance, rep(0, 5)), nominal)),
          isTRUE(all.equal(ellipsoid_robust(m$mu, m$covariance, C, 0)$weights, nominal)))
corners <- as.matrix(expand.grid(rep(list(c(-1, 1)), 5)))
bounds <- rep(.02, 5)
stopifnot(abs(min(drop(sweep(sweep(corners, 2, bounds, "*"), 2, m$mu, "+") %*% w)) -
            box_worst_return(w, m$mu, bounds)) < 1e-12)
worst <- ellipsoid_worst(w, m$mu, C, 2)
error <- worst$mu - m$mu
stopifnot(abs(sum(error * solve(C, error)) - 4) < 1e-9,
          worst$return <= sum(w * m$mu),
          ellipsoid_worst(w, m$mu, C, 3)$return <= worst$return)
# Independent angles on a 2-D ellipse, dense grid.
angle <- seq(0, 2*pi, length.out = 20001)
circle <- rbind(cos(angle), sin(angle))
points <- m$mu[1:2] + 2 * t(chol(C[1:2, 1:2])) %*% circle
stopifnot(abs(min(drop(c(.4, .6) %*% points)) -
            ellipsoid_worst(c(.4,.6), m$mu[1:2], C[1:2,1:2], 2)$return) < 1e-7)
fit <- ellipsoid_robust(m$mu, m$covariance, C, 2)
check_weights(fit$weights)
stopifnot(fit$gap < 1e-5)
restricted <- zero_net_shape(C)
z <- ellipsoid_worst(nominal, m$mu, restricted, 2)
stopifnot(abs(sum(z$mu - m$mu)) < 1e-9,
          z$return >= ellipsoid_worst(nominal, m$mu, C, 2)$return - 1e-10)
check_weights(zero_net_robust(m$mu, m$covariance, C, 2)$weights)
compare <- conic_comparison(m$mu, m$covariance, C, 2)
stopifnot(diff(range(compare$objectives)) < 1e-10, max(compare$residuals) < 1e-9)
stopifnot(inherits(try(ellipsoid_robust(m$mu, m$covariance, C, 2, max_iterations = 1),
                       silent = TRUE), "try-error"))
if (requireNamespace("ECOSolveR", quietly = TRUE)) {
  conic <- solve_socp(m$mu, m$covariance, C, 2)
  stopifnot(abs(conic$objective - fit$objective) < 1e-6, max(conic$residuals) < 1e-6)
}
# Both boundary restrictions must remain numerically stable even at high radius.
for (T in c(12, 240)) {
  C <- mean_uncertainty_shape(m$covariance, T)
  for (D in list(diag(5), solve(C))) {
    result <- zero_net_robust(m$mu, m$covariance, C, 4, D = D)
    stopifnot(result$gap < 1e-5)
    check_weights(result$weights)
  }
}
C <- mean_uncertainty_shape(m$covariance, 60)
stopifnot(ellipsoid_worst(equal_weight(5), m$mu, zero_net_shape(C), 4)$penalty < 1e-12)
short_weights <- c(-.2, .3, .4, .3, .2)
stopifnot(abs(min(drop(sweep(sweep(corners, 2, bounds, "*"), 2, m$mu, "+") %*% short_weights)) -
            box_worst_return(short_weights, m$mu, bounds)) < 1e-12)

# Equivalent ellipsoids under reciprocal scaling of shape and radius.
tiny_shape <- diag(c(1e-28, 4e-28))
tiny_mu <- c(.1, .2)
tiny_worst <- ellipsoid_worst(c(.5, .5), tiny_mu, tiny_shape, 1e12)
stopifnot(abs(sum(.5 * tiny_worst$mu) - tiny_worst$return) < 1e-12,
          abs(tiny_worst$penalty - .01 * sqrt(1.25)) < 1e-12)
tiny_fit <- ellipsoid_robust(tiny_mu, diag(.03, 2), tiny_shape, 1e12)
rescaled_fit <- ellipsoid_robust(tiny_mu, diag(.03, 2), tiny_shape * 1e24, 1)
stopifnot(max(abs(tiny_fit$weights - rescaled_fit$weights)) < 1e-7,
          abs(tiny_fit$objective - rescaled_fit$objective) < 1e-10)
