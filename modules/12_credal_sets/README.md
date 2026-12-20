# Imprecise probability and credal sets

## 1. Financial problem

Represent ambiguity about the distribution of market states.

## 2. Mathematical formulation

Let p₀ be a nominal three-state probability vector. The contamination credal set consists of p=(1−ε)p₀+εq, where q ranges over the simplex and ε∈[0,1]. Its vertices take q to each unit vector. For state return r_s(w) of portfolio w, lower and upper expectation are min_p p′r(w) and max_p p′r(w). Worst expected utility is min_p ∑p_s[u(r_s(w))], with u(r)=r−γr² and γ≥0. Maximize this value on a two-asset allocation grid.

## 3. Assumptions

The illustrative finite single-period market has equity/bond returns of (−18%, 2.5%) in recession, (6%, 3.5%) in normal conditions and (22%, 4.5%) in a boom. The nominal probabilities are (0.2, 0.5, 0.3) by default. The probability set is convex and weights are long-only. Linear functions of probabilities attain extrema at vertices. The quadratic utility can be nonmonotone at high returns or γ.

## 4. Numerical implementation

**R/credal_sets.R**, credal_vertices(), lower_upper_expectation() and credal_portfolio() evaluate extreme distributions exactly and approximate the outer allocation to a 0.001 grid.

## 5. Interactive experiment

**Try this:** Move ε from zero to one and vary recession probability and utility coefficient. Observe the simplex and expectation bounds.

## 6. Interpretation

At ε=0 the model has one probability distribution; at ε=1 it allows any distribution. This changes probabilities themselves, affecting all distributional functionals.

## 7. Limitations

The small state space is a teaching example; real outcome distributions are richer. Grid optimization has finite resolution.

## 8. References

Walley (2000). See the [bibliography](../../docs/references.md).

Run from the repository root with `Rscript modules/12_credal_sets/example.R`. See [notation](../../docs/mathematical_notation.md) for shared symbols.
