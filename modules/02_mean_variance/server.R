compute <- function(p) {
  m <- modified_market(p$correlation)
  w <- mean_variance(m$mu, m$covariance, p$lambda, p$long_only)
  list(m = m, w = w, p = p, table = metrics_table(list(Optimal = w), m))
}
draw <- function(x) {
  par(mfrow = c(2, 2), mar = c(5, 4, 3, 1))
  frontier_plot(x$m, x$w, "Mean–variance", x$p$lambda, long_only = x$p$long_only)
  allocation_plot(x$w, x$m$assets)
  matrix_plot(x$m$correlation, "Correlation")
  risk_aversion <- seq(.2, 15, length.out = 35)
  allocations <- sapply(risk_aversion, function(l) mean_variance(x$m$mu, x$m$covariance, l, x$p$long_only))
  matplot(risk_aversion, t(allocations), type = "l", lty = 1, col = lab_colors,
          xlab = "Risk aversion", ylab = "Weight", main = "Allocation sensitivity")
  legend("topright", c("US", "Intl", "Emerging", "Treasury", "Corporate"), col=lab_colors, lty=1, cex=.65, bty="n")
}
interpret <- function(x) sprintf("At λ = %.1f, optimal expected return is %.2f%% and volatility %.2f%%. Increase λ or vary correlations to change the risk–return trade-off.", x$p$lambda, 100*x$table[1,"return"], 100*x$table[1,"volatility"])
module_server <- function(id) experiment_server(id, controls, compute, draw, interpret)
