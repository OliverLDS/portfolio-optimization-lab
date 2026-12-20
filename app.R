library(shiny)
if (capabilities("cairo")) options(bitmapType = "cairo")
source("scripts/load_core.R")
source("modules/shared.R")
directories <- sort(list.dirs("modules", recursive = FALSE, full.names = TRUE))
modules <- lapply(directories, function(directory) {
  environment <- new.env(parent = globalenv())
  sys.source(file.path(directory, "ui.R"), envir = environment)
  sys.source(file.path(directory, "server.R"), envir = environment)
  environment
})
titles <- vapply(modules, function(module) module$title, character(1))
ids <- basename(directories)
ui <- fluidPage(
  tags$head(tags$style(HTML("
    body { background: #f8f9f7; color: #243342; font-family: system-ui, sans-serif; }
    .container-fluid { max-width: 1500px; padding: 24px 32px; }
    h1,h2,h3,h4 { color: #233e51; font-weight: 600; }
    .nav-pills > li.active > a { background: #315d7d; }
    .formula { font-family: Georgia, serif; font-size: 17px; background: #edf1f2; padding: 12px; }
    .source { color: #526271; margin-top: 16px; }
    .tab-content { background: white; padding: 16px 20px; border: 1px solid #dde3e4; }
    .table { font-variant-numeric: tabular-nums; }
    .results-scroll, .plot-scroll { overflow-x: auto; }
    .plot-scroll .shiny-plot-output { min-width: 600px; }
  "))),
  titlePanel("Portfolio Optimization Lab"),
  p("Interactive mathematics of asset allocation using synthetic markets."),
  do.call(navlistPanel, c(list(widths = c(3, 9), id = "module"),
    lapply(seq_along(modules), function(i)
      tabPanel(titles[i], modules[[i]]$module_ui(ids[i]), value = ids[i]))))
)
server <- function(input, output, session) {
  for (i in seq_along(modules)) modules[[i]]$module_server(ids[i])
}
shinyApp(ui, server)
