title <- "12 · Credal sets"
controls <- list(epsilon = slider("Ambiguity ε",0,1,.2,.05), risk = slider("Quadratic utility coefficient",0,10,4,.5), recession = slider("Nominal recession probability",.05,.6,.2,.05))
module_ui <- function(id) experiment_ui(id, "A set of admissible probabilities describes ambiguity about the market distribution. For each allocation, evaluate the worst expected state utility over its vertices.",
  "p = (1 − ε)p₀ + εq; maximize minₚ Eₚ[u(Rw)]", "R/credal_sets.R", controls)
