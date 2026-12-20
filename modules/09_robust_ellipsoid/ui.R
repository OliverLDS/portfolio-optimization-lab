title <- "09 · Ellipsoid uncertainty"
controls <- list(T = slider("Training months",12,240,60,12), delta = slider("Radius",0,4,1.5,.1), lambda = slider("Risk aversion",.5,10,3,.5))
module_ui <- function(id) experiment_ui(id, "An ellipsoid couples forecast errors through a covariance shape. At monthly sampling frequency the annualized mean uncertainty shape is 12Σ/T.",
  "max μ̂′w − λw′Σw − δ√(w′Cw), C = 12Σ/T", "R/robust_ellipsoid.R", controls)
