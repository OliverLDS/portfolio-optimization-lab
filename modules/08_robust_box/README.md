# Box robust optimization

## 1. Financial problem

Protect against errors in individually bounded mean estimates.

## 2. Mathematical formulation

Let μ=μ̂+e, with |eᵢ|≤bᵢ and bᵢ≥0. For fixed w the minimum μ′w is μ̂′w−∑bᵢ|wᵢ|, attained at eᵢ=−bᵢsign(wᵢ). With w≥0 this equals (μ̂−b)′w, so use mean–variance with adjusted means.

## 3. Assumptions

Independent interval bounds as a deterministic uncertainty set; optimizer is long-only. The inner worst-case formula also supports shorts.

## 4. Numerical implementation

**R/robust_box.R**, box_worst_return(), evaluates the support penalty; box_robust() optimizes adjusted mean using the classical QP.

## 5. Interactive experiment

**Try this:** Increase the bound multiplier or decrease training months. Inspect the rectangle and allocations.

## 6. Interpretation

Every long exposure can experience its adverse bound simultaneously. A uniform bound shifts all fully invested portfolios equally; heterogeneous bounds can change allocation.

## 7. Limitations

Independent coordinate bounds can describe joint scenarios with low statistical plausibility. Radius choice is subjective.

## 8. References

Goldfarb and Iyengar (2003) for robust uncertainty structures. See the [bibliography](../../docs/references.md).

Run from the repository root with `Rscript modules/08_robust_box/example.R`. See [notation](../../docs/mathematical_notation.md) for shared symbols.
