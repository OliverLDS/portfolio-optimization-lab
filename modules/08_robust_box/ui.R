title <- "08 · Box uncertainty"
controls <- list(delta = slider("Bound multiplier",0,4,1,.1), T = slider("Training months",12,240,60,12), lambda = slider("Risk aversion",.5,10,3,.5))
module_ui <- function(id) experiment_ui(id, "An adversary can independently lower the return forecast for each long holding. A short position instead faces an upward adjustment.",
  "min μ′w = μ̂′w − ∑ bᵢ|wᵢ|", "R/robust_box.R", controls)
