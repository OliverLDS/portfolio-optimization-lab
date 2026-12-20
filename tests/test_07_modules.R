# Exercise default Shiny module inputs and actual plot/table renderers.
app <- new.env(parent = globalenv())
sys.source("app.R", envir = app)
stopifnot(length(app$modules) == 13)
for (i in seq_along(app$modules)) {
  module <- app$modules[[i]]
  parameters <- lapply(module$controls, function(spec) spec$value)
  cat("  ", app$titles[i], "\n")
  shiny::testServer(module$module_server, {
    do.call(session$setInputs, parameters)
    stopifnot(is.list(result()), is.character(output$interpretation),
              is.list(output$plot), length(output$results) > 0)
    # Change the first parameter then check that the experiment recomputes.
    name <- names(parameters)[1]
    spec <- module$controls[[name]]
    if (spec$type == "slider") {
      do.call(session$setInputs, setNames(list(spec$min), name))
      stopifnot(is.list(result()))
    }
  })
}
# Verify the unified server wires the namespaced module IDs.
shiny::testServer(app$server, {
  session$setInputs("01_equal_weight-N" = 3, "01_equal_weight-T" = 60,
                    "01_equal_weight-seed" = 42)
  stopifnot(grepl("3 assets", output[["01_equal_weight-interpretation"]]))
})
