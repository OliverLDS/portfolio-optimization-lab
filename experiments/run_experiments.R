# From the repository root: Rscript experiments/run_experiments.R
# --pilot runs 20 repetitions per configuration into an ignored pilot directory.
# --save-replicates adds compressed per-repetition CSV files.
source("scripts/load_core.R")
source("experiments/configurations.R")
source("experiments/experiment_engine.R")
source("experiments/summarize_results.R")

args <- commandArgs(trailingOnly = TRUE)
stopifnot(all(args %in% c("--pilot", "--save-replicates")))
pilot <- "--pilot" %in% args
config <- experiment_config(if (pilot) 20L else 1000L)
output <- if (pilot) "experiments/pilot_results" else "experiments/results"
dir.create(output, recursive = TRUE, showWarnings = FALSE)
cat("Output:", output, "\n")
cat("Repetitions per scenario and training size:", config$repetitions, "\n")
scenarios <- experiment_scenarios()
results <- setNames(vector("list", length(scenarios)), names(scenarios))
for (name in names(scenarios)) {
  elapsed <- system.time(records <- run_scenario(name, scenarios[[name]], config))[["elapsed"]]
  results[[name]] <- summarize_scenario(name, records, config)
  results[[name]]$metadata$scenario_runtime_seconds <- elapsed
  results[[name]]$metadata$distribution <- scenarios[[name]]$distribution
  results[[name]]$metadata$df <- if (is.null(scenarios[[name]]$df)) NA_real_ else scenarios[[name]]$df
  results[[name]]$metadata$train_annual_mu <- paste(scenarios[[name]]$train$mu, collapse = ";")
  results[[name]]$metadata$evaluation_annual_mu <- paste(scenarios[[name]]$evaluation$mu, collapse = ";")
  results[[name]]$metadata$train_annual_volatility <- paste(sqrt(diag(scenarios[[name]]$train$covariance)), collapse = ";")
  results[[name]]$metadata$evaluation_annual_volatility <- paste(sqrt(diag(scenarios[[name]]$evaluation$covariance)), collapse = ";")
  results[[name]]$metadata$train_correlation_row_major <- paste(as.vector(t(scenarios[[name]]$train$correlation)), collapse = ";")
  results[[name]]$metadata$evaluation_correlation_row_major <- paste(as.vector(t(scenarios[[name]]$evaluation$correlation)), collapse = ";")
  if ("--save-replicates" %in% args) write_replicates(records, name, output)
  cat(sprintf("%s summarized in %.2f seconds of simulation\n", name, elapsed))
  rm(records)
}
bind <- function(field) do.call(rbind, lapply(results, function(result) result[[field]]))
write_result <- function(x, name) write.csv(x, file.path(output, name), row.names = FALSE, na = "")
write_result(bind("metadata"), "experiment_metadata.csv")
write_result(results$gaussian$performance, "sample_size.csv")
write_result(bind("comparisons"), "method_comparison.csv")
write_result(results$gaussian$parameters, "parameter_sensitivity.csv")
write_result(bind("performance"), "market_stress.csv")
write_result(bind("concentration"), "concentration.csv")
cat("Completed allocations:", sum(bind("metadata")$unique_allocations_attempted),
    "| failures:", sum(bind("metadata")$unique_allocations_failed), "\n")
cat("Saved six summary CSV files in", output, "\n")
