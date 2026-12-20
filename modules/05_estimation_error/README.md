# Estimation error

## 1. Financial problem

Understand why an optimizer can amplify noise in estimated inputs.

## 2. Mathematical formulation

For T independent monthly observations r_t, annual estimated μ̂=12∑r_t/T and Σ̂=12∑(r_t−r̄)(r_t−r̄)′/(T−1), where r̄ is the monthly sample mean. Compare allocations with μ̂ or sampled asset variances/correlations against the population optimizer using ∑|wᵢ−wᵢ,oracle|.

## 3. Assumptions

Gaussian synthetic market and independent samples; risk aversion is fixed within each experiment.

## 4. Numerical implementation

**R/estimation_error.R**, estimation_experiment(), replaces one moment component at a time and records estimated means, allocations, Sharpe ratios and errors.

## 5. Interactive experiment

**Try this:** Reduce T and increase repetitions. Compare boxplots for means, weights, in-sample and evaluation Sharpe.

## 6. Interpretation

Sampling uncertainty can create unstable weights and apparent in-sample advantages. Black dots mark known means and oracle weights. Sensitivity comparisons depend on the experiment.

## 7. Limitations

No universal sensitivity ratio follows from these numerical results; market moments, utility and constraints all matter.

## 8. References

Michaud (1989); Chopra and Ziemba (1993). See the [bibliography](../../docs/references.md).

Run from the repository root with `Rscript modules/05_estimation_error/example.R`. See [notation](../../docs/mathematical_notation.md) for shared symbols.
