source("scripts/load_core.R")
m <- synthetic_market()
w <- equal_weight(length(m$mu))
sample <- estimate_moments(simulate_returns(60,m$mu,m$covariance,seed=42))
print(rbind(Equal=portfolio_metrics(w,m$mu,m$covariance,.02),
            Estimated=portfolio_metrics(mean_variance(sample$mu,sample$covariance),m$mu,m$covariance,.02)))
