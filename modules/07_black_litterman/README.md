# Black–Litterman

## 1. Financial problem

Combine market equilibrium-implied returns with investor views of uncertain precision.

## 2. Mathematical formulation

Prior total mean π=rf1+γΣw_m, where γ is market risk aversion and w_m market weights. The latent mean has covariance C=τΣ, with τ>0. Views obey Q=Pμ+e, where P maps assets to views, Q contains view returns and e has covariance Ω. Gaussian conditioning yields μpost=π+CP′(PCP′+Ω)⁻¹(Q−Pπ). A row of P selects one asset (absolute view) or uses +1 and −1 (relative view).

## 3. Assumptions

Gaussian prior and independent Gaussian view errors; positive definite Σ and Ω. The optimization retains the original Σ, with posterior mean only.

## 4. Numerical implementation

**R/black_litterman.R**, equilibrium_returns() and black_litterman(), execute reverse optimization and the matrix conditioning formula. The result includes posterior uncertainty of the latent mean.

## 5. Interactive experiment

**Try this:** Specify an absolute or relative view and change Q, τ and the view standard deviation.

## 6. Interpretation

More precise views draw the posterior toward Q. Covariances transmit views across assets.

## 7. Limitations

Market weights, γ, τ and view uncertainty are modeling judgments. Ω describes view estimation error, not asset-return variance.

## 8. References

Black and Litterman (1992). See the [bibliography](../../docs/references.md).

Run from the repository root with `Rscript modules/07_black_litterman/example.R`. See [notation](../../docs/mathematical_notation.md) for shared symbols.
