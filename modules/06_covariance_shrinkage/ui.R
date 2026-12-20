title <- "06 · Covariance shrinkage"
controls <- list(T = slider("Training months", 12, 240, 24, 12), alpha = slider("Shrinkage intensity", 0, 1, .5, .05), target = choice("Target",c("diagonal","constant_correlation"),"diagonal"), seed = slider("Seed",1,100,42,1))
module_ui <- function(id) experiment_ui(id, "Blend an estimated covariance with a structured target. The manually chosen intensity is generic linear shrinkage.",
  "Σshrunk = (1 − α)Σsample + αF", "R/covariance_shrinkage.R", controls, height = "870px")
