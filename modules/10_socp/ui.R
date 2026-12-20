title <- "10 · Second-order cones"
controls <- list(delta = slider("Radius",0,4,1.5,.1), T = slider("Training months",12,240,60,12), height = slider("Cone height t",0,2,1,.1), x = slider("Cone coordinate x",-2,2,.7,.1))
module_ui <- function(id) experiment_ui(id, "Compare the original worst-case objective, its closed-form counterpart, and the conic epigraph at a numerically optimized portfolio. Optional ECOS provides an independent conic solve.",
  "||Bw|| ≤ t; ||(2Rw, s − 1)|| ≤ s + 1; maximize μ′w − δt − λs", "R/robust_socp.R; R/robust_ellipsoid.R", controls)
