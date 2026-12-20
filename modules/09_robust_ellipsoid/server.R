compute <- function(p) {
  m <- synthetic_market(); C <- mean_uncertainty_shape(m$covariance,p$T)
  fit <- ellipsoid_robust(m$mu,m$covariance,C,p$delta,p$lambda)
  w <- cbind(Nominal=mean_variance(m$mu,m$covariance,p$lambda),Robust=fit$weights)
  worst <- ellipsoid_worst(fit$weights,m$mu,C,p$delta)
  list(m=m,C=C,fit=fit,w=w,p=p,worst=worst,table=data.frame(nominal=sum(m$mu*fit$weights),worst=worst$return,penalty=worst$penalty,gap=fit$gap,known_covariance_95_radius=confidence_radius(.95,5),estimated_covariance_95_radius=confidence_radius(.95,5,p$T)))
}
draw <- function(x) {
  par(mfrow = c(2, 2), mar = c(5, 4, 3, 1))
  mu <- x$m$mu[1:2]; C <- x$C[1:2,1:2]
  ellipse <- ellipse_points(mu,C,x$p$delta)
  direction <- c(.6,.4)
  worst <- ellipsoid_worst(direction,mu,C,x$p$delta)$mu
  plot(ellipse,type="l",lwd=2,col=lab_colors[1],xlab="US equity mean",ylab="International equity mean",main="Two-asset ellipse")
  points(mu[1],mu[2],pch=19); points(worst[1],worst[2],pch=19,col=lab_colors[4])
  if(x$p$delta>0) arrows(mu[1],mu[2],mu[1]+max(diff(range(ellipse[,1])),.001)*.3*direction[1],mu[2]+max(diff(range(ellipse[,2])),.001)*.3*direction[2],length=.08)
  allocation_plot(x$w,x$m$assets)
  windows <- seq(12,240,12)
  alloc <- sapply(windows,function(T) ellipsoid_robust(x$m$mu,x$m$covariance,mean_uncertainty_shape(x$m$covariance,T),x$p$delta,x$p$lambda)$weights)
  matplot(windows,t(alloc),type="l",lty=1,col=lab_colors,xlab="Training months",ylab="Weight",main="Sample-size sensitivity")
  legend("topright", c("US", "Intl", "Emerging", "Treasury", "Corporate"), col=lab_colors, lty=1, cex=.65, bty="n")
  radii <- seq(0,4,length.out=25)
  alloc <- sapply(radii,function(d) ellipsoid_robust(x$m$mu,x$m$covariance,x$C,d,x$p$lambda)$weights)
  matplot(radii,t(alloc),type="l",lty=1,col=lab_colors,xlab="Radius",ylab="Weight",main="Radius sensitivity")
  legend("topright", c("US", "Intl", "Emerging", "Treasury", "Corporate"), col=lab_colors, lty=1, cex=.65, bty="n")
}
interpret <- function(x) sprintf("At T = %d, radius %.1f, the uncertainty penalty is %.2f%%. The two-asset diagram uses a fixed direction (0.6, 0.4). Increase T or lower radius to reduce the penalty. The table compares Gaussian 95%% radii for known and estimated covariance.",x$p$T,x$p$delta,100*x$worst$penalty)
module_server <- function(id) experiment_server(id, controls, compute, draw, interpret)
