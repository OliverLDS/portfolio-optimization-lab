compute <- function(p) {
  m <- synthetic_market()
  prior <- equilibrium_returns(m$covariance,c(.3,.2,.1,.25,.15),6,.02)
  P <- matrix(if(p$view=="Absolute US equities") c(1,0,0,0,0) else c(1,-1,0,0,0),1)
  post <- black_litterman(prior,m$covariance,P,p$Q/100,matrix((p$uncertainty/100)^2,1),p$tau)$mu
  w <- cbind(Prior=mean_variance(prior,m$covariance),Posterior=mean_variance(post,m$covariance))
  list(m=m,prior=prior,post=post,w=w,P=P,p=p,table=data.frame(Prior=prior,Posterior=post,Prior_weight=w[,1],Posterior_weight=w[,2]))
}
draw <- function(x) {
  par(mfrow = c(2, 2), mar = c(5, 4, 3, 1))
  barplot(t(cbind(x$prior,x$post)),beside=TRUE,col=lab_colors[1:2],names.arg=seq_len(5),ylab="Annual expected total return",main="Prior and posterior")
  legend("topright",c("Prior","Posterior"),fill=lab_colors[1:2],bty="n")
  allocation_plot(x$w,x$m$assets)
  uncertainty <- seq(.001,.15,length.out=50)
  vals <- sapply(uncertainty,function(u) drop(x$P %*% black_litterman(x$prior,x$m$covariance,x$P,x$p$Q/100,matrix(u^2,1),x$p$tau)$mu))
  plot(100*uncertainty,100*vals,type="l",lwd=2,xlab="View SD (%)",ylab="Posterior view return (%)",main="Confidence sensitivity")
  abline(h=100*drop(x$P%*%x$prior),lty=2)
  abline(h=x$p$Q,col=lab_colors[2],lty=2)
  barplot(x$post-x$prior,col=lab_colors,names.arg=seq_len(5),ylab="Return adjustment",main="Effect of the view")
}
interpret <- function(x) sprintf("The prior view return is %.2f%% and posterior %.2f%%. Reduce view uncertainty to move the posterior toward Q = %.2f%%.",100*drop(x$P%*%x$prior),100*drop(x$P%*%x$post),x$p$Q)
module_server <- function(id) experiment_server(id, controls, compute, draw, interpret)
