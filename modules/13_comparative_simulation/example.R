source("scripts/load_core.R")
fit <- comparative_simulation(T=60,repetitions=30,seed=42)
print(aggregate(cbind(population_sharpe,out_of_sample_sharpe,concentration)~method,fit$performance,mean))
