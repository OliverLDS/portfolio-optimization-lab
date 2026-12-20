m <- synthetic_market()
w <- equal_weight(5)
stopifnot(sum(w) == 1)
for (f in list(function() mean_variance(m$mu, m$covariance),
               function() minimum_variance(m$covariance),
               function() maximum_sharpe(m$mu, m$covariance))) check_weights(f())
mu <- c(.05, .06)
S <- diag(c(.04, .04))
stopifnot(isTRUE(all.equal(mean_variance(mu, S, 3), mean_variance(mu, S, 3, FALSE))),
          isTRUE(all.equal(minimum_variance(S), minimum_variance(S, FALSE))),
          isTRUE(all.equal(maximum_sharpe(mu, S), maximum_sharpe(mu, S, long_only = FALSE))))
stopifnot(all(maximum_sharpe(c(.01, .02), S, .03) == c(0, 1)))
stopifnot(nrow(efficient_frontier(m$mu, m$covariance)) == 40)
stopifnot(identical(estimation_experiment(24, 3), estimation_experiment(24, 3)))
