title <- "11 · Zero-net-alpha"
controls <- list(delta = slider("Radius",0,4,1.5,.1), T = slider("Training months",12,240,60,12), restriction = choice("D matrix",c("Identity","Inverse covariance"),"Identity"))
module_ui <- function(id) experiment_ui(id, "Ceria and Stubbs restrict admissible return errors to balance adjustments across assets. Compare unrestricted and restricted uncertainty with the same risk penalty.",
  "C₀ = C − Ca(a′Ca)⁻¹a′C; a = D′1", "R/robust_zero_net_alpha.R", controls)
