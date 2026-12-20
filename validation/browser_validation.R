# Run a real Shiny server and headless Chrome, exercising the live DOM.
# Requires the optional shinytest2 package and a Chrome/Chromium installation.
source("modules/shared.R")

validate_browser <- function() {
  stopifnot(requireNamespace("shinytest2", quietly = TRUE))
  driver <- shinytest2::AppDriver$new(
    app_dir = normalizePath("."), name = "portfolio-browser-validation",
    width = 1440, height = 1100, load_timeout = 120000, timeout = 120000
  )
  on.exit(driver$stop())
  directories <- sort(list.dirs("modules", recursive = FALSE, full.names = TRUE))
  evidence <- data.frame()
  output_file <- "validation/results/browser_validation.csv"

  read_controls <- function(directory) {
    definition <- new.env(parent = globalenv())
    sys.source(file.path(directory, "ui.R"), envir = definition)
    definition$controls
  }

  # Inspect the rendered controls and the values acknowledged by the Shiny server.
  assert_input <- function(id, spec, expected) {
    input_value <- driver$get_value(input = id)
    dom_value <- driver$get_js(sprintf(
      "(() => {const e=document.getElementById('%s'); return e.type==='checkbox'? e.checked:e.value;})()", id
    ))
    if (spec$type == "slider") dom_value <- as.numeric(dom_value)
    stopifnot(isTRUE(all.equal(input_value, expected, check.attributes = FALSE)),
              isTRUE(all.equal(dom_value, expected, check.attributes = FALSE)))
  }

  snapshot_script <- function(id) sprintf(
    "JSON.stringify([document.getElementById('%s-results').textContent,document.getElementById('%s-interpretation').textContent])",
    id, id)

  # Check the actual visible image, table, interpretation and error state.
  assert_outputs <- function(id) {
    driver$wait_for_idle()
    driver$wait_for_js(sprintf(
      paste0("(() => {const p=document.getElementById('%s-plot'),",
             "t=document.getElementById('%s-results'),",
             "s=document.getElementById('%s-interpretation');",
             "const img=p && p.querySelector('img');",
             "return Boolean(p && t && s && p.getBoundingClientRect().width>0 &&",
             " img && img.complete && img.naturalWidth>0 &&",
             " t.querySelector('tbody tr') && s.textContent.trim().length>0 &&",
             " ![p,t,s].some(e=>e.classList.contains('shiny-output-error')));})()"),
      id, id, id))
    driver$get_js(snapshot_script(id))
  }

  for (directory in directories) {
    id <- basename(directory)
    cat("Checking browser navigation, controls and reset:", id, "\n")
    started <- proc.time()[["elapsed"]]
    controls <- read_controls(directory)
    if (!identical(driver$get_value(input = "module"), id))
      driver$click(selector = sprintf("a[data-value='%s']", id))
    driver$wait_for_idle()
    stopifnot(identical(driver$get_value(input = "module"), id))
    baseline <- assert_outputs(id)
    cat("  Default outputs rendered\n")
    for (name in names(controls))
      assert_input(paste0(id, "-", name), controls[[name]], controls[[name]]$value)
    if (id == "10_socp" && requireNamespace("ECOSolveR", quietly = TRUE))
      stopifnot(grepl("ECOS", baseline, fixed = TRUE))

    # Change one control of each available type, through the browser's
    # actual Shiny input bindings. Then click the real reset button.
    types <- vapply(controls, function(spec) spec$type, character(1))
    selected <- names(controls)[!duplicated(types)]
    alternatives <- lapply(controls[selected], function(spec) switch(spec$type,
      slider = if (spec$value == spec$min) spec$max else spec$min,
      choice = setdiff(spec$choices, spec$value)[1],
      toggle = !spec$value))
    names(alternatives) <- paste0(id, "-", selected)
    driver$run_js(sprintf("window.portfolioBefore = %s;", snapshot_script(id)))
    do.call(driver$set_inputs, c(alternatives, list(wait_ = TRUE)))
    # wait_for_idle can return before a debounced input triggers a server
    # recalculation. Require the live output to update as well.
    driver$wait_for_js(sprintf("(%s) !== window.portfolioBefore", snapshot_script(id)))
    changed <- assert_outputs(id)
    for (name in selected)
      assert_input(paste0(id, "-", name), controls[[name]], alternatives[[paste0(id, "-", name)]])
    stopifnot(!identical(baseline, changed))
    cat("  Changed controls acknowledged and new outputs rendered\n")

    # HTML id values beginning with a digit are valid but require CSS
    # escaping. Click the real button by DOM id to avoid selector ambiguity.
    driver$run_js(sprintf("document.getElementById('%s-reset').click();", id))
    driver$wait_for_js(sprintf("(%s) === window.portfolioBefore", snapshot_script(id)))
    restored <- assert_outputs(id)
    for (name in names(controls))
      assert_input(paste0(id, "-", name), controls[[name]], controls[[name]]$value)
    stopifnot(identical(baseline, restored))
    cat("  Reset restored controls and original outputs\n")

    evidence <- rbind(evidence, data.frame(module = id,
      changed_controls = paste(selected, collapse = ";"),
      navigation = TRUE, default_outputs = TRUE, changed_outputs = TRUE,
      reset_outputs = TRUE, reset_controls = TRUE,
      elapsed_seconds = proc.time()[["elapsed"]] - started))
    write.csv(evidence, output_file, row.names = FALSE)
    cat("PASS:", id, "\n")
  }
  stopifnot(nrow(evidence) == 13L)
  # Return to the first module after visiting the rest.
  first <- basename(directories[1])
  driver$click(selector = sprintf("a[data-value='%s']", first))
  assert_outputs(first)
  stopifnot(identical(driver$get_value(input = "module"), first))
  cat("Browser validation passed for all", nrow(evidence), "modules.\n")
  print(driver$get_js("navigator.userAgent"))
}

validate_browser()
