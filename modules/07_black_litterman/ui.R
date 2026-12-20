title <- "07 · Black–Litterman"
controls <- list(view = choice("Investor view",c("Absolute US equities","US minus international"),"US minus international"), Q = slider("View return (%)",-10,20,4,.5), uncertainty = slider("View standard deviation (%)",.1,15,3,.1), tau = slider("τ",.01,.5,.05,.01))
module_ui <- function(id) experiment_ui(id, "Start from an illustrative market allocation, then update expected returns with absolute or relative views. A smaller view standard deviation means greater confidence.",
  "μpost = π + τΣP′(PτΣP′ + Ω)⁻¹(Q − Pπ)", "R/black_litterman.R", controls)
