compute <- function(p) {
  fit <- comparative_simulation(T=p$T,repetitions=p$repetitions,seed=p$seed,delta=p$delta,alpha=p$alpha)
  d <- fit$performance; metrics <- c("in_sample_sharpe","population_sharpe","out_of_sample_sharpe","population_return","population_volatility","out_of_sample_return","out_of_sample_volatility","concentration","max_weight","effective_assets","weight_instability","mean_error","covariance_error")
  tab <- aggregate(d[,metrics],list(Method=d$method),function(x) mean(x,na.rm=TRUE))
  rownames(tab) <- tab$Method; tab$Method <- NULL
  windows <- sort(unique(c(max(12, floor(p$T/2)),p$T,min(480,2*p$T))))
  sensitivity <- do.call(rbind,lapply(windows,function(T) {
    if (T == p$T) return(d)
    comparative_simulation(T=T,repetitions=p$repetitions,seed=p$seed,delta=p$delta,alpha=p$alpha)$performance
  }))
  list(fit=fit,d=d,p=p,table=tab,sensitivity=sensitivity)
}
draw <- function(x) {
  par(mfrow = c(3, 2), mar = c(5, 4, 3, 1))
  par(mar=c(8,4,3,1))
  boxplot(out_of_sample_sharpe~method,x$d,las=2,cex.axis=.65,col="#c6d7df",ylab="OOS Sharpe",xlab="",main="Realized performance")
  plot(x$d$in_sample_sharpe,x$d$out_of_sample_sharpe,pch=16,col=lab_colors[1],cex=.6,xlab="In-sample Sharpe",ylab="Out-of-sample Sharpe",main="Optimism")
  abline(0,1,lty=2)
  plot(x$d$concentration,x$d$population_sharpe,pch=16,cex=.6,col=lab_colors[3],xlab="Concentration",ylab="Population Sharpe",main="Concentration and performance")
  avg <- apply(x$fit$weights,c(1,2),mean)
  barplot(t(avg),col=lab_colors,las=2,cex.names=.65,ylim=c(0,1.25),ylab="Mean weight",main="Allocation comparison")
  legend("top",legend=c("US","Intl","Emerging","Treasury","Corporate"),fill=lab_colors,cex=.65,bty="n",ncol=3)
  selected <- c("Equal weight","Mean variance","Ellipsoid robust","Oracle Sharpe")
  sensitivity <- aggregate(population_sharpe~T+method,x$sensitivity,mean)
  windows <- sort(unique(sensitivity$T))
  series <- sapply(selected,function(method) {
    subset <- sensitivity[sensitivity$method==method,]
    subset$population_sharpe[match(windows,subset$T)]
  })
  matplot(windows,series,type="b",pch=19,lty=1,col=lab_colors,xlab="Training months",ylab="Mean population Sharpe",main="Sample-size sensitivity")
  legend("bottomright",selected,col=lab_colors[1:4],lty=1,cex=.65,bty="n")
  mv <- x$d[x$d$method=="Mean variance",]
  robust <- x$d[x$d$method=="Ellipsoid robust",]
  plot(mv$mean_error,robust$population_sharpe-mv$population_sharpe,pch=19,col=lab_colors[3],
       xlab="Mean estimation error (L2)",ylab="Robust minus MV Sharpe",main="Uncertainty and robustness")
  abline(h=0,lty=2)
}
interpret <- function(x) sprintf("Across %d repetitions, equal-weight realized Sharpe averages %.2f and ellipsoid-robust %.2f. Vary sample size and radius and compare the distributions.",x$p$repetitions,x$table["Equal weight","out_of_sample_sharpe"],x$table["Ellipsoid robust","out_of_sample_sharpe"])
module_server <- function(id) experiment_server(id, controls, compute, draw, interpret, height = 1050)
