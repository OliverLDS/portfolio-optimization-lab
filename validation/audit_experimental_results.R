# Independent verification from compressed raw files written by a full run.
# Usage: Rscript validation/audit_experimental_results.R /path/to/reproduced/experiments/results
args <- commandArgs(trailingOnly=TRUE)
stopifnot(length(args)==1)
raw_dir <- args[1]
original <- 'experiments/results'
read_summary <- function(name,path=original) read.csv(file.path(path,paste0(name,'.csv')),check.names=FALSE)
files <- c('sample_size','market_stress','method_comparison','concentration','parameter_sensitivity','experiment_metadata')
for (name in files) {
  a <- read_summary(name); b <- read_summary(name,raw_dir)
  omit <- c('scenario_runtime_seconds','R_version','quadprog_version')
  keep <- setdiff(names(a),omit)
  stopifnot(identical(a[keep],b[keep]))
  cat(name, 'exact deterministic CSV reproduction:',nrow(a),'rows\n')
}
# Independent definitions, deliberately avoiding experiment summary and metric helpers.
stat <- function(x) {
  x <- x[is.finite(x)]; n <- length(x)
  if(!n) return(setNames(c(0,rep(NA_real_,7)),c('n','mean','median','sd','p05','p25','p75','p95')))
  q <- quantile(x,c(.05,.25,.75,.95),type=7,names=FALSE)
  c(n=n,mean=sum(x)/n,median=median(x),sd=if(n>1) sqrt(sum((x-sum(x)/n)^2)/(n-1)) else NA_real_,
    p05=q[1],p25=q[2],p75=q[3],p95=q[4])
}
paired <- function(x,y) {
  z <- x[is.finite(x)&is.finite(y)]-y[is.finite(x)&is.finite(y)]; s<-stat(z)
  se<-s['sd']/sqrt(s['n']); h<-qt(.975,s['n']-1)*se
  c(s,ci_low=unname(s['mean']-h),ci_high=unname(s['mean']+h),win_probability=mean(z>0),tie_probability=mean(z==0),MCSE=unname(se))
}
# Simplex oracle from enumerating all nonempty active sets and solving equality KKT.
# Used only in independent audit, with five assets.
oracle <- function(mu,S,l) {
  best<- -Inf; wbest<-NULL; n<-length(mu)
  for(mask in seq_len(2^n-1)) {
    j<-which(as.logical(intToBits(mask)[seq_len(n)]))
    K<-rbind(cbind(2*l*S[j,j,drop=FALSE],1),c(rep(1,length(j)),0))
    z<-solve(K,c(mu[j],1)); if(min(z[seq_along(j)]) < -1e-10) next
    w<-numeric(n); w[j]<-z[seq_along(j)]; val<-sum(w*mu)-l*sum(w*(S%*%w))
    if(val>best){best<-val;wbest<-w}
  }
  wbest
}
mu<-c(.08,.075,.10,.035,.05); vol<-c(.16,.18,.24,.065,.09)
correlation<-matrix(c(1,.75,.65,-.15,.30,.75,1,.70,-.10,.35,.65,.70,1,-.05,.35,-.15,-.10,-.05,1,.45,.30,.35,.35,.45,1),5,byrow=TRUE)
S<-outer(vol,vol)*correlation
stress<-function(m,v,r) list(mu=m,S=outer(v,v)*(correlation+(diag(5)*(1-r)+r))/2)
markets<-list(gaussian=list(mu=mu,S=S),student_t5=list(mu=mu,S=S),
  risk_off_shift=stress(c(-.04,-.06,-.09,.06,.015),c(.24,.27,.35,.07,.13),.65),
  bond_drawdown_shift=stress(c(.12,.11,.14,-.015,.005),c(.17,.20,.25,.10,.14),.55))
seeds<-setNames(20261220:20261223,names(markets)); windows<-c(24,36,60,120,240)
# Exact draw reconstruction uses the prescribed eigen square root and stream order.
draw<-function(m,V,t5) {
  e<-eigen(V/12,symmetric=TRUE); A<-e$vectors%*%diag(sqrt(e$values),5)
  X<-matrix(rnorm(240*5),240,5)%*%t(A)
  if(t5) X<-X*sqrt(3/rchisq(240,5))
  sweep(X,2,m/12,'+')
}
perf<-read_summary('market_stress'); comp<-read_summary('method_comparison'); conc<-read_summary('concentration'); param<-read_summary('parameter_sensitivity'); meta<-read_summary('experiment_metadata')
checks<-list(); max_errors<-numeric(); claim_rows<-list(); ties<-list()
compare<-function(observed,expected,label,tol=2e-10) {
  stopifnot(length(observed)==length(expected),all(is.na(observed)==is.na(expected)))
  err<-max(c(0,abs(observed-expected)),na.rm=TRUE)
  previous<-max_errors[label]; if(is.na(previous)) previous<-0
  max_errors[label]<<-max(previous,err)
  if(err>tol) stop(sprintf('%s discrepancy %.12g > %.12g',label,err,tol))
}
check_stats<-function(row,calculated,label,prefix='') {
  names_in<-paste0(prefix,setdiff(names(calculated),'MCSE'))
  actual<-unlist(row[names_in],use.names=FALSE); expected<-unname(calculated[setdiff(names(calculated),'MCSE')])
  # Raw CSV decimal serialization can change exact ties in the last bit.
  tie_columns<-grepl('win_probability|tie_probability',names_in)
  compare(actual[!tie_columns],expected[!tie_columns],label)
  if(any(tie_columns)) {
    discrepancy<-abs(actual[tie_columns]-expected[tie_columns])
    if(any(discrepancy>1e-12,na.rm=TRUE)) ties[[length(ties)+1L]]<<-data.frame(scenario=row$scenario,T=row$T,method=row$method,metric=if(is.null(row$metric)) prefix else row$metric,field=names_in[tie_columns],published=actual[tie_columns],recalculated=expected[tie_columns])
  }
}
claim<-function(id,scenario,T,metric,value,low=NA_real_,high=NA_real_,se=NA_real_,n=1000,assessment='Verified with qualifications',win=NA_real_,tie=NA_real_,numerical_win=NA_real_,numerical_tie=NA_real_) {
  claim_rows[[length(claim_rows)+1L]]<<-data.frame(claim=id,scenario,T,metric,value,ci_low=low,ci_high=high,MCSE=se,n,win_probability=win,tie_probability=tie,numerical_win_probability=numerical_win,numerical_tie_probability=numerical_tie,assessment)
}
record_pair<-function(id,scenario,T,metric,x,y) {
  p<-paired(x,y); z<-x-y; z<-z[is.finite(z)]
  claim(id,scenario,T,metric,p['mean'],p['ci_low'],p['ci_high'],p['MCSE'],p['n'],
        win=p['win_probability'],tie=p['tie_probability'],numerical_win=mean(z>1e-12),numerical_tie=mean(abs(z)<=1e-12))
}
for(scenario in names(markets)) {
  raw<-read.csv(gzfile(file.path(raw_dir,paste0('replicates_',scenario,'.csv.gz'))),check.names=FALSE)
  weight_cols<-grep('^weight_',names(raw),value=TRUE)
  market<-markets[[scenario]]
  evaluation_oracles<-lapply(c(1,3,5),function(l) oracle(market$mu,market$S,l))
  training_oracles<-lapply(c(1,3,5),function(l) oracle(mu,S,l))
  names(evaluation_oracles)<-names(training_oracles)<-c('1','3','5')
  for(l in c(1,3,5)) { # independently check oracle's budget and optimality
    w<-evaluation_oracles[[as.character(l)]]; g<-market$mu-2*l*drop(market$S%*%w); stopifnot(max(g)-sum(g*w)<1e-10)
  }
  RNGkind('L\'Ecuyer-CMRG','Inversion','Rejection'); set.seed(seeds[[scenario]]); stream<-.Random.seed
  by_window<-split(raw,raw$T); by_window<-lapply(by_window,function(x) x[order(x$repetition,x$method),])
  condition_by_T <- setNames(lapply(windows,function(T) numeric(1000)),windows)
  relative_eigen_by_T <- condition_by_T
  stopifnot(all(is.na(raw$error) | raw$error==''),
            all(is.na(raw$mean_only_error) | raw$mean_only_error==''),
            all(is.na(raw$covariance_only_error) | raw$covariance_only_error==''))
  for(i in 1:1000) {
    .Random.seed<-stream; stream<-parallel::nextRNGStream(stream)
    X<-draw(mu,S,scenario=='student_t5'); Y<-draw(market$mu,market$S,scenario=='student_t5')
    for(T in windows) {
      r<-by_window[[as.character(T)]]; count<-nrow(r)/1000; z<-r[(i-1)*count+seq_len(count),]
      stopifnot(all(z$repetition==i)); W<-as.matrix(z[weight_cols]); l<-rep(3,nrow(z)); isgrid<-grepl('^lambda=',z$method); l[isgrid]<-as.numeric(sub('lambda=([^,]+),.*','\\1',z$method[isgrid]))
      train<-X[seq_len(T),,drop=FALSE]
      for(kind in c('population','in_sample','realized')) {
        if(kind=='population'){M<-market$mu; V<-market$S} else { A<-if(kind=='in_sample') train else Y; M<-colMeans(A)*12; V<-crossprod(sweep(A,2,colMeans(A),'-'))*12/(nrow(A)-1) }
        ret<-drop(W%*%M); risk<-sqrt(rowSums((W%*%V)*W)); sr<-(ret-.02)/risk
        compare(z[[paste0(kind,'_return')]],ret,'raw_return'); compare(z[[paste0(kind,'_volatility')]],risk,'raw_volatility'); compare(z[[paste0(kind,'_sharpe')]],sr,'raw_sharpe')
      }
      compare(z$concentration,rowSums(W^2),'raw_concentration'); compare(z$effective_assets,1/rowSums(W^2),'raw_effective_assets'); compare(z$max_weight,apply(W,1,max),'raw_max_weight')
      compare(z$sharpe_optimism,z$in_sample_sharpe-z$population_sharpe,'raw_optimism')
      compare(rowSums(W),rep(1,nrow(z)),'raw_budget'); stopifnot(min(W)>=-1e-7)
      for(j in unique(l)) {
        sel<-which(l==j); o<-evaluation_oracles[[as.character(j)]]; train_o<-training_oracles[[as.character(j)]]
        u<-sum(o*market$mu)-j*sum(o*(market$S%*%o));
        compare(z$evaluation_utility_regret[sel],u-(z$population_return[sel]-j*z$population_volatility[sel]^2),'raw_regret')
        compare(z$training_oracle_L1[sel],rowSums(abs(sweep(W[sel,,drop=FALSE],2,train_o,'-'))),'raw_oracle_L1')
      }
      tm<-colMeans(train)*12; ts<-cov(train)*12
      eig<-eigen(ts,symmetric=TRUE,only.values=TRUE)$values
      condition_by_T[[as.character(T)]][i]<-max(eig)/min(eig)
      relative_eigen_by_T[[as.character(T)]][i]<-min(eig)/max(eig)
      # Independent KKT checks for every estimated allocation and grid row.
      k<-which(z$method=='1/N'); compare(as.numeric(W[k,]),rep(.2,5),'equal_weight')
      k<-which(z$method=='Oracle MV'); compare(as.numeric(W[k,]),evaluation_oracles[['3']],'oracle_weight')
      G<-matrix(tm,nrow(W),5,byrow=TRUE)-2*l*(W%*%ts)
      k<-which(z$method=='GMV'); G[k,]<- -2*drop(W[k,]%*%ts)
      k<-which(z$method=='Shrinkage'); V<-(ts+diag(diag(ts)))/2
      G[k,]<-tm-6*drop(W[k,]%*%V)
      k<-which(z$method=='Black-Litterman'); P<-c(1,-1,0,0,0); prior<-.02+6*drop(ts%*%rep(.2,5))
      post<-prior+(.05*drop(ts%*%P))*(.02-sum(P*prior))/(.05*sum(P*(ts%*%P))+.0004)
      G[k,]<-post-6*drop(W[k,]%*%ts)
      k<-which(z$method=='Box robust'); G[k,]<-G[k,]-sqrt(12*diag(ts)/T)
      radius<-rep(0,nrow(W)); radius[z$method=='Ellipsoid robust']<-1
      radius[isgrid]<-as.numeric(sub('.*delta=','',z$method[isgrid]))
      robust<-which(radius>0); if(length(robust)) G[robust,]<-G[robust,]-
        radius[robust]*sqrt(12/T)*(W[robust,,drop=FALSE]%*%ts)/z$in_sample_volatility[robust]
      k<-which(z$method=='Maximum Sharpe'); excess<-tm-.02
      if(max(excess)>0) G[k,]<-excess-z$in_sample_sharpe[k]*drop(W[k,]%*%ts)/z$in_sample_volatility[k] else {
        compare(z$in_sample_sharpe[k],max(excess/sqrt(diag(ts))),'nonpositive_max_sharpe')
        G[k,]<-0
      }
      k<-which(!z$method%in%c('1/N','Oracle MV'))
      gap<-apply(G[k,,drop=FALSE],1,max)-rowSums(G[k,,drop=FALSE]*W[k,,drop=FALSE])
      compare(pmax(0,gap),rep(0,length(k)),'allocation_KKT_gap',1e-7)
      compare(z$mean_error,rep(sqrt(sum((tm-mu)^2)),nrow(z)),'raw_mean_error'); compare(z$covariance_error,rep(sqrt(sum((ts-S)^2)),nrow(z)),'raw_covariance_error')
      if(i<=5) {
        o<-training_oracles[["3"]]; a<-oracle(tm,S,3); b<-oracle(mu,ts,3); k<-which(z$method=='Markowitz')
        compare(z$mean_only_L1[k],sum(abs(a-o)),'isolated_mean_fit'); compare(z$covariance_only_L1[k],sum(abs(b-o)),'isolated_cov_fit')
      }
    }
  }
  for(T in windows) {
    r<-by_window[[as.character(T)]]; methods<-split(r,r$method)
    md<-meta[meta$scenario==scenario & meta$T==T,]
    cond<-condition_by_T[[as.character(T)]]
    compare(c(md$covariance_condition_median,md$covariance_condition_p95,md$covariance_condition_max,md$covariance_relative_min_eigenvalue),
            c(median(cond),unname(quantile(cond,.95)),max(cond),min(relative_eigen_by_T[[as.character(T)]])),'covariance_condition',1e-8)
    stat_for<-function(m,metric) {
      d<-methods[[m]]; W<-as.matrix(d[weight_cols]); mx<-apply(W,1,max)
      switch(metric,weight_instability=rowSums(abs(W[seq(1,1000,2),]-W[seq(2,1000,2),])),
        max_weight_ge_50=as.numeric(mx>=.5-1e-8),max_weight_ge_90=as.numeric(mx>=.9-1e-8),d[[metric]])
    }
    for(tab in list(perf,conc)) {
      d<-subset(tab,scenario==raw$scenario[1] & T==as.integer(r$T[1]))
      for(k in seq_len(nrow(d))) {
        v<-stat_for(d$method[k],d$metric[k]); stopifnot(!is.null(v))
        check_stats(d[k,],stat(v),'distribution')
        stopifnot(d$failed[k]==0,d$completed[k]==1000)
      }
    }
    d<-comp[comp$scenario==scenario & comp$T==T,]
    for(k in seq_len(nrow(d))) check_stats(d[k,],paired(stat_for(d$method[k],d$metric[k]),stat_for(d$comparator[k],d$metric[k])),'paired')
    if(scenario=='gaussian') {
      p<-param[param$T==T,]
      for(k in seq_len(nrow(p))) {
        m<-p$method[k]; nom<-sprintf('lambda=%g,delta=0',p$lambda[k]);
        for(metric in c('population_sharpe','realized_sharpe','concentration','max_weight','effective_assets','robust_gap')) check_stats(p[k,],stat(stat_for(m,metric)),'parameter_distribution',paste0(metric,'_'))
        check_stats(p[k,],stat(stat_for(m,'weight_instability')),'parameter_instability','instability_')
        for(metric in c('population_sharpe','realized_sharpe')) for(cmp in c('nominal','equal')) check_stats(p[k,],paired(stat_for(m,metric),stat_for(if(cmp=='nominal') nom else '1/N',metric)),'parameter_paired',paste0(metric,'_vs_',cmp,'_'))
      }
      for(metric in c('in_sample_sharpe','population_sharpe','realized_sharpe')) claim(1,scenario,T,metric,mean(stat_for('Markowitz',metric)))
      for(metric in c('population_sharpe','realized_sharpe')) record_pair(3,scenario,T,paste0('equal_minus_robust_',metric),stat_for('1/N',metric),stat_for('Ellipsoid robust',metric))
      if(T==60) for(m in c('Markowitz','Ellipsoid robust')) for(metric in c('weight_instability','effective_assets')) claim(4,scenario,T,paste(m,metric),mean(stat_for(m,metric)),n=if(metric=='weight_instability') 500 else 1000)
      positive<-p[p$delta>0,]; count<-sum(vapply(seq_len(nrow(positive)),function(k) mean(stat_for(positive$method[k],'concentration'))>mean(stat_for(sprintf('lambda=%g,delta=0',positive$lambda[k]),'concentration')),logical(1)))
      claim(4,scenario,T,'positive_radius_more_concentrated',count,n=nrow(positive))
    }
    if(T==60) {
      record_pair(2,scenario,T,'robust_minus_markowitz_population_sharpe',stat_for('Ellipsoid robust','population_sharpe'),stat_for('Markowitz','population_sharpe'))
      record_pair(2,scenario,T,'robust_minus_markowitz_realized_sharpe',stat_for('Ellipsoid robust','realized_sharpe'),stat_for('Markowitz','realized_sharpe'))
      treasury<-weight_cols[4]; for(m in c('Markowitz','Ellipsoid robust')) claim(2,scenario,T,paste(m,'treasury_weight'),mean(stat_for(m,treasury)))
    }
  }
  cat('Independent raw metrics and summaries checked:',scenario,nrow(raw),'rows\n')
}
print(max_errors)
if(length(ties)) {
  discrepancies<-do.call(rbind,ties); print(head(discrepancies));
  stop(sprintf('%d strict win/tie discrepancies; use the 17-digit raw export.', nrow(discrepancies)))
}
cat('All strict win and tie probabilities reproduced from raw precision.\n')
claim_table<-do.call(rbind,claim_rows)
claim(4,'gaussian',NA,'positive_radius_more_concentrated_total',sum(claim_table$value[claim_table$metric=='positive_radius_more_concentrated']),n=75)
write.csv(do.call(rbind,claim_rows),'validation/results/claim_verification.csv',row.names=FALSE,na='')
