# Markowitz mean–variance

## 1. Financial problem

Choose an efficient allocation by balancing expected return and variance.

## 2. Mathematical formulation

Maximize μ′w − λw′Σw, with 1′w=1 and optionally w≥0. λ>0 is risk aversion, 1 is a vector of ones, μ is the expected total-return vector and Σ is the covariance. The equality-only first-order condition gives w=Σ⁻¹(μ−η1)/(2λ), where η=(1′Σ⁻¹μ−2λ)/(1′Σ⁻¹1). The frontier minimizes variance at each target return.

## 3. Assumptions

Positive definite covariance, fixed moments, quadratic mean–variance preference. The plot shows the frontier from GMV to maximum single-asset mean; short-enabled frontiers may extend farther.

## 4. Numerical implementation

**R/mean_variance.R**, mean_variance() uses the analytical equation or portfolio_qp() with D=2λΣ and d=μ. efficient_frontier() uses equality-constrained targets.

## 5. Interactive experiment

**Try this:** Increase λ, adjust correlations, or allow shorts. Inspect the feasible long-only cloud, curve of constant utility and allocation.

## 6. Interpretation

The optimal allocation is where the chosen risk preference reaches the attainable frontier; an active inequality may set an asset weight to exactly zero.

## 7. Limitations

Estimated μ and Σ can be unreliable. Unbounded short positions may generate large exposures. The plotted long-only cloud is illustrative sampling.

## 8. References

Markowitz (1952). See the [bibliography](../../docs/references.md).

Run from the repository root with `Rscript modules/02_mean_variance/example.R`. See [notation](../../docs/mathematical_notation.md) for shared symbols.
