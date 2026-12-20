title <- "05 · Estimation error"
controls <- list(T = slider("Training months", 12, 240, 60, 12), repetitions = slider("Repetitions", 10, 150, 60, 10), lambda = slider("Risk aversion", .5, 10, 3, .5), seed = slider("Seed", 1, 100, 42, 1))
module_ui <- function(id) experiment_ui(id, "Sampling noise can make an estimated optimizer select apparently attractive but unstable weights. Repeat the experiment under a known population.",
  "μ̂ = 12 × sample mean; Σ̂ = 12 × sample covariance", "R/estimation_error.R", controls)
