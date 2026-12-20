# Second-order cone programming

## 1. Financial problem

Express the ellipsoid robust objective using linear objective and cone constraints.

## 2. Mathematical formulation

Use factors B′B=C and R′R=Σ. Introduce t≥||Bw|| and s≥w′Σw. The latter is equivalent to ||(2Rw,s−1)||≤s+1 by squaring both sides. Maximize μ̂′w−δt−λs over these two cones and the simplex. t bounds the norm penalty and s bounds variance. Since λ>0 and δ≥0, epigraph equality is optimal (t can be slack at δ=0).

## 3. Assumptions

Convex cone constraints, semidefinite C, positive definite Σ. Full investment and long-only weights.

## 4. Numerical implementation

**R/robust_socp.R**, conic_comparison(), evaluates equivalent formulations and cone residuals at the scalar/QP optimum from ellipsoid_robust(). Optional solve_socp() sends actual cone matrices to ECOSolveR. The [independent hosted validation](../../docs/hosted_validation.md) checked actual conic solutions against general and independent numerical references.

## 5. Interactive experiment

**Try this:** Move the point through the cone cross-section. Change δ or T and compare the three objective values and residuals.

## 6. Interpretation

The epigraph is an equivalent mathematical formulation. The primary numerical algorithm is convex scalar search and quadratic programming. ECOS uses the conic formulation explicitly.

## 7. Limitations

The objective match from conic_comparison() checks equivalence at one solved point. An independent optimizer comparison requires ECOSolveR, which is optional.

## 8. References

Goldfarb and Iyengar (2003); El Ghaoui, Oks and Oustry (2003). See the [bibliography](../../docs/references.md).

Run from the repository root with `Rscript modules/10_socp/example.R`. See [notation](../../docs/mathematical_notation.md) for shared symbols.
