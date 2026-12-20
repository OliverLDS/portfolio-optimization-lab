# Hosted ECOS and Shiny validation

**Verdict: PASS for the requested numerical and browser validation checks.** The two checks that were pending in the original independent audit completed successfully on a GitHub-hosted Ubuntu 24.04 runner on December 20, 2026. The synthetic financial scope and inference qualifications in the experimental findings continue to apply.

[Successful workflow run 50598276433](https://github.com/OliverLDS/portfolio-optimization-lab/actions/runs/50598276433) tested commit [37f53a8](https://github.com/OliverLDS/portfolio-optimization-lab/commit/37f53a81f26f5d8bfee782bf074c96b855b36ef1) with R 4.5.2, ECOSolveR 0.7.1, shinytest2 0.6.0 and headless Google Chrome 158. The original macOS sandbox continues to restrict networking and local TCP listeners. The hosted workflow supplied the required runtime environment.

## ECOS conic solver

All nine regression test files passed with ECOS installed. All 307 cases passed at each of the two independent ECOS accuracy settings and in the production adapter, including the expected rejection of invalid inputs. The independent reference allows PSD singular covariance, while the production adapter requires positive definiteness.

| Solver path | Actual optimal executions | Expected rejections | Max objective discrepancy | Max budget violation | Max cone residual |
|---|---:|---:|---:|---:|---:|
| Independent ECOS, tolerance 10⁻⁹ | 304 | 3 | 3.44 × 10⁻¹⁰ | 2.91 × 10⁻¹¹ | 1.78 × 10⁻¹⁰ |
| Independent ECOS, tolerance 10⁻⁷ | 304 | 3 | 2.82 × 10⁻⁸ | 8.15 × 10⁻¹⁰ | 1.93 × 10⁻⁸ |
| Production ECOS | 303 | 4 | 1.99 × 10⁻⁹ | 2.97 × 10⁻¹¹ | 1.36 × 10⁻⁹ |

All 911 actual conic executions returned optimal status (exit flag 0). Across the three paths, the maximum reported primal residual was 1.85 × 10⁻⁸ and the maximum dual residual was 4.52 × 10⁻⁹. The maximum negative-weight violation was 7.56 × 10⁻¹⁰. Each passed the audit's pointwise objective and feasibility tolerances.

The initial hosted run revealed 49 conservative certificate failures even though the ECOS solutions had optimal status and very small objective discrepancies. The original tangent-only certificate can be loose for numerically approximate weights. The strengthened certificate retains the quadratic term. For any feasible norm-dual vector u, ||u||₂ ≤ 1, the robust objective is bounded above by

    max_{v ∈ simplex} (μ − δB′u)′v − λv′Σv.

For the small validation portfolios, an independent active-set enumeration constructs feasible candidates by solving equality-constrained first-order conditions. Concavity of the quadratic implies that the candidate value plus its simplex gradient gap is a global upper bound, even if the candidate is not the exact optimum. Taking the minimum over these bounds and the original tangent bound preserves a valid certificate. The audit's objective, solver-status and feasibility thresholds were retained. The production wrapper also exposes the actual ECOS primal and dual residuals. The independent reference reads the documented first integer return status code.

Evidence:

- [Log-derived ECOS summary](../validation/results/hosted_ecos_summary.csv)
- [Case-level comparison artifact](https://github.com/OliverLDS/portfolio-optimization-lab/actions/runs/50598276433/artifacts/17355080714)
- [Solver job log](https://github.com/OliverLDS/portfolio-optimization-lab/actions/runs/50598276433/job/156127191694)

The original `validation/results/solver_comparison.csv` and `solver_comparison_original.csv` preserve the earlier local audit evidence, when ECOS was unavailable. The hosted artifact contains the additional executed conic comparisons and native solver residuals.

## Live Shiny browser

The live application started in a browser at 1440 × 1100 pixels. All 13 modules passed the following checks:

- Initial navigation, visible plot image, numerical table and interpretation rendering.
- Changes to at least one control of each available type, including sliders, selectable views and checkboxes.
- Verify the control value in the actual DOM and the value acknowledged by Shiny, and wait for updated rendered outputs.
- Click the live reset button and verify restoration of all default control values and the original numerical table and interpretation.
- Return to the first module after visiting the others.

The second-order cone module explicitly displayed its ECOS result with the package installed. The browser harness waits for the actual output DOM change after debounced inputs and clicks reset buttons by their DOM identifiers, which accommodates module IDs starting with digits.

- [Log-derived per-module pass summary](../validation/results/hosted_browser_summary.csv)
- [Detailed browser validation artifact](https://github.com/OliverLDS/portfolio-optimization-lab/actions/runs/50598276433/artifacts/17354383862)
- [Browser job log](https://github.com/OliverLDS/portfolio-optimization-lab/actions/runs/50598276433/job/156127191947)

## Reproduce

The checked-in [GitHub Actions workflow](../.github/workflows/validation.yml) runs both jobs on pushes to main and pull requests, and can also be dispatched manually. On a local machine with a suitable Chrome/Chromium installation and network access to install the optional validation dependencies:

```r
install.packages(c("shiny", "quadprog", "ECOSolveR", "nloptr", "shinytest2"))
```

```bash
Rscript scripts/run_tests.R
Rscript validation/run_solver_validation.R
Rscript validation/browser_validation.R
```

Use an isolated checkout to reproduce the conic suite while preserving the original audit CSV. The browser validation script writes its module-level evidence to `validation/results/browser_validation.csv`. No additional dependencies are required to run the ordinary educational application.

These tests verify the specified synthetic numerical matrix and the desktop Chrome interaction path. The original independent experimental results and Chinese research summary remain valid as conditional simulation evidence.
