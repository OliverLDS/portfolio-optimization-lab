source("scripts/load_core.R")
fit <- estimation_experiment(T=60,repetitions=30,seed=42)
print(colMeans(fit$performance))
print(apply(fit$sensitivity,2,median))
