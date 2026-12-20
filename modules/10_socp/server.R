compute <- function(p) {
  m <- synthetic_market(); C <- mean_uncertainty_shape(m$covariance,p$T)
  fit <- conic_comparison(m$mu,m$covariance,C,p$delta)
  if (p$delta>0 && requireNamespace("ECOSolveR",quietly=TRUE)) fit$objectives <- c(fit$objectives,ECOS=solve_socp(m$mu,m$covariance,C,p$delta)$objective)
  list(fit=fit,p=p,table=data.frame(value=c(fit$objectives,fit$residuals,iterations=fit$iterations,gap=fit$gap)))
}
draw <- function(x) {
  par(mfrow = c(2, 2), mar = c(5, 4, 3, 1))
  z <- seq(-2,2,length.out=100)
  plot(z,abs(z),type="l",lwd=2,xlab="x",ylab="t",ylim=c(0,2),main="Cone cross-section")
  polygon(c(-2,0,2),c(2,0,2),col="#dce8e5",border=lab_colors[3])
  points(x$p$x,x$p$height,pch=19,col=if(abs(x$p$x)<=x$p$height) lab_colors[3] else lab_colors[4],cex=1.5)
  plot(z,z^2,type="l",lwd=2,xlab="x",ylab="s",main="Quadratic epigraph")
  abline(h=x$p$height,lty=2)
  barplot(x$fit$objectives,las=2,col=lab_colors,cex.names=.65,ylab="Objective",main="Equivalent formulations")
  barplot(x$fit$residuals,las=2,col=lab_colors,cex.names=.65,ylab="Violation",main="Constraint residuals")
}
interpret <- function(x) sprintf("The movable cone point is %s. Numerical scalar/QP search used %d iterations; optimality gap %.2g. %s",if(abs(x$p$x)<=x$p$height)"feasible" else "infeasible",x$fit$iterations,x$fit$gap,if(requireNamespace("ECOSolveR",quietly=TRUE))"ECOS is available." else "ECOSolveR is optional and currently unavailable.")
module_server <- function(id) experiment_server(id, controls, compute, draw, interpret)
