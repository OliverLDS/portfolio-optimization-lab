# Run from repository root. Optional ECOS; independent SLSQP is always run.
source('scripts/load_core.R')
source('validation/ecos_reference.R')
set.seed(917231, kind = 'Mersenne-Twister', normal.kind = 'Inversion')
# Prespecified tolerances: absolute floor plus relative scale of objective terms.
feas_tol <- 1e-7
objective_tol <- function(mu, S, C, d, l) 1e-8 + 1e-6 * max(abs(mu), l * max(abs(S)), d * sqrt(max(0, diag(C))))
objective <- function(w, mu, S, C, d, l) sum(mu*w) - l*sum(w*(S%*%w)) - d*sqrt(max(0,sum(w*(C%*%w))))
# Smooth independent approximation: replacing norm by sqrt(norm^2+eps^2)
# changes every objective by at most delta*eps. No scalar/QP subproblems.
independent <- function(mu,S,C,d,l,accuracy=1e-12) {
  n <- length(mu)
  audit_factor(S,n); audit_factor(C,n)
  eps <- 1e-11 * max(1, sqrt(max(diag(C))))
  B <- audit_factor(C,n)
  fn <- function(w) -sum(mu*w) + l*sum(w*(S%*%w)) + d*sqrt(sum((B%*%w)^2)+eps^2)
  gr <- function(w) -mu + 2*l*drop(S%*%w) + d*drop(crossprod(B,B%*%w))/sqrt(sum((B%*%w)^2)+eps^2)
  fit <- nloptr::nloptr(rep(1/n,n), eval_f=fn, eval_grad_f=gr,
    lb=rep(0,n), ub=rep(1,n), eval_g_eq=function(w) sum(w)-1,
    eval_jac_g_eq=function(w) matrix(1,1,n),
    opts=list(algorithm='NLOPT_LD_SLSQP', xtol_rel=accuracy, ftol_abs=accuracy^2, maxeval=2000))
  # Gradient bound for the smooth objective plus uniform smoothing error.
  w <- fit$solution
  g <- -gr(w)
  list(weights=w,status=as.character(fit$status),gap=max(g)-sum(g*w)+d*eps, info=fit$message)
}
certificate <- function(w,mu,S,C,d,l) {
  v <- drop(C%*%w); z <- sqrt(max(0,sum(w*v)))
  if (d > 0 && z < 1e-10 && max(abs(C)) > 0) return(NA_real_) # nonsmooth; no arbitrary subgradient
  g <- mu-2*l*drop(S%*%w)
  if (d>0 && z>0) g <- g-d*v/z
  max(0,max(g)-sum(g*w))
}
# An independent upper bound for max(a'w-lambda*w'Sw) on the simplex.
# Enumerate nonempty supports and solve the equality KKT equations. Every
# feasible candidate gives a global concavity bound via its gradient, even
# if its support is not optimal. This remains valid for PSD singular S.
quadratic_upper_bound <- function(a, S, lambda) {
  n <- length(a)
  bound_at <- function(w) {
    g <- a - 2 * lambda * drop(S %*% w)
    sum(a * w) - lambda * sum(w * (S %*% w)) + max(g) - sum(g * w)
  }
  upper <- bound_at(rep(1 / n, n))
  for (mask in seq_len(2^n - 1)) {
    j <- which(as.logical(intToBits(mask)[seq_len(n)]))
    K <- rbind(cbind(2 * lambda * S[j, j, drop = FALSE], 1),
               c(rep(1, length(j)), 0))
    candidate <- tryCatch(solve(K, c(a[j], 1)), error = function(e) NULL)
    if (is.null(candidate) || any(candidate[seq_along(j)] < -1e-10)) next
    w <- numeric(n)
    # Make the certificate candidate exactly feasible, without altering the
    # returned conic allocation being tested.
    w[j] <- pmax(candidate[seq_along(j)], 0)
    w <- w / sum(w)
    upper <- min(upper, bound_at(w))
  }
  upper
}

# For a feasible norm-dual vector u, f(v) <= lambda*w'Sw + max(mu-2lambda*Sw-delta*B'u).
# Optimize this affine upper bound over the unit ball only when the ordinary
# gradient certificate is loose or the norm is near zero. Recompute the bound
# from a normalized feasible u; the optimization status is not the proof.
dual_certificate <- function(w,mu,S,C,d,l,refine=FALSE) {
  g <- certificate(w,mu,S,C,d,l)
  if(is.finite(g) && g < 1e-7 && !refine) return(g)
  n <- length(w); B <- audit_factor(C,n); base <- mu-2*l*drop(S%*%w)
  solve <- nloptr::nloptr(c(rep(0,n),max(base)),
    eval_f=function(x) x[n+1], eval_grad_f=function(x) c(rep(0,n),1),
    eval_g_ineq=function(x) c(sum(x[1:n]^2)-1, base-d*drop(crossprod(B,x[1:n]))-x[n+1]),
    eval_jac_g_ineq=function(x) rbind(c(2*x[1:n],0),cbind(-d*t(B),-1)),
    opts=list(algorithm='NLOPT_LD_SLSQP',xtol_rel=1e-12,ftol_abs=1e-14,maxeval=2000))
  u <- solve$solution[1:n]; u <- u/max(1,sqrt(sum(u^2)))
  tangent <- l*sum(w*(S%*%w))+max(base-d*drop(crossprod(B,u)))
  if (refine) {
    # The norm support inequality is global for any feasible u. Retaining
    # the quadratic term rather than linearizing it gives a tighter bound
    # on the same objective. Also try the norm direction at the returned w.
    candidates <- list(u)
    z <- drop(B %*% w)
    if (sum(z^2) > 0) candidates[[2]] <- z / sqrt(sum(z^2))
    upper <- vapply(candidates, function(v) {
      v <- v / max(1, sqrt(sum(v^2)))
      quadratic_upper_bound(mu - d * drop(crossprod(B, v)), S, l)
    }, numeric(1))
    tangent <- min(tangent, upper)
  }
  max(0, tangent-objective(w,mu,S,C,d,l))
}
cases <- list()
add <- function(label,mu,S,C,d,l,T=NA_real_,proportional=FALSE,domain='valid') {
  cases[[length(cases)+1L]] <<- list(label=label,mu=mu,S=S,C=C,d=d,l=l,T=T,proportional=proportional,domain=domain)
}
m <- synthetic_market()
for (i in 1:60) {
  n <- 2L; S <- crossprod(matrix(rnorm(n*n),n))*.015 + diag(.0001,n)
  mu <- runif(n,-.1,.25); T <- c(24,60,240)[1+(i-1)%%3]; d <- c(0,.01,1,4,20)[1+(i-1)%%5]
  l <- c(.2,3,10)[1+(i-1)%%3]
  add('two_asset',mu,S,12*S/T,d,l,T,TRUE)
}
for (T in c(24,36,60,120,240)) for (l in c(1,3,5)) for (d in c(0,.01,1,4,20)) {
  e <- estimate_moments(simulate_returns(T,m$mu,m$covariance))
  add('synthetic',e$mu,e$covariance,12*e$covariance/T,d,l,T,TRUE)
}
for (i in 1:150) {
  n <- 3L+i%%3L; S <- crossprod(matrix(rnorm(n*n),n))*.01 + diag(.001,n)
  mu <- runif(n,-.1,.3); T <- c(24,60,240)[1+(i-1)%%3]; d <- c(0,.01,1,4,20)[1+(i-1)%%5]; l <- c(.2,3,10)[1+(i-1)%%3]
  prop <- i%%3==0; B <- matrix(rnorm((n-i%%2)*n),n-i%%2,n)
  C <- if(prop) 12*S/T else crossprod(B)*.004
  add('random',mu,S,C,d,l,T,prop)
}
for (i in 1:15) {
  S <- diag(c(.04,.02,.04*10^(-5-i%%5)),3); T <- 60; d <- c(0,1,20)[1+i%%3]
  add('near_singular',c(.05,.06,.04),S,12*S/T,d,3,T,TRUE)
}
add('null_shape',c(.08,.08),diag(.02,2),matrix(c(1,-1,-1,1),2)*.01,4,3)
add('zero_shape',c(.08,.05),diag(.02,2),matrix(0,2,2),4,3)
add('corner',c(.5,-.5),diag(.02,2),diag(.01,2),1,3)
add('singular_covariance',c(.1,.05),diag(c(.02,0)),diag(.01,2),1,3,domain='PSD_only')
add('indefinite_covariance',c(.1,.05),diag(c(.02,-.01)),diag(.01,2),1,3,domain='invalid')
add('indefinite_shape',c(.1,.05),diag(.02,2),diag(c(.01,-.01)),1,3,domain='invalid')
add('asymmetric_shape',c(.1,.05),diag(.02,2),matrix(c(.01,.01,0,.01),2),1,3,domain='invalid')
run <- function(f) {
  start <- proc.time()[3]; ans <- tryCatch(f(), error=function(e) list(status='error',info=conditionMessage(e)))
  ans$seconds <- unname(proc.time()[3]-start); ans
}
field <- function(x,k) if(is.null(x[[k]])) NA else x[[k]]
rows <- list(); has_ecos <- requireNamespace('ECOSolveR',quietly=TRUE)
for (i in seq_along(cases)) {
  a <- cases[[i]]; mu<-a$mu; S<-a$S; C<-a$C; d<-a$d; l<-a$l
  ref <- run(function() independent(mu,S,C,d,l))
  fits <- list(SLSQP=ref, SLSQP_loose=run(function() independent(mu,S,C,d,l,1e-9)),
               general=run(function() ellipsoid_robust(mu,S,C,d,l)))
  if(a$proportional) fits$specialized <- run(function() iid_ellipsoid_robust(mu,S,a$T,d,l))
  if(has_ecos) {
    fits$ECOS <- run(function() ecos_reference(mu,S,C,d,l))
    fits$ECOS_loose <- run(function() ecos_reference(mu,S,C,d,l,1e-7))
    fits$ECOS_production <- run(function() {
      fit <- solve_socp(mu,S,C,d,l)
      list(weights=fit$weights,status=as.character(fit$status[1]),cone=max(fit$residuals),
           pres=unname(fit$solver_summary["pres"]),dres=unname(fit$solver_summary["dres"]),
           gap=unname(fit$solver_summary["gap"]),info=fit$info)
    })
  } else fits$ECOS <- list(status='unavailable',info='ECOSolveR absent')
  if(length(mu)==2 && a$domain=='valid') {
    grid <- seq(0,1,length.out=100001); W<-rbind(grid,1-grid)
    v<-drop(mu%*%W)-l*colSums(W*(S%*%W))-d*sqrt(pmax(0,colSums(W*(C%*%W))))
    fits$grid <- list(weights=W[,which.max(v)],status='grid')
  }
  for (method in names(fits)) {
    fit<-fits[[method]]; w<-fit$weights; rw<-ref$weights
    val<-if(length(w)) objective(w,mu,S,C,d,l) else NA_real_
    rv<-if(length(rw)) objective(rw,mu,S,C,d,l) else NA_real_
    diff<-abs(val-rv); tol<-objective_tol(mu,S,C,d,l)
    budget<-if(length(w)) abs(sum(w)-1) else NA_real_; nonneg<-if(length(w)) max(0,-min(w)) else NA_real_
    expected_error <- a$domain=='invalid' || (a$domain=='PSD_only' && method %in% c('general','specialized','ECOS_production'))
    lifted_cone <- NA_real_
    if(length(w)) {
      model <- audit_conic_model(mu,S,C,d,l)
      n <- length(mu); x <- c(w,sum(w*(S%*%w)),sqrt(max(0,sum(w*(C%*%w)))))
      slack <- drop(model$h-model$G%*%x)
      cone_violation <- function(z) max(0,sqrt(sum(z[-1]^2))-z[1])
      lifted_cone <- max(cone_violation(slack[n+seq_len(n+2)]),cone_violation(tail(slack,n+1)))
    }
    tangent_gap <- if(length(w)) dual_certificate(w,mu,S,C,d,l) else NA_real_
    dual_gap <- tangent_gap
    if (length(w) && grepl("^ECOS", method) && is.finite(tangent_gap) && tangent_gap > tol)
      dual_gap <- min(tangent_gap, dual_certificate(w,mu,S,C,d,l,refine=TRUE))
    status_ok <- if(method %in% c('SLSQP','SLSQP_loose')) fit$status %in% c('3','4') else
      if(method %in% c('ECOS','ECOS_loose','ECOS_production')) fit$status=='0' && fit$cone<=feas_tol &&
        is.finite(fit$pres) && fit$pres<=feas_tol && is.finite(fit$dres) && fit$dres<=feas_tol else TRUE
    pass <- if(fit$status=='unavailable') NA else if(expected_error) fit$status=='error' else
      length(w)>0 && is.finite(diff) && diff<=tol && budget<=feas_tol && nonneg<=feas_tol &&
      status_ok && (method %in% c('grid','SLSQP_loose','ECOS_loose') || dual_gap<=tol)
    rows[[length(rows)+1L]]<-data.frame(case=i,label=a$label,domain=a$domain,method=method,n=length(mu),T=a$T,lambda=l,delta=d,
      status=paste(fit$status,collapse=' '),info=paste(field(fit,'info'),collapse=' '),weights=paste(format(w,digits=17),collapse=';'),
      objective=val,reference_objective=rv,abs_difference=diff,relative_difference=diff/max(abs(val),abs(rv),1e-12),
      objective_tolerance=tol,L1=if(length(w)&&length(rw)) sum(abs(w-rw)) else NA_real_,
      max_weight_difference=if(length(w)&&length(rw)) max(abs(w-rw)) else NA_real_,budget=budget,nonnegativity=nonneg,
      cone_residual=field(fit,'cone'),lifted_cone_residual=lifted_cone,primal_residual=field(fit,'pres'),dual_residual=field(fit,'dres'),reported_gap=field(fit,'gap'),
      independent_gradient_gap=if(length(w)) certificate(w,mu,S,C,d,l) else NA_real_,
      independent_tangent_gap=tangent_gap,independent_dual_gap=dual_gap,condition=kappa(S,exact=TRUE),seconds=field(fit,'seconds'),pass=pass)
  }
}
result<-do.call(rbind,rows)
dir.create('validation/results',recursive=TRUE,showWarnings=FALSE)
write.csv(result,'validation/results/solver_comparison.csv',row.names=FALSE,na='')
print(with(result,table(method,pass,useNA='ifany')))
print(subset(result,!is.na(pass)&!pass,select=c(case,label,method,status,info,abs_difference,objective_tolerance,budget,nonnegativity,cone_residual,primal_residual,dual_residual,reported_gap,independent_tangent_gap,independent_dual_gap)))

if (any(!result$pass, na.rm=TRUE)) stop('Solver comparison has failures; inspect the saved case-level CSV.')
