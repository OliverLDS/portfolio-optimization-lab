# Regenerate publication figures exclusively from the saved CSV summaries.
# Run from the repository root: Rscript experiments/plot_results.R
if (capabilities("cairo")) options(bitmapType = "cairo")
results_dir <- "experiments/results"
figures_dir <- "experiments/figures"
dir.create(figures_dir, recursive = TRUE, showWarnings = FALSE)
read_result <- function(name) read.csv(file.path(results_dir, name), check.names = FALSE)
sample_size <- read_result("sample_size.csv")
comparisons <- read_result("method_comparison.csv")
parameters <- read_result("parameter_sensitivity.csv")
concentrations <- read_result("concentration.csv")
metadata <- read_result("experiment_metadata.csv")
T_values <- sort(unique(sample_size$T))
R <- unique(metadata$repetitions)
stopifnot(length(R) == 1)
palette <- c("1/N" = "#333333", "Markowitz" = "#B64338", "GMV" = "#7B669E",
             "Maximum Sharpe" = "#7A7A7A", "Shrinkage" = "#D08B27",
             "Black-Litterman" = "#27866D", "Box robust" = "#AD6597",
             "Ellipsoid robust" = "#126B9E", "Oracle MV" = "#626E79")
styles <- c("1/N" = 2, "Markowitz" = 1, "GMV" = 3, "Maximum Sharpe" = 4,
            "Shrinkage" = 3, "Black-Litterman" = 1, "Box robust" = 4,
            "Ellipsoid robust" = 1, "Oracle MV" = 2)
main_methods <- c("Markowitz", "1/N", "GMV", "Shrinkage", "Black-Litterman",
                  "Box robust", "Ellipsoid robust", "Oracle MV")
comparison_methods <- c("Markowitz", "1/N", "GMV", "Box robust", "Ellipsoid robust")
subtitle <- sprintf("Synthetic Monte Carlo evidence | %s repetitions per configuration | 240-month evaluation",
                    format(R, big.mark = ","))
start_figure <- function(name, width = 1600, height = 900, layout = c(1, 2),
                         margins = c(5, 5, 3, 1), outer = c(4.5, 0, 3.5, 0)) {
  png(file.path(figures_dir, name), width = width, height = height, res = 160, bg = "white")
  par(mfrow = layout, mar = margins, oma = outer, las = 1,
      cex.axis = .85, cex.lab = .95, cex.main = 1.03, col.axis = "#343434")
}
finish_figure <- function(title, footer = "") {
  mtext(title, side = 3, outer = TRUE, line = 1.6, font = 2, cex = 1.2)
  mtext(subtitle, side = 3, outer = TRUE, line = .25, cex = .78, col = "#555555")
  if (nzchar(footer)) mtext(footer, side = 1, outer = TRUE, line = .2, cex = .75, col = "#555555")
  dev.off()
}
training_axis <- function() {
  axis(1, at = T_values, labels = T_values)
  abline(v = T_values, col = "#ECECEC", lty = 1)
}
plot_series <- function(data, metric, methods, ylab, title, ylim = NULL, legend_position = NULL) {
  d <- data[data$metric == metric & data$method %in% methods, ]
  if (is.null(ylim)) ylim <- range(d$mean, finite = TRUE)
  plot(T_values, rep(NA_real_, length(T_values)), log = "x", xaxt = "n",
       ylim = ylim, xlab = "Training months (log scale)", ylab = ylab, main = title)
  training_axis()
  for (method in methods) {
    subset <- d[d$method == method, ]
    subset <- subset[match(T_values, subset$T), ]
    lines(subset$T, subset$mean, type = "b", pch = 19, lwd = 2,
          col = palette[[method]], lty = styles[[method]], cex = .65)
  }
  if (!is.null(legend_position)) legend(legend_position, methods, col = palette[methods],
      lty = styles[methods], lwd = 2, pch = 19, bty = "o", bg = "white", cex = .68)
}
legend_footer <- function(methods) {
  par(mar = rep(0,4))
  plot.new()
  legend("center", methods, col = palette[methods], lty = styles[methods],
         lwd = 2, pch = 19, ncol = min(4, length(methods)), bty = "n", cex = .75, x.intersp = 1.6)
}

# A. Estimation error and the Markowitz decision consequences.
start_figure("estimation_error.png", height = 900)
d <- sample_size[sample_size$method == "Markowitz", ]
metrics <- c("in_sample_sharpe", "population_sharpe", "realized_sharpe")
labels <- c("Training Sharpe", "Population Sharpe", "Realized Sharpe")
colors <- c(palette[["Markowitz"]], palette[["Ellipsoid robust"]], "#27866D")
s <- d[d$metric %in% metrics, ]
plot(T_values, rep(NA_real_, length(T_values)), log = "x", xaxt = "n",
     ylim = range(s$mean, finite = TRUE), xlab = "Training months (log scale)",
     ylab = "Mean annualized Sharpe", main = "Training optimism")
training_axis()
for (i in seq_along(metrics)) {
  z <- s[s$metric == metrics[i], ]
  lines(z$T, z$mean, type = "b", pch = 19, lwd = 2, lty = i, col = colors[i])
}
legend("topright", labels, col = colors, lty = 1:3, pch = 19, lwd = 2, bty = "n", cex = .8)
metrics <- c("training_oracle_L1", "mean_only_L1", "covariance_only_L1")
labels <- c("Both estimated", "Only means estimated", "Only covariance estimated")
s <- d[d$metric %in% metrics, ]
plot(T_values, rep(NA_real_, length(T_values)), log = "x", xaxt = "n",
     ylim = c(0, max(s$mean)), xlab = "Training months (log scale)",
     ylab = "Mean L1 distance to true MV allocation", main = "Allocation error by input")
training_axis()
for (i in seq_along(metrics)) {
  z <- s[s$metric == metrics[i], ]
  lines(z$T, z$mean, type = "b", pch = 19, lwd = 2, lty = i, col = colors[i])
}
legend("right", labels, col = colors, pch = 19, lty = 1:3, lwd = 2, bty = "o", bg = "white", cex = .8)
finish_figure("Estimated mean-variance optimization", "Gaussian market | fixed risk aversion = 3 | L1 distance ranges from 0 to 2")

# B. Distribution summaries, as quantile boxes with 5th/95th whiskers.
start_figure("sharpe_distributions.png", height = 1000, margins = c(5, 9, 3, 1))
methods <- rev(main_methods)
comparison_limits <- range(unlist(sample_size[sample_size$T == 60 & sample_size$method %in% methods &
  sample_size$metric %in% c("population_sharpe","realized_sharpe"), c("p05","p95")]))
for (metric in c("population_sharpe", "realized_sharpe")) {
  d <- sample_size[sample_size$T == 60 & sample_size$metric == metric, ]
  d <- d[match(methods, d$method), ]
  stats <- t(as.matrix(d[, c("p05", "p25", "median", "p75", "p95")]))
  boxes <- list(stats = stats, n = d$n, conf = matrix(NA_real_, 2, nrow(d)),
                out = numeric(), group = integer(), names = methods)
  bxp(boxes, horizontal = TRUE, outline = FALSE, notch = FALSE, boxfill = palette[methods],
      boxcol = "#444444", medcol = "white", whisklty = 1, cex.axis = .85,
      main = if (metric == "population_sharpe") "Known population" else "Independent evaluation",
      xlab = "Annualized Sharpe ratio", las = 1, ylim = comparison_limits)
  points(d$mean, seq_along(methods), pch = 21, bg = "white", col = "#333333", cex = .75)
  abline(v = 0, lty = 2, col = "#999999")
}
finish_figure("Sharpe-ratio distributions at T = 60", "Gaussian market | boxes = interquartile range; whiskers = 5th/95th percentiles; dots = means")

# C. Paired differences and their Monte Carlo confidence intervals.
start_figure("paired_sharpe_difference.png", height = 1400, layout = c(2, 2),
             margins = c(5, 5.5, 3, 1))
draw_intervals <- function(x, y, low, high, color, pch = 19) {
  segments(x, low, x, high, col = color, lwd = 1.7)
  points(x, y, pch = pch, col = color, cex = .8)
}
for (metric in c("population_sharpe", "realized_sharpe")) {
  selected <- c("Ellipsoid robust", "1/N")
  d <- comparisons[comparisons$scenario == "gaussian" & comparisons$metric == metric &
      comparisons$comparator == "Markowitz" & comparisons$method %in% selected, ]
  plot(seq_along(T_values), rep(NA_real_, length(T_values)), xaxt = "n",
       ylim = range(c(d$ci_low, d$ci_high, 0)), xlab = "Training months",
       ylab = "Paired mean Sharpe difference",
       main = if (metric == "population_sharpe") "Population: versus Markowitz" else "Realized: versus Markowitz")
  axis(1, at = seq_along(T_values), labels = T_values)
  abline(h = 0, lty = 2, col = "#777777")
  for (i in seq_along(selected)) {
    z <- d[d$method == selected[i], ]
    x <- match(z$T, T_values) + c(-.10,.10)[i]
    draw_intervals(x, z$mean, z$ci_low, z$ci_high, palette[[selected[i]]], c(19,17)[i])
  }
  legend("topright", selected, col = palette[selected], pch = c(19,17), bty = "n", cex = .8)
}
scenario_labels <- c(gaussian = "Gaussian", student_t5 = "Student-t (5)",
                     risk_off_shift = "Risk-off shift", bond_drawdown_shift = "Bond drawdown")
for (metric in c("population_sharpe", "realized_sharpe")) {
  d <- comparisons[comparisons$T == 60 & comparisons$metric == metric &
      comparisons$method == "Ellipsoid robust", ]
  plot(seq_along(scenario_labels), rep(NA_real_, length(scenario_labels)), xaxt = "n",
       ylim = range(c(d$ci_low,d$ci_high,0)), xlim=c(.65,4.35), xlab = "", ylab = "Robust minus comparator",
       main = if (metric == "population_sharpe") "Population under stress" else "Realized under stress")
  axis(1, seq_along(scenario_labels), labels = scenario_labels, cex.axis = .72)
  abline(h = 0, lty = 2, col = "#777777")
  for (i in seq_along(c("Markowitz","1/N"))) {
    comparator <- c("Markowitz","1/N")[i]
    z <- d[d$comparator == comparator, ]
    x <- match(z$scenario, names(scenario_labels)) + c(-.10,.10)[i]
    draw_intervals(x, z$mean, z$ci_low, z$ci_high, palette[[comparator]], c(19,17)[i])
  }
  legend("topright", c("vs Markowitz","vs 1/N"), col = palette[c("Markowitz","1/N")],
         pch = c(19,17), bty = "n", cex = .8)
}
finish_figure("Paired Sharpe differences", "Whiskers = 95% pointwise Monte Carlo confidence intervals for the paired mean | stress panels T = 60")

# D. Performance versus estimation window, same draws across methods and T.
start_figure("sample_size_sensitivity.png", height = 950, outer = c(1,0,3.5,0))
layout(matrix(c(1,2,3,3), nrow=2, byrow=TRUE), heights=c(5,1))
limits <- range(sample_size$mean[sample_size$metric %in% c("population_sharpe","realized_sharpe") &
                                  sample_size$method %in% main_methods])
plot_series(sample_size, "population_sharpe", main_methods, "Mean annualized Sharpe",
            "Known population", limits)
plot_series(sample_size, "realized_sharpe", main_methods, "Mean annualized Sharpe",
            "Independent evaluation", limits)
legend_footer(main_methods)
finish_figure("Performance across training sample sizes")

# E. Each heatmap uses a common color scale and the paired nominal comparator
# at the same lambda. Values are descriptive, not hyperparameter selection.
start_figure("parameter_heatmap.png", width = 1920, height = 850, layout = c(1,3),
             margins = c(5, 4, 3, 1), outer = c(4,0,3.5,0))
value <- parameters$population_sharpe_vs_nominal_mean
limit <- max(abs(value), na.rm = TRUE)
colors <- rev(hcl.colors(101, "Blue-Red 3"))
radii <- sort(unique(parameters$delta))
for (lambda in sort(unique(parameters$lambda))) {
  d <- parameters[parameters$lambda == lambda, ]
  M <- matrix(NA_real_, length(radii), length(T_values))
  for (i in seq_len(nrow(d))) M[match(d$delta[i], radii), match(d$T[i], T_values)] <-
    d$population_sharpe_vs_nominal_mean[i]
  image(seq_along(radii), seq_along(T_values), M, col = colors, zlim = c(-limit,limit),
        axes = FALSE, xlab = "Uncertainty radius", ylab = "Training months",
        main = paste("Risk aversion =", lambda))
  axis(1, seq_along(radii), radii)
  axis(2, seq_along(T_values), T_values, las = 1)
  for (i in seq_len(nrow(d))) {
    v <- d$population_sharpe_vs_nominal_mean[i]
    marked <- if (d$population_sharpe_vs_nominal_ci_low[i] > 0 ||
                  d$population_sharpe_vs_nominal_ci_high[i] < 0) "*" else ""
    text(match(d$delta[i],radii), match(d$T[i],T_values),
         sprintf("%+.3f%s", v, marked), cex = .75,
         col = if (abs(v) > .65 * limit) "white" else "#202020")
  }
}
finish_figure("Sensitivity to uncertainty radius and risk aversion",
              "Mean population Sharpe difference vs same-lambda nominal MV | blue = positive, red = negative | * pointwise CI excludes zero")

# F. Concentration and allocation instability are separate empirical outcomes.
start_figure("allocation_concentration.png", height = 1400, layout = c(2,2), outer = c(1,0,3.5,0))
layout(matrix(c(1,2,3,4,5,5), nrow=3, byrow=TRUE), heights=c(5,5,1))
d <- concentrations[concentrations$scenario == "gaussian", ]
plot_series(d, "max_weight", comparison_methods, "Mean largest weight",
            "Maximum asset weight", c(0,1))
plot_series(d, "effective_assets", comparison_methods, "Mean effective asset count",
            "Effective diversification", c(1,5))
plot_series(d, "weight_instability", comparison_methods, "Mean L1 distance",
            "Independent training-pair instability", c(0,2))
plot_series(d, "max_weight_ge_90", comparison_methods, "Empirical probability",
            "At least 90% in one asset", c(0,1))
legend_footer(comparison_methods)
finish_figure("Portfolio concentration and allocation stability")
cat("Generated six synthetic Monte Carlo figures from saved CSVs.\n")
