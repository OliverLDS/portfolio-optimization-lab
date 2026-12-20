# Global minimum variance

## 1. Financial problem

Find the lowest-variance fully invested allocation.

## 2. Mathematical formulation

Minimize w′Σw subject to 1′w=1, optionally w≥0. For a positive definite Σ the equality-only solution is w=Σ⁻¹1/(1′Σ⁻¹1). The vector 1 has N entries.

## 3. Assumptions

Positive definite covariance for the analytical and quadratic-program implementations.

## 4. Numerical implementation

**R/minimum_variance.R**, minimum_variance(), either solves the linear system or uses portfolio_qp(2Σ,0).

## 5. Interactive experiment

**Try this:** Increase Treasury volatility and move the correlation slider. Observe the heatmap and minimum-risk point.

## 6. Interpretation

Expected returns do not enter the objective. A low-volatility asset can still receive a small weight if its covariance with other assets is high.

## 7. Limitations

Sampling error in covariance still changes the result. A singular covariance can have multiple minimum-risk allocations; this solver requires an explicit ridge or another method.

## 8. References

Markowitz (1952). See the [bibliography](../../docs/references.md).

Run from the repository root with `Rscript modules/03_minimum_variance/example.R`. See [notation](../../docs/mathematical_notation.md) for shared symbols.
