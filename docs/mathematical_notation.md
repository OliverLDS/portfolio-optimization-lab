# Mathematical conventions

| Symbol | Meaning |
|---|---|
| N | Number of assets |
| T | Number of training observations |
| w | Portfolio weights |
| μ | Expected arithmetic total return vector |
| Σ | Covariance matrix of arithmetic returns |
| λ | Risk-aversion coefficient in μ'w − λw'Σw |
| δ | Nonnegative uncertainty radius |
| σp | Portfolio standard deviation, √(w'Σw) |
| rf | Arithmetic risk-free rate at the same frequency as μ |

Synthetic observations are monthly arithmetic total returns. Optimizers receive annualized moments by default: μ = 12 μ_month and Σ = 12 Σ_month, under independent identically distributed monthly returns. Annual volatility is √12 times monthly volatility. Annualized return is an arithmetic estimate, not compounded wealth growth. The risk-free rate is annual arithmetic; monthly evaluation uses rf/12. For the mean estimator with annualized moments, its covariance is 12Σ/T. Always specify the number of periods per year when using a different frequency. Full investment means sum(w)=1. Long-only means w ≥ 0. Short selling is available in selected analytical experiments.

A symmetric positive semidefinite covariance has nonnegative variance; inversion and the quadratic solver require positive definiteness. The lab reports invalid inputs rather than repairing them automatically. If needed, explicitly call regularize_covariance() with a positive ridge. Solver errors are surfaced and feasibility is checked after optimization.
