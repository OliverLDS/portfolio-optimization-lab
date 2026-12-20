title <- "13 · Comparative simulation"
controls <- list(T = slider("Training months",12,240,60,12), repetitions = slider("Repetitions",10,100,30,10), seed = slider("Seed",1,100,42,1), delta = slider("Radius",0,3,1,.25), alpha = slider("Shrinkage intensity",0,1,.5,.1))
module_ui <- function(id) experiment_ui(id, "Compare repeated independent experiments under a known population. Oracle portfolios use true population moments; all estimated strategies use the same training sample.",
  "Sharpe = (μ′w − rf)/σp; concentration = ∑wᵢ²", "R/simulation.R; R/portfolio_metrics.R", controls, height = "1050px")
