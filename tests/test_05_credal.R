p <- c(.2, .5, .3)
stopifnot(all(rowSums(credal_vertices(p, .5)) == 1))
values <- c(-.1, .05, .2)
stopifnot(all(abs(lower_upper_expectation(values, credal_vertices(p, 0)) -
                  sum(p * values)) < 1e-12),
          isTRUE(all.equal(unname(lower_upper_expectation(values, credal_vertices(p, 1))),
                           range(values))))
a <- credal_portfolio(epsilon = 0)
b <- credal_portfolio(epsilon = .5)
check_weights(b$weights)
stopifnot(b$utility <= a$utility + 1e-12)
