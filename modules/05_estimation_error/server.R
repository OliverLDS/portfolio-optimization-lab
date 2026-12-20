compute <- function(p) {
  m <- synthetic_market()
  fit <- estimation_experiment(p$T,p$repetitions,p$lambda,p$seed,m)
  list(fit=fit,m=m,table=t(rbind(Mean=colMeans(fit$performance),SD=apply(fit$performance,2,sd))))
}
draw <- function(x) {
  par(mfrow = c(2, 2), mar = c(5, 4, 3, 1))
  boxplot(x$fit$means, names=seq_len(5), col=lab_colors, ylab="Annual mean estimate",main="Sampling distribution")
  points(seq_len(5),x$m$mu,pch=19,col="black")
  boxplot(x$fit$weights,names=seq_len(5),col=lab_colors,ylab="Weight",main="Optimized weight instability")
  points(seq_len(5),x$fit$oracle,pch=19)
  boxplot(x$fit$performance[,1:3],col=lab_colors[1:3],ylab="Sharpe ratio",main="Estimated vs evaluated",las=2)
  boxplot(x$fit$sensitivity,col=lab_colors[1:3],ylab="L1 weight difference",main="Isolated estimation errors")
}
interpret <- function(x) sprintf("Mean in-sample Sharpe %.2f, population %.2f, realized out-of-sample %.2f. Change T and observe the mean, variance and correlation contributions to weight error.",x$table[1,"Mean"],x$table[2,"Mean"],x$table[3,"Mean"])
module_server <- function(id) experiment_server(id, controls, compute, draw, interpret)
