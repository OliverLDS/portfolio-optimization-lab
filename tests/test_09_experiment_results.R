# Validate the full, committed experiment artifacts and statistical invariants.
read_result <- function(name) read.csv(file.path("experiments/results", name), check.names = FALSE)
metadata <- read_result("experiment_metadata.csv")
sample_size <- read_result("sample_size.csv")
comparison <- read_result("method_comparison.csv")
parameter <- read_result("parameter_sensitivity.csv")
stress <- read_result("market_stress.csv")
allocation <- read_result("concentration.csv")
stopifnot(nrow(metadata) == 20L, nrow(parameter) == 90L,
          length(unique(metadata$scenario)) == 4L,
          identical(sort(unique(metadata$T)), c(24L,36L,60L,120L,240L)),
          all(metadata$repetitions == 1000L), all(metadata$evaluation_T == 240L),
          sum(metadata$unique_allocations_attempted) == 260000L,
          sum(metadata$auxiliary_fits_attempted) == 40000L,
          all(metadata$unique_allocations_failed >= 0),
          all(metadata$unique_allocations_failed <= metadata$unique_allocations_attempted),
          all(metadata$maximum_robust_gradient_gap <= 1e-7),
          all(metadata$covariance_condition_median <= metadata$covariance_condition_max))
for (data in list(sample_size, comparison, stress, parameter, allocation)) {
  stopifnot(all(data$completed + data$failed == data$repetitions))
}
stopifnot(all(comparison$n <= comparison$repetitions),
          all(comparison$win_probability >= 0 & comparison$win_probability <= 1),
          all(comparison$tie_probability >= 0 & comparison$tie_probability <= 1),
          all(comparison$win_probability + comparison$tie_probability <= 1 + 1e-12))
half_width <- qt(.975, comparison$n - 1) * comparison$sd / sqrt(comparison$n)
stopifnot(max(abs(comparison$ci_low - (comparison$mean - half_width))) < 1e-12,
          max(abs(comparison$ci_high - (comparison$mean + half_width))) < 1e-12)
zero <- parameter[parameter$delta == 0, ]
stopifnot(nrow(zero) == 15L,
          all(zero$population_sharpe_vs_nominal_mean == 0),
          all(zero$realized_sharpe_vs_nominal_mean == 0),
          all(zero$population_sharpe_vs_nominal_tie_probability == 1),
          all(zero$realized_sharpe_vs_nominal_tie_probability == 1))
stopifnot(all(allocation$n[allocation$metric == "weight_instability"] <= 500L),
          all(allocation$mean[allocation$metric == "concentration"] >= .2 - 1e-7),
          all(allocation$mean[allocation$metric == "concentration"] <= 1 + 1e-7),
          all(allocation$mean[allocation$metric == "effective_assets"] >= 1 - 1e-7),
          all(allocation$mean[allocation$metric == "effective_assets"] <= 5 + 1e-7))
asset_weights <- allocation[startsWith(allocation$metric, "weight_") &
                               allocation$metric != "weight_instability", ]
totals <- aggregate(mean ~ scenario + T + method, asset_weights, sum)
stopifnot(max(abs(totals$mean - 1)) < 1e-7)
gaussian <- stress[stress$scenario == "gaussian", ]
rownames(gaussian) <- NULL
stopifnot(identical(gaussian, sample_size))
# Six nonempty figures are generated exclusively from CSV data.
figures <- c("estimation_error", "sharpe_distributions", "paired_sharpe_difference",
             "sample_size_sensitivity", "parameter_heatmap", "allocation_concentration")
stopifnot(all(file.info(file.path("experiments/figures", paste0(figures, ".png")))$size > 10000))
