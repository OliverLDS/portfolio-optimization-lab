# Presentation helpers only; computational methods are in R/.
lab_colors <- c("#315d7d", "#c47b43", "#597d68", "#9e5361", "#8177a7")
slider <- function(label, min, max, value, step) list(type = "slider", label = label,
  min = min, max = max, value = value, step = step)
choice <- function(label, choices, value) list(type = "choice", label = label,
  choices = choices, value = value)
toggle <- function(label, value = TRUE) list(type = "toggle", label = label, value = value)

experiment_ui <- function(id, introduction, formula, implementation, controls, height = "620px") {
  ns <- shiny::NS(id)
  fields <- lapply(names(controls), function(name) {
    spec <- controls[[name]]
    switch(spec$type,
      slider = shiny::sliderInput(ns(name), spec$label, spec$min, spec$max, spec$value, spec$step),
      choice = shiny::selectInput(ns(name), spec$label, spec$choices, spec$value),
      toggle = shiny::checkboxInput(ns(name), spec$label, spec$value))
  })
  shiny::tagList(
    shiny::p(introduction), shiny::p(class = "formula", formula),
    shiny::fluidRow(
      shiny::column(3, fields, shiny::actionButton(ns("reset"), "Reset experiment")),
      shiny::column(9, shiny::div(class = "plot-scroll", shiny::plotOutput(ns("plot"), height = height)),
                    shiny::h4("Numerical results"), shiny::div(class = "results-scroll", shiny::tableOutput(ns("results"))),
                    shiny::h4("Interpretation"), shiny::textOutput(ns("interpretation")),
                    shiny::p(class = "source", "Implementation: ", shiny::code(implementation)))))
}

experiment_server <- function(id, controls, compute, draw, interpret, height = 620) {
  shiny::moduleServer(id, function(input, output, session) {
    shiny::observeEvent(input$reset, {
      for (name in names(controls)) {
        spec <- controls[[name]]
        switch(spec$type,
          slider = shiny::updateSliderInput(session, name, value = spec$value),
          choice = shiny::updateSelectInput(session, name, selected = spec$value),
          toggle = shiny::updateCheckboxInput(session, name, value = spec$value))
      }
    }, ignoreInit = TRUE)
    result <- shiny::reactive({
      # FALSE is a valid checkbox value; req(FALSE) would suspend computation.
      values <- setNames(lapply(names(controls), function(name) {
        value <- input[[name]]
        shiny::req(!is.null(value))
        value
      }), names(controls))
      compute(values)
    })
    output$plot <- shiny::renderPlot(draw(result()), res = 95, height = height)
    output$results <- shiny::renderTable(result()$table, rownames = TRUE, digits = 4)
    output$interpretation <- shiny::renderText(interpret(result()))
    result
  })
}

# A deterministic experiment changes correlations by blending toward identity
# or toward a common positive-correlation structure.
modified_market <- function(correlation = 0, treasury_volatility = 1) {
  market <- synthetic_market()
  target <- if (correlation < 0) diag(5) else matrix(.8, 5, 5) + diag(.2, 5)
  market$correlation <- (1 - abs(correlation)) * market$correlation + abs(correlation) * target
  market$volatility[4] <- market$volatility[4] * treasury_volatility
  market$covariance <- outer(market$volatility, market$volatility) * market$correlation
  market
}

allocation_plot <- function(weights, assets, title = "Allocation") {
  if (is.vector(weights)) weights <- matrix(weights, ncol = 1)
  assets <- sub("Emerging-market equities", "Emerging eq.", assets, fixed = TRUE)
  assets <- sub("International equities", "International eq.", assets, fixed = TRUE)
  colors <- if (ncol(weights) > 1) lab_colors[seq_len(ncol(weights))] else lab_colors[seq_len(nrow(weights))]
  barplot(t(weights), beside = TRUE, names.arg = assets, las = 2, col = colors,
          ylab = "Weight", main = title, cex.names = .72)
  abline(h = 0, col = "grey60")
  if (ncol(weights) > 1) legend("topright", legend = colnames(weights),
      fill = lab_colors[seq_len(ncol(weights))], cex = .75, bty = "n")
}

matrix_plot <- function(mat, title, limits = range(mat)) {
  if (diff(limits) == 0) limits <- limits + c(-1, 1) * 1e-6
  N <- nrow(mat)
  image(seq_len(N), seq_len(N), t(mat[N:1, , drop = FALSE]), axes = FALSE,
        col = hcl.colors(30, "Blue-Red 3", alpha = .6), zlim = limits, xlab = "", ylab = "", main = title)
  axis(1, seq_len(N), labels = seq_len(N))
  axis(2, seq_len(N), labels = rev(seq_len(N)), las = 1)
  for (i in seq_len(N)) for (j in seq_len(N))
    text(j, N + 1 - i, sprintf("%.3f", mat[i,j]), cex = .7)
}

frontier_plot <- function(m, w, label, lambda = NULL, rf = NULL, long_only = TRUE) {
  frontier <- efficient_frontier(m$mu, m$covariance, long_only)
  set.seed(17)
  cloud <- matrix(rexp(1000 * length(m$mu)), 1000)
  cloud <- cloud / rowSums(cloud)
  points_risk <- sqrt(rowSums((cloud %*% m$covariance)*cloud))
  points_return <- drop(cloud %*% m$mu)
  metric <- portfolio_metrics(w, m$mu, m$covariance)
  plot(points_risk, points_return, pch = 16, cex = .45, col = "#b9c7ce",
       xlab = "Annual volatility", ylab = "Annual expected return",
       xlim = range(c(points_risk, frontier$volatility, metric["volatility"], if (!is.null(rf)) 0)),
       ylim = range(c(points_return, frontier$return, metric["return"], rf)),
       main = "Risk-return opportunity set")
  lines(frontier$volatility, frontier$return, lwd = 2, col = lab_colors[1])
  if (!is.null(lambda)) {
    utility <- metric["return"] - lambda * metric["variance"]
    curve(utility + lambda*x^2, add = TRUE, lty = 2, col = lab_colors[2])
  }
  if (!is.null(rf)) abline(rf, (metric["return"] - rf)/metric["volatility"], lty = 2,
                           col = lab_colors[2])
  points(metric["volatility"], metric["return"], pch = 19, col = lab_colors[4], cex = 1.5)
  legend("bottomright", legend = c("Efficient frontier", label), col = lab_colors[c(1,4)],
         lty = c(1, NA), pch = c(NA,19), bty = "n", cex = .8)
}

metrics_table <- function(weights, market, rf = .02) {
  t(vapply(weights, portfolio_metrics, numeric(7), mu = market$mu,
           covariance = market$covariance, rf = rf))
}

ellipse_points <- function(mu, shape, delta) {
  angle <- seq(0, 2*pi, length.out = 181)
  e <- eigen(shape, symmetric = TRUE)
  t(mu + delta * e$vectors %*% diag(sqrt(pmax(e$values, 0)), length(mu)) %*%
      rbind(cos(angle), sin(angle)))
}
