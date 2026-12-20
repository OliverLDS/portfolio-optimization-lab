source("scripts/load_core.R")
m <- synthetic_market()
sample <- estimate_moments(simulate_returns(24,m$mu,m$covariance,seed=42))$covariance
shrunk <- shrink_covariance(sample,.5,"constant_correlation")
print(c(sample=covariance_condition(sample),shrunk=covariance_condition(shrunk)))
print(minimum_variance(shrunk))
