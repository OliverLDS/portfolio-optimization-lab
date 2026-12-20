# Methodology

## Models and estimation

The population is synthetic, fixed and known to the experimenter. A training sample estimates moments using the ordinary sample mean and unbiased covariance. Independent evaluation samples emulate unseen observations from the same population. The oracle sees population moments. This controlled design isolates statistical estimation from nonstationarity. The market parameter values are documented in [data/README.md](../data/README.md).

A constant-weight portfolio has annual arithmetic return w'μ, variance w'Σw and Sharpe (w'μ−rf)/√(w'Σw). Concentration is ∑wᵢ² and effective asset count is its reciprocal for long-only fully invested weights. With shorts, the reciprocal is an exposure concentration measure and can fall below one. Zero volatility leaves Sharpe undefined.

## Numerical methods

The strictly convex quadratic programs use quadprog's convention of minimizing ½w'Dw−d'w with linear constraints. Analytical cases use linear solves. The covariance checker rejects nonadmissible or insufficiently positive definite matrices; singular covariance is allowed for metrics and simulation. An explicit diagonal ridge can be applied with regularize_covariance(). The numerical check of positive semidefiniteness permits scale-relative floating-point roundoff; square roots clamp these roundoff eigenvalues at zero.

Long-only maximum Sharpe uses a positive-excess-return homogeneous transformation. If all excess returns are nonpositive, the best individual asset achieves the optimal risky-only ratio using the triangle inequality. A risk-free investment can dominate negative-excess portfolios. The unrestricted tangency formula requires positive normalization.

For ellipsoidal uncertainty the scalar epigraph identity reduces the objective to a one-dimensional convex minimization with a strictly convex QP at each evaluation. A golden-section search stops on interval length relative to the maximum feasible norm. Its lower endpoint is 10⁻⁶ of the maximum feasible norm to control quadratic-program conditioning near a singular shape. Eigenvalues at roundoff scale (ten machine epsilons relative to the spectrum) are treated as zero in the uncertainty factorization. Feasible norm dual vectors certify an objective gap of at most 10⁻⁵, including the near-zero norm case. Explicit solver failure is reported. The conic formulation is mathematically equivalent. The primary implementation uses scalar search and QP. ECOSolveR provides a conditional independent SOCP solve. Its optional code path passed [independent hosted conic validation](hosted_validation.md) in 911 optimal solves.

## Confidence-region scaling

Let observations have frequency covariance S and mean μ_f. For T independent observations the covariance of the sample mean is S/T. With p periods per year the annual mean estimator has covariance C=p²S/T=pΣ/T. Thus in the observation-frequency convention the penalty is δ√(w'Sw)/√T; in annual units it is δ√(p/T)√(w'Σw).

For multivariate Gaussian data and known S, T(μ̂_f−μ_f)'S⁻¹(μ̂_f−μ_f) has χ²_N distribution. The radius at coverage γ is √χ²_N(γ). When S is replaced by the unbiased sample covariance, Hotelling's statistic has the scaled F distribution N(T−1)/(T−N) × F_(N,T−N), provided T>N. The corresponding radius is implemented by confidence_radius(). These exact finite-sample regions rely on independent Gaussian data. The interactive radius is chosen by the student and does not imply a fixed confidence level.

## Comparative simulation

All estimated strategies share each training sample. The evaluation sample is independent and equally shared; population measures directly use the known moments. Methods have identical investment constraints in the comparison. Black–Litterman's market proxy is equal weight and its relative view is fixed ex ante at two percentage points, with fixed uncertainty. The selected shrinkage intensity, uncertainty radius and λ are tunable; the lab does not search for a favorable parameter after inspecting the evaluation sample.

Weight instability measures L1 distance between allocations from independent repetitions. No chronological rebalancing or transaction costs are modeled. Report distributions rather than comparing a single favorable seed. Mean and covariance estimation errors use Euclidean and Frobenius norms, respectively.

## Research experiment extensions

The full [experiment design](../experiments/README.md) nests training windows in each repetition and shares independent evaluation draws over methods and windows. It reports paired confidence intervals, distribution summaries and concentration measurements. For the proportional IID uncertainty shape, the specialized scalar root solver in `iid_ellipsoid_robust()` uses a reused QP Cholesky factor and a simplex gradient optimality certificate. The general ellipsoidal solver remains available for arbitrary shapes. Both solve the same robust objective in their overlapping case. The Student-t and permanent regime-shift experiments distinguish heavier-tailed sampling noise from changed evaluation-population moments.
