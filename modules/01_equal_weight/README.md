# Equal-weight portfolio

## 1. Financial problem

Allocate capital without forecasting risk or return. Use this allocation as a benchmark for estimated optimizers.

## 2. Mathematical formulation

wᵢ = 1/N for assets i = 1,…,N. Here N counts assets and wᵢ is the fraction invested. Portfolio return μ′w and risk √(w′Σw) use the total-return mean μ and covariance Σ.

## 3. Assumptions

Full investment and long-only positions. Population performance uses the known synthetic market.

## 4. Numerical implementation

**R/equal_weight.R**, equal_weight(N), creates the allocation; portfolio_metrics() evaluates it.

## 5. Interactive experiment

**Try this:** Change N, the training length and seed. Compare the benchmark with mean_variance() fitted to the sample.

## 6. Interpretation

An estimated optimizer can overreact to sampling error; equal weight avoids this estimation step. Performance depends on the population and training window.

## 7. Limitations

Unequal asset risks and correlations can make equal-dollar allocations risk-concentrated. Rebalancing costs are outside this example.

## 8. References

DeMiguel, Garlappi and Uppal (2009). See the [bibliography](../../docs/references.md).

Run from the repository root with `Rscript modules/01_equal_weight/example.R`. See [notation](../../docs/mathematical_notation.md) for shared symbols.
