# All statistics are computed from the per-repetition records. Confidence
# intervals describe Monte Carlo error in the estimated paired mean.
distribution_summary <- function(x) {
  x <- x[is.finite(x)]
  n <- length(x)
  if (!n) return(c(n = 0, mean = NA, median = NA, sd = NA,
                   p05 = NA, p25 = NA, p75 = NA, p95 = NA))
  q <- quantile(x, c(.05, .25, .75, .95), names = FALSE)
  c(n = n, mean = mean(x), median = median(x), sd = sd(x),
    p05 = q[1], p25 = q[2], p75 = q[3], p95 = q[4])
}

paired_summary <- function(a, b) {
  valid <- is.finite(a) & is.finite(b)
  difference <- a[valid] - b[valid]
  s <- distribution_summary(difference)
  n <- s[["n"]]
  half_width <- if (n > 1) qt(.975, n - 1) * s[["sd"]] / sqrt(n) else NA_real_
  c(s, ci_low = s[["mean"]] - half_width, ci_high = s[["mean"]] + half_width,
    win_probability = if (n > 0) mean(difference > 0) else NA_real_,
    tie_probability = if (n > 0) mean(difference == 0) else NA_real_)
}

failure_description <- function(errors) {
  counts <- table(errors[nzchar(errors)])
  paste(sprintf("%s (%d)", names(counts), as.integer(counts)), collapse = " | ")
}

record_header <- function(scenario, T, config, record, method, lambda, delta) {
  errors <- record$errors[, method]
  data.frame(scenario = scenario, T = as.integer(T), evaluation_T = config$evaluation_T,
    seed = config$seeds[[scenario]], repetitions = config$repetitions,
    method = method, lambda = lambda, delta = delta,
    completed = sum(!nzchar(errors)), failed = sum(nzchar(errors)),
    failure_reasons = failure_description(errors), stringsAsFactors = FALSE)
}

instability_values <- function(record, method, repetitions) {
  j <- match(method, dimnames(record$values)[[2]])
  odd <- seq(1L, repetitions, by = 2L)
  even <- odd + 1L
  apply(abs(record$weights[, j, odd, drop = FALSE] -
            record$weights[, j, even, drop = FALSE]), 3, sum)
}

summarize_scenario <- function(scenario, records, config) {
  summaries <- list()
  comparisons <- list()
  concentrations <- list()
  parameters <- list()
  metadata <- list()
  performance_metrics <- setdiff(research_metric_names,
    c("concentration", "max_weight", "effective_assets"))
  for (T in names(records)) {
    record <- records[[T]]
    rows <- list()
    pairs <- list()
    allocations <- list()
    parameter_rows <- list()
    for (method in research_methods) {
      delta <- if (method %in% c("Ellipsoid robust", "Box robust")) config$delta else NA_real_
      lambda <- if (method %in% c("1/N", "GMV", "Maximum Sharpe")) NA_real_ else config$lambda
      header <- record_header(scenario, T, config, record, method, lambda, delta)
      rows[[method]] <- do.call(rbind, lapply(performance_metrics, function(metric) {
        metric_header <- header
        if (method == "Markowitz" && metric %in% colnames(record$isolation_errors)) {
          errors <- record$isolation_errors[, metric]
          metric_header$failed <- sum(nzchar(errors))
          metric_header$completed <- sum(!nzchar(errors))
          metric_header$failure_reasons <- failure_description(errors)
        }
        cbind(metric_header, metric = metric,
          as.data.frame(as.list(distribution_summary(record$values[, method, metric]))))
      }))
      for (comparator in setdiff(c("Markowitz", "1/N"), method)) {
        for (metric in c("population_sharpe", "realized_sharpe")) {
          pairs[[length(pairs) + 1L]] <- cbind(header, comparator = comparator,
            comparator_failed = sum(nzchar(record$errors[, comparator])), metric = metric,
            as.data.frame(as.list(paired_summary(record$values[, method, metric],
                                                record$values[, comparator, metric]))))
        }
      }
    }
    # Concentration summaries for the baseline and every parameter setting.
    for (method in dimnames(record$values)[[2]]) {
      grid <- config$parameter_grid
      grid_index <- match(method, parameter_name(grid$lambda, grid$delta))
      lambda <- if (!is.na(grid_index)) grid$lambda[grid_index] else
        if (method %in% c("1/N", "GMV", "Maximum Sharpe")) NA_real_ else config$lambda
      delta <- if (!is.na(grid_index)) grid$delta[grid_index] else
        if (method %in% c("Ellipsoid robust", "Box robust")) config$delta else NA_real_
      header <- record_header(scenario, T, config, record, method, lambda, delta)
      max_weight <- record$values[, method, "max_weight"]
      values <- list(concentration = record$values[, method, "concentration"],
        max_weight = max_weight, effective_assets = record$values[, method, "effective_assets"],
        weight_instability = instability_values(record, method, config$repetitions),
        max_weight_ge_50 = as.numeric(max_weight >= .5 - 1e-8),
        max_weight_ge_90 = as.numeric(max_weight >= .9 - 1e-8))
      asset_weights <- setNames(lapply(seq_len(dim(record$weights)[1]), function(asset) {
          record$weights[asset, method, ]
        }), paste0("weight_", make.names(dimnames(record$weights)[[1]])))
      values <- c(values, asset_weights)
      allocations[[method]] <- do.call(rbind, lapply(names(values), function(metric) {
        cbind(header, metric = metric, as.data.frame(as.list(distribution_summary(values[[metric]]))))
      }))
      if (!is.na(grid_index)) {
        nominal <- parameter_name(lambda, 0)
        row <- header
        for (metric in c("population_sharpe", "realized_sharpe", "concentration",
                         "max_weight", "effective_assets", "robust_gap")) {
          s <- distribution_summary(record$values[, method, metric])
          row[paste(metric, names(s), sep = "_")] <- as.list(s)
        }
        s <- distribution_summary(values$weight_instability)
        row[paste("instability", names(s), sep = "_")] <- as.list(s)
        for (metric in c("population_sharpe", "realized_sharpe")) {
          for (reference in c("nominal", "equal")) {
            comparator <- if (reference == "nominal") nominal else "1/N"
            s <- paired_summary(record$values[, method, metric], record$values[, comparator, metric])
            row[paste(metric, "vs", reference, names(s), sep = "_")] <- as.list(s)
          }
        }
        row$nominal_failed <- sum(nzchar(record$errors[, nominal]))
        row$equal_failed <- sum(nzchar(record$errors[, "1/N"]))
        parameter_rows[[method]] <- row
      }
    }
    summaries[[T]] <- do.call(rbind, rows)
    comparisons[[T]] <- do.call(rbind, pairs)
    concentrations[[T]] <- do.call(rbind, allocations)
    parameters[[T]] <- do.call(rbind, parameter_rows)
    # Grid rows duplicate two baseline allocations (λ=3, δ=0 and δ=1).
    aliases <- if (scenario == "gaussian")
      parameter_name(config$lambda, c(0, config$delta)) else character()
    unique_methods <- setdiff(colnames(record$errors), aliases)
    min_eigenvalue <- apply(record$training_eigenvalues, 1, min)
    max_eigenvalue <- apply(record$training_eigenvalues, 1, max)
    condition <- ifelse(min_eigenvalue > 0, max_eigenvalue / min_eigenvalue, Inf)
    finite_gaps <- record$values[, , "robust_gap"]
    finite_gaps <- finite_gaps[is.finite(finite_gaps)]
    metadata[[T]] <- data.frame(scenario = scenario, T = as.integer(T),
      repetitions = config$repetitions, evaluation_T = config$evaluation_T,
      seed = config$seeds[[scenario]], lambda = config$lambda, delta = config$delta,
      alpha = config$alpha, rf = config$rf, periods_per_year = config$periods,
      baseline_methods = length(research_methods), grid_configurations = length(colnames(record$errors)) - length(research_methods),
      unique_allocations_attempted = config$repetitions * length(unique_methods),
      unique_allocations_failed = sum(nzchar(record$errors[, unique_methods, drop = FALSE])),
      auxiliary_fits_attempted = 2L * config$repetitions,
      auxiliary_fits_failed = sum(nzchar(record$isolation_errors)),
      covariance_condition_median = median(condition),
      covariance_condition_p95 = unname(quantile(condition, .95)),
      covariance_condition_max = max(condition),
      covariance_relative_min_eigenvalue = min(min_eigenvalue / max_eigenvalue),
      covariance_below_pd_threshold = sum(min_eigenvalue <= 1e-10 * pmax(max_eigenvalue, .Machine$double.eps)),
      maximum_robust_gradient_gap = if (length(finite_gaps)) max(finite_gaps) else NA_real_,
      R_version = R.version.string, quadprog_version = as.character(packageVersion("quadprog")),
      RNG = "L'Ecuyer-CMRG; independent stream per repetition")
  }
  list(performance = do.call(rbind, summaries), comparisons = do.call(rbind, comparisons),
       concentration = do.call(rbind, concentrations), parameters = do.call(rbind, parameters),
       metadata = do.call(rbind, metadata))
}

write_replicates <- function(records, scenario, path) {
  # Optional compressed raw data for independently recomputing all summaries.
  file <- gzfile(file.path(path, paste0("replicates_", scenario, ".csv.gz")), "wt")
  on.exit(close(file))
  first <- TRUE
  for (T in names(records)) {
    record <- records[[T]]
    for (j in seq_len(dim(record$values)[2])) {
      method <- dimnames(record$values)[[2]][j]
      values <- as.data.frame(record$values[, j, ])
      weights <- as.data.frame(t(record$weights[, j, ]))
      names(weights) <- paste0("weight_", make.names(dimnames(record$weights)[[1]]))
      rows <- cbind(scenario = scenario, T = T, repetition = seq_len(nrow(values)),
                    method = method, error = record$errors[, j], values, weights)
      rows$mean_only_error <- if (method == "Markowitz") record$isolation_errors[, "mean_only_L1"] else ""
      rows$covariance_only_error <- if (method == "Markowitz") record$isolation_errors[, "covariance_only_L1"] else ""
      # Seventeen significant digits round-trip IEEE double values, including
      # last-bit differences that determine the strict win and tie counts.
      doubles <- vapply(rows, is.double, logical(1))
      rows[doubles] <- lapply(rows[doubles], function(x) sprintf("%.17g", x))
      write.table(rows, file, sep = ",", row.names = FALSE, col.names = first, append = !first)
      first <- FALSE
    }
  }
}
