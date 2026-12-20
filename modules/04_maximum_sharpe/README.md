# Maximum Sharpe ratio

## 1. Financial problem

Find the risky-only allocation that maximizes excess return per unit of risk.

## 2. Mathematical formulation

Maximize (μ′w−rf)/√(w′Σw), with 1′w=1 and w≥0. rf is the annual arithmetic risk-free rate. For positive excess opportunities let x=w/(μ′w−rf); minimize x′Σx with (μ−rf1)′x=1 and x≥0, then w=x/(1′x). With unrestricted shorts and positive normalization, w ∝ Σ⁻¹(μ−rf1). The capital allocation line has intercept rf and slope equal to risky Sharpe.

## 3. Assumptions

Positive definite covariance and same-frequency total returns and risk-free rate. The capital allocation line assumes borrowing/lending at rf when scaled beyond the risky-only portfolio.

## 4. Numerical implementation

**R/maximum_sharpe.R**, maximum_sharpe(), uses the homogeneous transformation and QP or the equality-only tangency formula. All-nonpositive excess returns are handled by the best single risky asset.

## 5. Interactive experiment

**Try this:** Change rf from 2% toward 10%. Compare the allocation and the line slope with fixed-λ MV.

## 6. Interpretation

Tangency uses the ratio, whereas a fixed mean–variance objective uses its given λ. Moving rf shifts the preferred risky portfolio.

## 7. Limitations

If no risky asset has positive excess return, cash dominates risky holdings in mean–variance terms and the displayed line is only the risky-portfolio mixing line. The unrestricted formula requires positive normalization.

## 8. References

Markowitz (1952), as the foundation for the mean–variance frontier. See the [bibliography](../../docs/references.md).

Run from the repository root with `Rscript modules/04_maximum_sharpe/example.R`. See [notation](../../docs/mathematical_notation.md) for shared symbols.
