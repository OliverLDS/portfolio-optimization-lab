compute <- function(p) {
  p0 <- c(p$recession,(1-p$recession)*5/8,(1-p$recession)*3/8)
  fit <- credal_portfolio(p0=p0,epsilon=p$epsilon,risk_aversion=p$risk)
  list(fit=fit,p0=p0,p=p,table=data.frame(equity=fit$weights[1],bond=fit$weights[2],lower=fit$expectation[1],upper=fit$expectation[2],worst_utility=fit$utility))
}
draw <- function(x) {
  par(mfrow = c(2, 2), mar = c(5, 4, 3, 1))
  triangle <- rbind(c(0,0),c(1,0),c(.5,sqrt(3)/2))
  plot(triangle,type="n",asp=1,xlab="",ylab="",axes=FALSE,main="Probability simplex",xlim=c(-.15,1.15),ylim=c(-.1,1))
  polygon(triangle,border="grey50"); text(triangle,c("Recession","Normal","Boom"),pos=c(2,4,3),cex=.8)
  polygon(x$fit$vertices%*%triangle,col="#dce8e5",border=lab_colors[3],lwd=2)
  points(matrix(x$p0,1)%*%triangle,pch=19)
  plot(x$fit$equity,x$fit$worst_utility,type="l",lwd=2,xlab="Equity weight",ylab="Worst utility",main="Robust decision")
  abline(v=x$fit$weights[1],col=lab_colors[4],lty=2)
  barplot(x$fit$expectation,col=lab_colors[1:2],ylab="Expected return",main="Expectation bounds")
  eps <- seq(0,1,.05)
  alloc <- sapply(eps,function(e) credal_portfolio(p0=x$p0,epsilon=e,risk_aversion=x$p$risk)$weights[1])
  plot(eps,alloc,type="l",xlab="Ambiguity",ylab="Equity weight",main="Ambiguity sensitivity",ylim=c(0,1))
}
interpret <- function(x) sprintf("The grid selects %.1f%% equity. The lower and upper expected returns are %.2f%% and %.2f%%. Increase ambiguity to explore how probability uncertainty changes the allocation.",100*x$fit$weights[1],100*x$fit$expectation[1],100*x$fit$expectation[2])
module_server <- function(id) experiment_server(id, controls, compute, draw, interpret)
