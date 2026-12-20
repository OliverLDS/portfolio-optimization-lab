# Pre-specified design. These settings are fixed before the full simulation.
experiment_config <- function(repetitions = 1000L) {
  stopifnot(repetitions >= 2, repetitions %% 2 == 0)
  list(training_sizes = c(24L, 36L, 60L, 120L, 240L),
       repetitions = as.integer(repetitions), evaluation_T = 240L,
       lambda = 3, delta = 1, alpha = .5, rf = .02, periods = 12L,
       parameter_grid = expand.grid(lambda = c(1, 3, 5),
                                    delta = c(0, .5, 1, 2, 3, 4)),
       seeds = c(gaussian = 20261220L, student_t5 = 20261221L,
                 risk_off_shift = 20261222L, bond_drawdown_shift = 20261223L))
}

stress_market <- function(market, mu, volatility, correlation_target) {
  # A 50% blend of two positive definite correlation matrices is PD.
  N <- length(mu)
  target <- matrix(correlation_target, N, N)
  diag(target) <- 1
  correlation <- (market$correlation + target) / 2
  covariance <- outer(volatility, volatility) * correlation
  dimnames(covariance) <- dimnames(market$covariance)
  validate_covariance(covariance, positive_definite = TRUE)
  list(mu = setNames(mu, market$assets), covariance = covariance,
       volatility = setNames(volatility, market$assets),
       correlation = correlation, assets = market$assets)
}

experiment_scenarios <- function() {
  base <- synthetic_market()
  risk_off <- stress_market(base, c(-.04, -.06, -.09, .06, .015),
                            c(.24, .27, .35, .07, .13), .65)
  bond_drawdown <- stress_market(base, c(.12, .11, .14, -.015, .005),
                                  c(.17, .20, .25, .10, .14), .55)
  list(gaussian = list(train = base, evaluation = base, distribution = "normal"),
       student_t5 = list(train = base, evaluation = base, distribution = "student_t", df = 5),
       risk_off_shift = list(train = base, evaluation = risk_off, distribution = "normal"),
       bond_drawdown_shift = list(train = base, evaluation = bond_drawdown, distribution = "normal"))
}
