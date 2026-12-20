compute <- function(p) {
  m <- synthetic_market(); C <- mean_uncertainty_shape(m$covariance,p$T)
  D <- if(p$restriction=="Identity") diag(5) else solve(C)
  C0 <- zero_net_shape(C,D)
  w <- cbind(Unrestricted=ellipsoid_robust(m$mu,m$covariance,C,p$delta)$weights,
             Restricted=zero_net_robust(m$mu,m$covariance,C,p$delta,D=D)$weights)
  fixed <- w[,2]
  un <- ellipsoid_worst(fixed,m$mu,C,p$delta)
  re <- ellipsoid_worst(fixed,m$mu,C0,p$delta)
  list(m=m,C=C,C0=C0,w=w,un=un,re=re,D=D,p=p,table=data.frame(Worst=c(un$return,re$return),Penalty=c(un$penalty,re$penalty),row.names=c("Unrestricted","Restricted")))
}
draw <- function(x) {
  par(mfrow = c(2, 2), mar = c(5, 4, 3, 1))
  a <- ellipse_points(c(0,0),x$C[1:2,1:2],x$p$delta)
  b <- ellipse_points(c(0,0),x$C0[1:2,1:2],x$p$delta)
  plot(a,type="l",lwd=2,xlab="US return error",ylab="International return error",main="Projected uncertainty sets")
  lines(b,col=lab_colors[2],lwd=2); legend("topright",c("Unrestricted","Restricted"),col=c("black",lab_colors[2]),lty=1,bty="n")
  allocation_plot(x$w,x$m$assets)
  barplot(t(cbind(x$un$mu-x$m$mu,x$re$mu-x$m$mu)),beside=TRUE,col=lab_colors[1:2],names.arg=seq_len(5),ylab="Return error",main="Worst adjustments at fixed weights")
  barplot(x$table$Penalty,names.arg=rownames(x$table),col=lab_colors[1:2],ylab="Penalty",main="Conservatism")
}
interpret <- function(x) sprintf("At the restricted allocation, the penalty falls from %.3f to %.3f. The restriction residual is %.2g. A smaller uncertainty set weakly improves its fixed-weight worst-case return.",x$un$penalty,x$re$penalty,sum(colSums(x$D)*(x$re$mu-x$m$mu)))
module_server <- function(id) experiment_server(id, controls, compute, draw, interpret)
