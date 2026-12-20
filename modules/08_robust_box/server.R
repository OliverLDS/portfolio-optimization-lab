compute <- function(p) {
  m <- synthetic_market()
  b <- p$delta*sqrt(diag(mean_uncertainty_shape(m$covariance,p$T)))
  w <- cbind(Nominal=mean_variance(m$mu,m$covariance,p$lambda),Robust=box_robust(m$mu,m$covariance,b,p$lambda))
  worst <- apply(w,2,box_worst_return,mu=m$mu,bounds=b)
  list(m=m,b=b,w=w,p=p,table=data.frame(Nominal=drop(crossprod(w,m$mu)),Worst=worst))
}
draw <- function(x) {
  par(mfrow = c(2, 2), mar = c(5, 4, 3, 1))
  mu <- x$m$mu[1:2]; b <- x$b[1:2]
  plot(mu[1],mu[2],xlim=mu[1]+c(-1,1)*max(b[1],.005)*1.2,ylim=mu[2]+c(-1,1)*max(b[2],.005)*1.2,
       xlab="US equity mean",ylab="International equity mean",main="Two-dimensional box",pch=19)
  rect(mu[1]-b[1],mu[2]-b[2],mu[1]+b[1],mu[2]+b[2],border=lab_colors[1],lwd=2)
  points(mu[1]-b[1],mu[2]-b[2],pch=19,col=lab_colors[4])
  allocation_plot(x$w,x$m$assets)
  barplot(t(as.matrix(x$table)),beside=TRUE,col=lab_colors[1:2],ylab="Annual return",main="Nominal and worst-case")
  legend("topright",colnames(x$table),fill=lab_colors[1:2],bty="n")
  barplot(x$b,names.arg=seq_len(5),col=lab_colors,ylab="Annual bound",main="Asset uncertainty")
}
interpret <- function(x) sprintf("For the robust portfolio, the nominal annual return %.2f%% falls to %.2f%% under the joint worst case. Increase bounds to explore conservatism.",100*x$table[2,1],100*x$table[2,2])
module_server <- function(id) experiment_server(id, controls, compute, draw, interpret)
