# Zero-net-alpha adjustment

## 1. Financial problem

Reduce pessimism caused by jointly downward adjustments to all expected returns.

## 2. Mathematical formulation

Ceria and Stubbs (2006), Section 4.1, eqs. (10)–(11), impose 1′D(μ−μ̂)=0 on an ellipsoid e′C⁻¹e≤δ², where e=μ−μ̂, D is invertible and a=D′1. Set e=C^(1/2)z; the restriction means z is orthogonal to C^(1/2)a. Projecting C^(1/2)w onto this subspace gives squared norm w′C₀w, with C₀=C−Ca(a′Ca)⁻¹a′C. Thus the worst error is e*=−δC₀w/√(w′C₀w) when the denominator is nonzero, and zero is admissible otherwise. This reproduces their eqs. (12)–(13). D=I balances unweighted return adjustments; D=C⁻¹ gives the inverse-covariance restriction.

## 3. Assumptions

Positive definite original C. The restricted shape is singular; it is a valid covariance-like uncertainty shape. We use the authors’ inner restriction in the lab’s penalized mean–variance objective, as a pedagogical adaptation of their frontier construction.

## 4. Numerical implementation

**R/robust_zero_net_alpha.R**, zero_net_shape() performs the projection and zero_net_robust() solves the restricted counterpart; ellipsoid_worst() provides the worst adjustment.

## 5. Interactive experiment

**Try this:** Switch D and increase radius. Compare projected ellipses, adjustments and allocations.

## 6. Interpretation

The restricted set is contained in the unrestricted set, so the fixed-portfolio worst penalty cannot increase. With D=I, equal weights have zero restricted penalty.

## 7. Limitations

The restriction is an assumption about error structure. Its usefulness depends on the application; realized errors need not satisfy it.

## 8. References

Ceria and Stubbs (2006), [original paper Section 4.1](https://www.researchgate.net/publication/228380747_Incorporating_estimation_errors_into_portfolio_selection_Robust_portfolio_construction). See the [bibliography](../../docs/references.md).

Run from the repository root with `Rscript modules/11_zero_net_alpha/example.R`. See [notation](../../docs/mathematical_notation.md) for shared symbols.
