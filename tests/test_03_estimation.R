m <- synthetic_market()
for (target in c("diagonal", "constant_correlation")) {
  stopifnot(isTRUE(all.equal(shrink_covariance(m$covariance, 0, target), m$covariance)),
            isTRUE(all.equal(shrink_covariance(m$covariance, 1, target),
                             shrinkage_target(m$covariance, target))))
}
prior <- equilibrium_returns(m$covariance, equal_weight(5))
P <- rbind(c(1, 0, 0, 0, 0), c(1, -1, 0, 0, 0))
Q <- drop(P %*% prior)
stopifnot(isTRUE(all.equal(black_litterman(prior, m$covariance, P, Q, diag(2))$mu, prior)))
posterior <- black_litterman(prior, m$covariance, P, Q + .03, diag(1e-10, 2))$mu
stopifnot(max(abs(drop(P %*% posterior) - Q - .03)) < 1e-6)
