# Independent validation

The [hosted follow-up](../docs/hosted_validation.md) passed the independent ECOS matrix and live-Chrome Shiny checks. The [workflow](../.github/workflows/validation.yml) executes both jobs and uploads case-level artifacts. The commands below also support local reproduction.

Run from the repository root. The educational application continues to require only its existing packages. Validation uses `nloptr` (SLSQP) as an independent numerical reference, with optional `ECOSolveR` for actual conic optimization. No production solver is called by `ecos_reference.R` or the SLSQP reference. The suite separately calls the existing solvers to compare results.

## Local ECOS installation

The original Codex session had DNS and outbound network disabled and no writable default R library. An installed compiler and GNU make were found, but package compilation was never reached. On a local machine with access to the approved CRAN mirror, use a user-owned library (R 4.2.3 or another supported release and matching architecture). On macOS, install the Apple Command Line Tools if needed (`xcode-select --install`), and confirm `R CMD config CC` and `make --version` work. For a source build GNU make and an R-compatible C compiler are required. ECOSolveR imports `methods`, which ships with R.

```bash
mkdir -p "$HOME/Library/R/portfolio-validation"
export R_LIBS_USER="$HOME/Library/R/portfolio-validation"
Rscript -e 'install.packages(c("ECOSolveR", "nloptr"), repos="https://cloud.r-project.org")'
Rscript -e 'stopifnot(requireNamespace("ECOSolveR", quietly=TRUE), requireNamespace("nloptr", quietly=TRUE)); print(packageVersion("ECOSolveR")); print(packageVersion("nloptr"))'
Rscript scripts/run_tests.R
Rscript validation/run_solver_validation.R
```

If the mirror offers no compatible macOS binary for the installed R version, use `install.packages("ECOSolveR", repos="https://cloud.r-project.org", type="source")` once the compiler prerequisites are satisfied. For an approved offline transfer, obtain a trusted CRAN source tarball compatible with your R version via the [CRAN package archive](https://cran.r-project.org/package=ECOSolveR), verify its provenance, and use the exact path of the downloaded file:

```bash
R CMD INSTALL --library="$R_LIBS_USER" /absolute/path/to/ECOSolveR_0.5.5.tar.gz
Rscript -e 'stopifnot(requireNamespace("ECOSolveR", quietly=TRUE)); print(packageVersion("ECOSolveR"))'
Rscript validation/run_solver_validation.R
```

Version 0.5.5 was released in 2023 and is an example source version for the original R 4.2 environment. Use the version actually approved and available on your machine. A sandbox cannot resolve source installation without an approved DNS/HTTPS path or local source artifact and writable R library. Do not change network controls to work around restrictions.

## Solver checks

```bash
Rscript validation/run_solver_validation.R
```

The fixed 307-case matrix includes invalid inputs, PSD singular covariance (reference only), PSD general shapes, proportional shapes, extreme weights, zero radius, near-singular covariance, and five synthetic sample sizes. The independent SLSQP objective is smoothed with an explicitly bounded error; a feasible norm-dual vector supplies a separate certificate even near the null space. Two-asset cases use 100,001 grid points. The comparison also runs at a looser SLSQP tolerance and, when ECOS is installed, at conic tolerances 1e-9 and 1e-7. The actual production ECOS wrapper is checked if available. The output records each attempted status, including the optional solver's absence. `pass` is blank for unavailable ECOS. If a comparison fails, the script saves the CSV and exits with a nonzero status. When a linear tangent certificate is loose, the ECOS check retains the quadratic term and derives a tighter independent upper bound via feasible active-set enumeration, without changing the acceptance tolerances. Original pre-correction evidence is in `results/solver_comparison_original.csv`. `lifted_cone_residual` checks the independent model by lifting a returned portfolio into its mathematical epigraph; `cone_residual`, `primal_residual`, `dual_residual` and conic gap refer to a solver's actual reported conic variables when available.

## Browser checks

Install the optional `shinytest2` package and Chrome or Chromium, and run from the repository root:

```bash
Rscript -e 'install.packages("shinytest2")'
Rscript validation/browser_validation.R
```

The script starts a real Shiny server and a headless browser. It checks the visible outputs, changes controls through Shiny's browser input bindings and clicks the reset button in every module. The evidence CSV is saved to `validation/results/browser_validation.csv`. This package is used for browser validation only. The [hosted run](https://github.com/OliverLDS/portfolio-optimization-lab/actions/runs/50598276433) executed all 13 modules successfully with ECOS installed.

## Independent experimental checks

Generate raw results outside the repository or in an isolated copy to preserve original publication evidence. For example, from the repository root:

```bash
AUDIT_REPRO=$(mktemp -d "${TMPDIR:-/tmp}/portfolio-audit.XXXXXX")
cp -R R scripts experiments "$AUDIT_REPRO/"
(cd "$AUDIT_REPRO" && Rscript experiments/run_experiments.R --save-replicates && Rscript experiments/plot_results.R)
Rscript validation/audit_experimental_results.R "$AUDIT_REPRO/experiments/results"
```

The script compares all six summary CSVs with the original saved evidence (excluding environment/runtime metadata) and reconstructs the random draws with explicit population moments, independent formulas, and active-set enumeration for population oracles. It validates the per-repetition statistics and paired inference independently. Optional raw export now uses 17 significant digits to round-trip doubles, permitting strict empirical wins and ties to be reproduced. `results/serialization_ties.csv` preserves the original raw-writer discrepancies. Raw archives stay in the temporary directory. The final CSV with principal claims is `results/claim_verification.csv`.

See the [full audit](../docs/independent_audit.md) for numerical tolerances, results, corrections, and limitations.
