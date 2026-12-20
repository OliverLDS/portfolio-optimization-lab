# Comparative Monte Carlo simulation

## 1. Financial problem

Compare construction methods under repeated independent draws from the synthetic population.

## 2. Mathematical formulation

For each repetition fit w using T training observations. Population metrics use true μ and Σ; out-of-sample metrics use moments computed from independent evaluation observations. Sharpe=(μ′w−rf)/√(w′Σw), concentration=∑wᵢ², maximum weight=maxᵢwᵢ, effective count=1/concentration. Instability=∑|wᵢ^(j)−wᵢ^(j−1)| across independent repetitions j. Estimation errors are ||μ̂−μ||₂ and ||Σ̂−Σ||_F (Frobenius norm).

## 3. Assumptions

Independent Gaussian observations and a constant portfolio per draw, no transaction-cost or chronological rebalancing model. Population oracles are infeasible in practice. Shared samples provide paired comparisons.

## 4. Numerical implementation

**R/simulation.R**, comparative_simulation() fits eight strategies and three oracle benchmarks. allocation_methods() documents the fixed Black–Litterman prior/view choices and robust bounds.

## 5. Interactive experiment

**Try this:** Alter T, seed, repetitions, shrinkage intensity and uncertainty radius. Compare realized Sharpe distributions and sample-size sensitivity.

## 6. Interpretation

Estimated in-sample performance can be optimistic. Population performance isolates decision quality from evaluation noise. Rankings can change as the population or estimation window changes.

## 7. Limitations

Turnover and trading costs require chronological rebalancing; the reported instability is a measure of sampling variability. The synthetic market omits regime shifts, fat tails and transaction frictions.

## 8. References

DeMiguel, Garlappi and Uppal (2009); Michaud (1989); Goldfarb and Iyengar (2003). See the [bibliography](../../docs/references.md).

Run from the repository root with `Rscript modules/13_comparative_simulation/example.R`. See [notation](../../docs/mathematical_notation.md) for shared symbols.
