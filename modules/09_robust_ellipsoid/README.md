# Ellipsoidal robust optimization

## 1. Financial problem

Allow correlated errors in expected returns.

## 2. Mathematical formulation

Let μ=μ̂+Lz, where LL′=C is the mean uncertainty shape and ||z||₂≤δ. Then w′Lz≥−δ||L′w||₂ by Cauchy–Schwarz, with equality for z opposite L′w. Worst return is μ̂′w−δ√(w′Cw). For T iid observations with covariance S at the sampling frequency, C=S/T, so the penalty is δ√(w′Sw)/√T. With annualized covariance Σ and p=12 monthly periods, C=pΣ/T. Maximize the worst return minus λw′Σw.

## 3. Assumptions

Gaussian confidence calibration: known S gives δ=√χ²_N(γ); estimated S gives δ=√[N(T−1)/(T−N) F_(N,T−N)(γ)] for coverage γ and T>N. The radius control can be set independently of confidence.

## 4. Numerical implementation

**R/robust_ellipsoid.R**, mean_uncertainty_shape(), confidence_radius(), ellipsoid_worst() and ellipsoid_robust(). The solver minimizes the convex scalar epigraph identity with QP and reports a dual optimality gap.

## 5. Interactive experiment

**Try this:** Change δ and T to see the penalty and portfolio weights. The ellipse depicts a two-asset marginal projection and uses a fixed direction for clarity.

## 6. Interpretation

For a fixed portfolio the penalty increases linearly with δ and falls with √T. Reoptimization may change the portfolio, including corner solutions.

## 7. Limitations

The uncertainty set assumes a shape representative of estimation error. Robust allocation does not guarantee diversification or superior performance. See the [frequency derivation](../../docs/methodology.md).

## 8. References

Goldfarb and Iyengar (2003); Ceria and Stubbs (2006). See the [bibliography](../../docs/references.md).

Run from the repository root with `Rscript modules/09_robust_ellipsoid/example.R`. See [notation](../../docs/mathematical_notation.md) for shared symbols.
