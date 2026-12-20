# Covariance shrinkage

## 1. Financial problem

Stabilize a noisy covariance estimate by blending it with a structured target.

## 2. Mathematical formulation

Σshrunk=(1−α)Σsample+αF, where α∈[0,1] and F is a target. The diagonal target retains asset variances; the constant-correlation target sets off-diagonals to σᵢσⱼρ̄, where ρ̄ is the mean of off-diagonal sample correlations.

## 3. Assumptions

Positive variances for the correlation target; admissible sample covariance. User-selected α is generic linear shrinkage.

## 4. Numerical implementation

**R/covariance_shrinkage.R**, shrink_covariance() and shrinkage_target(), implement the formula. covariance_condition() divides the largest eigenvalue by the smallest (infinite for singular matrices).

## 5. Interactive experiment

**Try this:** Set α=0, then 1; switch targets and vary training length. Compare spectra and GMV weights.

## 6. Interpretation

Shrinkage trades structure-induced bias for reduced estimation variance; the condition number and allocation change with α.

## 7. Limitations

There is no automatic claim of improved performance. Shrinkage addresses covariance estimation error; expected return errors affect other objectives separately.

## 8. References

Ledoit and Wolf (2004). The lab does not implement their formal estimated intensity. See the [bibliography](../../docs/references.md).

Run from the repository root with `Rscript modules/06_covariance_shrinkage/example.R`. See [notation](../../docs/mathematical_notation.md) for shared symbols.
