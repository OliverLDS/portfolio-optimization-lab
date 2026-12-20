compute <- function(p) {
  m <- synthetic_market()
  k <- seq_len(p$N)
  m$mu <- m$mu[k]; m$covariance <- m$covariance[k,k]; m$assets <- m$assets[k]
  est <- estimate_moments(simulate_returns(p$T, m$mu, m$covariance, seed = p$seed))
  weights <- list(Equal = equal_weight(p$N), Estimated = mean_variance(est$mu, est$covariance))
  list(m = m, weights = weights, table = metrics_table(weights, m))
}
draw <- function(x) {
  par(mfrow = c(2, 2), mar = c(5, 4, 3, 1))
  allocation_plot(do.call(cbind, x$weights), x$m$assets)
  plot(x$table[,"volatility"], x$table[,"return"], pch = 19, col = lab_colors[1:2],
       xlab = "Annual volatility", ylab = "Annual expected return", main = "Population risk and return")
  text(x$table[,"volatility"], x$table[,"return"], rownames(x$table), pos = 3, cex = .8)
  barplot(x$table[,"sharpe"], col = lab_colors[1:2], ylab = "Population Sharpe")
  barplot(x$table[,"effective_assets"], col = lab_colors[1:2], ylab = "Effective assets")
}
interpret <- function(x) sprintf("With %d assets, equal weights yield population Sharpe %.2f versus %.2f for the estimated optimizer. Try changing training size or seed.", length(x$m$mu), x$table[1,"sharpe"], x$table[2,"sharpe"])
module_server <- function(id) experiment_server(id, controls, compute, draw, interpret)
