# Portfolio Optimization Lab

An open-source, interactive computational laboratory for portfolio optimization, estimation uncertainty and robust asset allocation in R.

Designed for students in quantitative finance, financial engineering, applied mathematics, statistics and operations research. Learn the mathematics directly from matrix operations, inspect numerical behavior, and change assumptions in reproducible Shiny experiments.

## Learn to

- Construct equal-weight, mean–variance, minimum-variance and tangency portfolios.
- Diagnose sampling noise and optimizer sensitivity.
- Explore structured covariance estimation and Black–Litterman views.
- Derive and optimize robust counterparts for box and ellipsoidal uncertainty.
- Recognize the connection between robust objectives and second-order cones.
- Study restricted return adjustments and finite-state probability ambiguity.
- Compare population and independently evaluated performance using Monte Carlo experiments.

## Quick start

Clone the repository with Git, then use the following commands with R 4.1 or newer installed:

```bash
git clone https://github.com/OliverLDS/portfolio-optimization-lab.git
cd portfolio-optimization-lab
Rscript scripts/install_dependencies.R
Rscript scripts/run_tests.R
Rscript scripts/run_app.R
```

Or from an R session with the repository as the working directory:

```r
shiny::runApp(".")
```

Choose a module in the sidebar, change its experimental parameters and use **Reset experiment** to restore defaults. Each module also has a standalone example:

```bash
Rscript modules/02_mean_variance/example.R
Rscript modules/09_robust_ellipsoid/example.R
Rscript modules/13_comparative_simulation/example.R
```

The only required non-base dependencies are `shiny` (reactive educational UI) and `quadprog` (strictly convex quadratic optimization). Base R, stats, graphics and grDevices provide matrix algebra, simulation and plotting. To independently solve the conic formulation, optionally install `ECOSolveR`:

```r
install.packages("ECOSolveR")
```

The core lab runs offline once required packages are installed. The optional solver is not required for the cone geometry or scalar/QP comparisons.

## Curriculum

| Module | Learning experiment |
|---|---|
| [01 Equal weight](modules/01_equal_weight/) | A model-free baseline and asset-count sensitivity |
| [02 Mean–variance](modules/02_mean_variance/) | Frontier, indifference curves and risk aversion |
| [03 Minimum variance](modules/03_minimum_variance/) | Covariance and minimum-risk allocation |
| [04 Maximum Sharpe](modules/04_maximum_sharpe/) | Risk-free rate and capital allocation line |
| [05 Estimation error](modules/05_estimation_error/) | Sampling distributions and weight instability |
| [06 Covariance shrinkage](modules/06_covariance_shrinkage/) | Covariance targets, eigenvalues and stability |
| [07 Black–Litterman](modules/07_black_litterman/) | Equilibrium prior, views, uncertainty |
| [08 Box robust](modules/08_robust_box/) | Interval forecasts and joint adverse adjustments |
| [09 Ellipsoidal robust](modules/09_robust_ellipsoid/) | Coupled forecast errors, radius and sample size |
| [10 Second-order cones](modules/10_socp/) | Equivalent epigraph and constraint residuals |
| [11 Zero-net-alpha](modules/11_zero_net_alpha/) | Restrict return adjustments following Ceria and Stubbs |
| [12 Credal sets](modules/12_credal_sets/) | Probability simplex, lower expectations and ambiguity |
| [13 Comparative simulation](modules/13_comparative_simulation/) | Repeated comparisons with population oracles |

Follow the [recommended learning path](docs/learning_path.md).

## Example experiments

These figures are rendered from the module code using the default synthetic parameters. Reproduce them with `Rscript examples/generate_figures.R`.

### Mean–variance optimization

![Efficient frontier, allocation, correlation and risk-aversion sensitivity](docs/figures/mean_variance.png)

### Ellipsoidal uncertainty

![Uncertainty ellipse, allocation and sensitivity to sample size and radius](docs/figures/ellipsoid.png)

### Comparative simulation

![Simulated performance and allocation distributions](docs/figures/simulation.png)

## Mathematical conventions and data

Synthetic monthly arithmetic total returns follow an independent multivariate Gaussian model. The five asset classes are US equities, international equities, emerging-market equities, US Treasuries and corporate bonds. Their illustrative population parameters are in [data/README.md](data/README.md). Annual μ and Σ equal 12 times monthly moments, while volatility scales by √12. The default annual arithmetic risk-free rate is 2%.

Weights are fully invested and long-only by default. Selected modules support shorts. Covariance admissibility, optimization feasibility and numerical convergence are checked. Singular covariance may require explicit regularization; the code never automatically adds a ridge. See [mathematical notation](docs/mathematical_notation.md) and [methodology](docs/methodology.md), including the sampling-frequency conversion of ellipsoid penalties and known- versus estimated-covariance confidence regions.

## Repository structure

```text
app.R                   Unified interactive Shiny application
R/                      Mathematical and computational implementations
modules/                Thirteen explanations, examples, UIs and servers
data/                   Synthetic population documentation
examples/               Reproducible figure generation
experiments/            Pre-specified Monte Carlo design, results and figures
validation/             Independent numerical and experimental audit
tests/                  Base R numerical and reactive assertions
docs/                   Notation, methodology, references, status, figures
scripts/                Dependency installer, loader, app and test runners
AGENTS.md               Persistent mathematical and development conventions
```

## Experimental validation

The [research experiments](experiments/README.md) use shared Monte Carlo draws, five training windows, 1,000 repetitions per configuration, paired Sharpe comparisons, a full uncertainty/risk-aversion grid, Student-t returns and two opposing regime shifts. Read the [experimental findings](docs/experimental_findings.md) and regenerate the CSV summaries and figures with:

```bash
Rscript experiments/run_experiments.R
Rscript experiments/plot_results.R
```

## Independent audit

The [independent audit](docs/independent_audit.md) verified all four principal synthetic research claims with qualifications. The audit compared the robust optimizers against independent SLSQP, exhaustive grids and global optimality certificates across 307 cases. It also reproduced the experimental evidence and corrected three numerical or export edge cases. All nine test files pass. The independent reference uses the optional `nloptr` package. The subsequent [hosted validation](docs/hosted_validation.md) passed all 911 actual ECOS solves and live Chrome navigation, updates and resets across all 13 modules. The current numerical and browser validation verdict is **PASS**.

For the audit commands, tolerances and optional validation dependencies, see [validation/README.md](validation/README.md). Strict empirical Sharpe win probabilities include floating-point differences. The audit also reports sensitivity to a numerical tie tolerance.

## Reproducibility and limitations

Examples use explicit seeds wherever sampling is involved. The comparative laboratory shares each training and evaluation draw across methods, evaluates population and realized outcomes separately, and reports distributions. No chronological trading model, turnover or transaction costs are included. The uncertainty models are assumptions rather than universal prescriptions; robust methods can underperform, and estimates may still produce corner solutions.

The lab uses generic linear shrinkage with student-chosen intensity. The zero-net-alpha uncertainty restriction follows the original Ceria–Stubbs formulation, embedded in the lab's penalized objective. The optional ECOS solver path was independently validated with ECOSolveR installed on the hosted runner. See [implementation status](docs/status.md) for actual validation and known limitations.

## References

Foundational reading includes Markowitz (1952), Michaud (1989), Chopra and Ziemba (1993), Black and Litterman (1992), Ledoit and Wolf (2004), Goldfarb and Iyengar (2003), El Ghaoui, Oks and Oustry (2003), Ceria and Stubbs (2006), DeMiguel, Garlappi and Uppal (2009), and Walley (2000). The [verified bibliography](docs/references.md) links to the original papers and publishers.

## License and educational use

Released under the [MIT License](LICENSE). The laboratory uses illustrative synthetic data and is intended for teaching and research. It does not provide investment advice or represent a production investment system.
