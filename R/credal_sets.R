# A convex contamination class: p = (1-epsilon)p0 + epsilon*q,
# q is any probability vector. Its vertices correspond to q=e_i.
credal_vertices <- function(p0, epsilon) {
  stopifnot(length(p0) >= 2, all(is.finite(p0)), all(p0 >= 0),
            abs(sum(p0) - 1) < 1e-9, epsilon >= 0, epsilon <= 1)
  sweep(epsilon * diag(length(p0)), 2, (1 - epsilon) * p0, "+")
}

lower_upper_expectation <- function(values, vertices) {
  stopifnot(is.matrix(vertices), length(values) == ncol(vertices),
            all(vertices >= 0), all(abs(rowSums(vertices) - 1) < 1e-8))
  expectations <- drop(vertices %*% values)
  c(lower = min(expectations), upper = max(expectations))
}

finite_market <- function() {
  matrix(c(-.18, .025, .06, .035, .22, .045), 3, 2, byrow = TRUE,
         dimnames = list(c("Recession", "Normal", "Boom"), c("Equity", "Bond")))
}

credal_portfolio <- function(returns = finite_market(), p0 = c(.2, .5, .3),
                            epsilon = .2, risk_aversion = 4, grid_points = 1001) {
  stopifnot(ncol(returns) == 2, nrow(returns) == length(p0),
            grid_points >= 2, risk_aversion >= 0)
  vertices <- credal_vertices(p0, epsilon)
  equity <- seq(0, 1, length.out = grid_points)
  weights <- rbind(equity, 1 - equity)
  payoff <- returns %*% weights
  # Statewise quadratic utility of arithmetic single-period returns.
  utility <- payoff - risk_aversion * payoff^2
  worst <- apply(vertices %*% utility, 2, min)
  best <- which.max(worst)
  list(weights = setNames(weights[, best], colnames(returns)), equity = equity,
       worst_utility = worst, vertices = vertices, utility = worst[best],
       expectation = lower_upper_expectation(payoff[, best], vertices))
}
