compute <- function(p) {
  m <- modified_market(p$correlation, p$vol)
  w <- minimum_variance(m$covariance, p$long_only)
  list(m = m, w = w, p = p, table = metrics_table(list(GMV = w, Equal = equal_weight(5)), m))
}
draw <- function(x) {
  par(mfrow = c(2, 2), mar = c(5, 4, 3, 1))
  frontier_plot(x$m, x$w, "GMV", long_only = x$p$long_only)
  allocation_plot(x$w, x$m$assets)
  matrix_plot(x$m$covariance, "Annual covariance")
  barplot(sqrt(diag(x$m$covariance)), names.arg = seq_len(5), col = lab_colors,
          ylab = "Annual volatility", main = "Asset risk")
}
interpret <- function(x) sprintf("Minimum volatility is %.2f%% versus %.2f%% for equal weights. Alter Treasury volatility to see how risk alone changes the allocation.", 100*x$table[1,"volatility"], 100*x$table[2,"volatility"])
module_server <- function(id) experiment_server(id, controls, compute, draw, interpret)
