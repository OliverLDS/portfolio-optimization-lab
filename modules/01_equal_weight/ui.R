title <- "01 · Equal weight"
controls <- list(N = slider("Number of assets", 2, 5, 5, 1), T = slider("Training months", 12, 240, 60, 12), seed = slider("Seed", 1, 100, 42, 1))
module_ui <- function(id) experiment_ui(id, "The 1/N rule avoids estimating optimization inputs. Compare its population performance with a portfolio optimized using noisy estimates.",
  "wᵢ = 1/N", "R/equal_weight.R; R/mean_variance.R", controls)
