compute <- function(p) {
  m <- modified_market(p$correlation)
  w <- maximum_sharpe(m$mu, m$covariance, p$rf/100)
  list(m = m, w = w, p = p, table = metrics_table(list(Tangency = w, MV = mean_variance(m$mu,m$covariance)), m, p$rf/100))
}
draw <- function(x) {
  par(mfrow = c(2, 2), mar = c(5, 4, 3, 1))
  frontier_plot(x$m, x$w, "Maximum Sharpe", rf = x$p$rf/100)
  allocation_plot(x$w, x$m$assets)
  rf <- seq(0,.12,length.out=41)
  alloc <- vapply(rf,function(r) maximum_sharpe(x$m$mu,x$m$covariance,r),numeric(5))
  matplot(100*rf,t(alloc),type="l",lty=1,col=lab_colors,xlab="Risk-free rate (%)",ylab="Weight",main="Allocation sensitivity")
  legend("topright", c("US", "Intl", "Emerging", "Treasury", "Corporate"), col=lab_colors, lty=1, cex=.65, bty="n")
  barplot(x$table[,"sharpe"],col=lab_colors[1:2],ylab="Sharpe ratio",main="Compare objectives")
}
interpret <- function(x) sprintf("At rf = %.2f%%, the maximum risky-only Sharpe is %.3f. %s", x$p$rf, x$table[1,"sharpe"], if (x$table[1,"sharpe"] <= 0) "No positive-excess risky portfolio exists." else "The capital allocation line has this slope.")
module_server <- function(id) experiment_server(id, controls, compute, draw, interpret)
