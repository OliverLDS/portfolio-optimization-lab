# Synthetic data

The five-asset population in [R/data_generation.R](../R/data_generation.R) is illustrative. It is generated from independent monthly multivariate normal arithmetic total returns. Annual population means and volatilities are fixed:

| Asset | Annual mean | Annual volatility |
|---|---:|---:|
| US equities | 8.0% | 16.0% |
| International equities | 7.5% | 18.0% |
| Emerging-market equities | 10.0% | 24.0% |
| US Treasuries | 3.5% | 6.5% |
| Corporate bonds | 5.0% | 9.0% |

The correlation matrix is defined in the same order.

| | US | International | Emerging | Treasuries | Corporate |
|---|---:|---:|---:|---:|---:|
| US | 1 | .75 | .65 | -.15 | .30 |
| International | .75 | 1 | .70 | -.10 | .35 |
| Emerging | .65 | .70 | 1 | -.05 | .35 |
| Treasuries | -.15 | -.10 | -.05 | 1 | .45 |
| Corporate | .30 | .35 | .35 | .45 | 1 |

Annual covariance is the elementwise product of the correlation matrix and outer product of asset volatilities. The generator validates positive definiteness. Monthly draws use the annual means and covariance divided by 12. Students can replace any population moments with mathematically admissible inputs and vary the observation count or seed.

No historical data are included. Gaussian returns are a teaching assumption and may generate arithmetic losses below −100%; they omit fat tails, serial dependence, regimes and market frictions.

The research experiments additionally use a multivariate Student-t generator with the same baseline covariance, via a common observation-level chi-squared scale factor. Two explicitly specified Gaussian regime shifts change the evaluation population. See [experiments/README.md](../experiments/README.md) for parameters and assumptions.
