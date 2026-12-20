# Research-grade synthetic Monte Carlo experiments

This study evaluates the sampling behavior of portfolio selection under specified synthetic data-generating processes. It answers whether estimated mean–variance optimization amplifies estimation error, whether ellipsoidal robust optimization improves population and independently evaluated Sharpe ratios, and whether improved stability is associated with lower concentration.

## Reproduce

Run from the cloned repository root with the required dependencies installed:

```bash
Rscript scripts/install_dependencies.R
Rscript scripts/run_tests.R
Rscript experiments/run_experiments.R
Rscript experiments/plot_results.R
```

The full run evaluates 1,000 repetitions per configuration. A 20-repetition pilot is available with `Rscript experiments/run_experiments.R --pilot`; it writes to the ignored `experiments/pilot_results/` directory and preserves the full results. Add `--save-replicates` to the full command to save compressed per-repetition CSVs with the portfolio weights, evaluation metrics and solver error messages. The raw export writes double-precision values with seventeen significant digits so exact floating-point win and tie counts can be reproduced. The committed CSVs contain computed distribution summaries and paired estimates. The raw-data option permits independent recalculation without requiring large replicate archives in the repository.

All figures read only the saved CSV files. Results are synthetic Monte Carlo evidence. See [experimental findings](../docs/experimental_findings.md) for numerical interpretation.

## Pre-specified design

Defined in [configurations.R](configurations.R).

- Training windows T = 24, 36, 60, 120 and 240 monthly observations.
- 1,000 independent repetitions per scenario/window. Independent evaluation draws contain 240 months. A single simulated 240-month training draw is truncated to each T, so the windows are nested within each repetition. All methods and parameter settings share those input draws.
- The same 5 synthetic assets and baseline annual moments from [data/README.md](../data/README.md).
- Annual arithmetic total returns, annualized covariance, annual arithmetic risk-free rate 2%. Annualized means and covariance equal 12 times their monthly counterparts. Sharpe uses this annual rate and annualized volatility.
- Fully invested, long-only portfolios. No limit on an individual holding except the simplex. No chronological rebalancing, costs, leverage or borrowing.
- Baseline λ = 3, δ = 1, generic diagonal-covariance shrinkage intensity α = 0.5. Black–Litterman uses equal-weight equilibrium market weights, risk aversion 2λ, τ = 0.05 and an ex ante relative view of US minus international equity return = 2 percentage points with standard deviation 2 percentage points.
- Fixed mean–variance utility and robust objectives share λ. The GMV and maximum-Sharpe portfolios have distinct objectives, and 1/N has no fitted preference. The evaluation-population Oracle MV is an infeasible upper bound on the corresponding true mean–variance utility, not on Sharpe.
- The Gaussian scenario additionally evaluates the full factorial λ ∈ {1, 3, 5} and δ ∈ {0, 0.5, 1, 2, 3, 4} for every T. Each robust allocation is compared with nominal mean–variance at the same λ as well as 1/N. δ = 0 exactly recovers nominal mean–variance. No parameter is tuned or selected using evaluation observations.

### Distribution and regime scenarios

All means and volatilities below are annual arithmetic quantities in asset order US equities, international equities, emerging-market equities, US Treasuries, corporate bonds.

| Scenario | Training distribution | Evaluation distribution | Seed |
|---|---|---|---:|
| Gaussian | Baseline Gaussian | Baseline Gaussian | 20261220 |
| Student-t (df = 5) | Baseline moments, multivariate t | Same moments and t distribution | 20261221 |
| Risk-off shift | Baseline Gaussian | Shifted Gaussian | 20261222 |
| Bond-drawdown shift | Baseline Gaussian | Shifted Gaussian | 20261223 |

For the Student-t scenario, each independent monthly Gaussian shock is multiplied by √((ν−2)/χ²ν) with ν = 5, using one common scale across the assets in each observation. Its squared scale has expectation one, so baseline population moments are preserved. This creates heavier tails and joint large shocks without adding a model shift. The Gaussian confidence-region calibration is no longer exact.

The regime shift occurs between training and evaluation, and the new population remains fixed for all 240 evaluation months. It is an intentionally simplified permanent shift. The next table specifies the evaluation parameters; training retains the original population.

| Scenario | Annual means (%) | Annual volatility (%) | Correlation |
|---|---|---|---|
| Risk-off shift | −4, −6, −9, 6, 1.5 | 24, 27, 35, 7, 13 | 50% blend of baseline with constant 0.65 off-diagonal correlation |
| Bond-drawdown shift | 12, 11, 14, −1.5, 0.5 | 17, 20, 25, 10, 14 | 50% blend of baseline with constant 0.55 off-diagonal correlation |

These opposing scenarios were specified before executing the full experiment. They are illustrations of model misspecification, not forecasts or fitted historical regimes. In the stationary Gaussian and t scenarios the difference between estimated and true inputs is sampling noise. In the shifted scenarios a correct estimate of training population moments can still be wrong for the evaluation population.

### Randomness and numerical methods

Each scenario has the explicit deterministic seed above. The runner sets R's L'Ecuyer-CMRG generator with Inversion normals and Rejection sampling, assigns a separate `parallel::nextRNGStream` stream to each repetition, and draws training and evaluation samples sequentially from that stream. No optimizer consumes random numbers. The baseline and grid results reuse the same Markowitz and ellipsoid fits when λ and δ coincide.

The proportional mean-estimation shape is C = 12Σ̂/T. Therefore the robust objective is μ̂′w − λσ² − kσ with k = δ√(12/T) and σ² = w′Σ̂w. The general solver minimizes the scalar variational representation of the norm. For speed, the experiment uses `iid_ellipsoid_robust()` in [R/robust_ellipsoid.R](../R/robust_ellipsoid.R), which solves for t = σ(w(t)) using a one-dimensional root and the same strictly convex QP. A Cholesky factor is reused within each root search. The concave objective's simplex gradient bound certifies a global objective gap ≤ 10⁻⁷. Tests compare it to the general robust optimizer over multiple estimated inputs and verify nominal equality at δ = 0. An optional ECOS comparison runs when the dependency is installed.

Input validation rejects singular or numerically non-positive-definite covariance estimates when the solver requires positive definiteness. There is no implicit ridge or fallback portfolio. Every unsuccessful fit retains an error message, an NA allocation and a failure count. Shrinkage may legitimately solve an otherwise singular sample covariance if the specified shrinkage target makes it positive definite. All method-specific statistics report their finite-value count; paired estimates use only repetitions where both methods have a defined metric and report the number of such pairs. An optimization failure is distinct from an undefined Sharpe due to zero risk. The test suite injects a singular covariance to verify this behavior.

## Reporting definitions

- Distribution summaries report the finite count, mean, median, sample standard deviation, and empirical 5th, 25th, 75th and 95th percentiles.
- Population Sharpe evaluates each estimated portfolio with the known **evaluation** mean and covariance. Realized Sharpe uses unbiased covariance and sample mean from the shared independent 240-month evaluation sample. In-sample Sharpe uses training estimates. Sharpe is a ratio for a constant-weight monthly portfolio, not a compound wealth or trading backtest statistic.
- In stationary scenarios, training Sharpe minus population Sharpe describes in-sample optimism. In shifted scenarios it also includes regime misspecification. Training-oracle L1 distance compares estimated allocation with the true training-population MV allocation; isolated mean-only and covariance-only fits hold the other input at its true value. Evaluation utility regret compares the evaluated MV utility at the stated λ with the evaluation-population MV oracle. For baseline GMV, max Sharpe and 1/N it is an evaluation at λ = 3, not a claim about their fitted objectives.
- Paired differences are method minus comparator, computed within each repetition. A 95% Monte Carlo confidence interval for the mean difference is difference mean ± t_(n−1, .975) × SD(difference)/√n. Strict win probability is the proportion of differences greater than zero; ties are recorded separately. Strict counts may include differences at floating-point precision between effectively identical portfolios. These are pointwise intervals conditional on the simulated population, with no adjustment for multiple comparisons. Joint inference across the nested windows or grid is not implied.
- Maximum asset weight, sum of squared weights (concentration) and reciprocal (effective assets) are recorded. Independent allocation instability is the L1 distance between weights estimated from **disjoint** training pairs (1,2), (3,4), …, (999,1000), giving 500 independent pairs per configuration. It is sampling instability and cannot be interpreted as realized turnover. Thresholds ≥50% and ≥90% report the fraction of allocations dominated by one asset (tolerance 10⁻⁸). The CSV also reports the distribution of weights assigned to each asset, so shifts in portfolio composition can be inspected directly.

## Results schema

| File | Rows |
|---|---|
| [experiment_metadata.csv](results/experiment_metadata.csv) | Scenario × training window; counts, seed, data-generating parameters, covariance conditioning, certified robust gap and measured simulation runtime |
| [sample_size.csv](results/sample_size.csv) | Gaussian baseline method × training window × performance or estimation metric |
| [method_comparison.csv](results/method_comparison.csv) | Scenario × window × method × comparator × population or realized Sharpe; paired distribution and CI |
| [parameter_sensitivity.csv](results/parameter_sensitivity.csv) | 90 Gaussian window × λ × δ combinations; performance, concentration, paired statistical summaries |
| [market_stress.csv](results/market_stress.csv) | All four scenarios × window × baseline method × metric |
| [concentration.csv](results/concentration.csv) | All scenarios and Gaussian grid × window × allocation metric |

Columns `completed` and `failed` describe the corresponding allocation or isolated fit; `n` is the finite-value count for that metric. Empty values are unavailable or inapplicable, such as the robust gap for a non-robust method. The metadata counts unique portfolio evaluations, excluding duplicated baseline/grid allocations, and separately counts the two isolated-input sensitivity fits. Runtime is measured per scenario and repeated across its training-window rows.

## Publication figures

- [Estimation error](figures/estimation_error.png)
- [Sharpe distributions](figures/sharpe_distributions.png)
- [Paired Sharpe differences](figures/paired_sharpe_difference.png)
- [Sample-size sensitivity](figures/sample_size_sensitivity.png)
- [Parameter heatmap](figures/parameter_heatmap.png)
- [Allocation concentration](figures/allocation_concentration.png)

The experiments investigate a controlled model. They provide no direct evidence of investment profitability in actual markets.
