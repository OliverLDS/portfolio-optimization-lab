# Generate reproducible figures used in the README from the app's plotting code.
source("app.R")
dir.create("docs/figures", showWarnings = FALSE)
selected <- c(mean_variance = 2, ellipsoid = 9, simulation = 13)
for (name in names(selected)) {
  module <- modules[[selected[[name]]]]
  parameters <- lapply(module$controls, function(spec) spec$value)
  result <- module$compute(parameters)
  png(file.path("docs/figures", paste0(name, ".png")), width = 1200,
      height = if (name == "simulation") 1200 else 850, res = 130)
  module$draw(result)
  dev.off()
}
