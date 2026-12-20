# Independent mathematical, numerical and experimental audit

**Follow-up status: PASS for numerical and browser validation.** The two checks that were pending in this historical audit completed successfully in the [hosted follow-up](hosted_validation.md), which records 911 optimal ECOS executions and 13 passing live browser modules. The audit below preserves the original findings, evidence and environment limitations at the time of that audit.

## Executive summary

**PASS WITH LIMITATIONS** for the principal synthetic research findings, with independent ECOS validation blocked. The original full experiment reproduced exactly on the supplied working files. All four principal claims are verified with qualifications. Independent SLSQP, exhaustive two-asset grids and feasible norm-dual bounds support the original robust optimizer's numerical accuracy across a deliberately heterogeneous matrix. Two scale-sensitive edge cases in the general ellipsoid implementation and loss of exact floating-point ties in the optional raw export were confirmed. They do not invalidate the published mean differences, intervals or concentration findings. The audit evidence below describes the original implementation before corrections.

The supplied reference is [4fd37e8568033a520ea980cdf3dc3eaecaeaef03](https://github.com/OliverLDS/portfolio-optimization-lab/commit/4fd37e8568033a520ea980cdf3dc3eaecaeaef03), independently retrieved via GitHub. The provided local directory had no `.git` metadata (`git rev-parse HEAD` and `git status --short` both failed). Its local starting commit and clean/dirty status cannot be established. A separate remote audit branch was explicitly authorized by the user to preserve the requested two-commit history. The original saved artifacts were preserved. GitHub blob SHA and local `git hash-object` agreed for all 29 checked files at the supplied commit: 11 core R files, five experiment scripts, the findings document, six result CSVs and six figures. This verifies the audited source and publication artifacts against the requested reference despite missing local Git metadata.

## 1. Dependency and environment investigation

| Potential cause | Observation |
|---|---|
| Network | `CODEX_SANDBOX_NETWORK_DISABLED=1`; `curl -IL --max-time 12` against `https://cloud.r-project.org/src/contrib/PACKAGES.gz` and `https://cran.r-project.org/src/contrib/PACKAGES.gz` both returned curl error 6, could not resolve host. This is consistent with the sandbox restriction. |
| Mirror | Both hosts fail at DNS before any HTTP response. Mirror availability from this R process is untested. CRAN package metadata and the reference manual were accessible through the independent web documentation tool. |
| Installed library/cache | ECOSolveR absent from both `.libPaths()` entries, no matching package found in the checked user library, system library or `/tmp`. No approved package cache was supplied. |
| System dependencies | CRAN lists GNU make and compiled code, with `methods` imported. `/usr/bin/make` (GNU Make 3.81), Apple clang 14.0.0 and `R CMD config CC/CXX` available. Actual compilation remains untested. |
| R compatibility | R 4.2.3, x86_64 macOS 12 (Darwin 21.6.0). CRAN lists source versions including 0.5.5 (published 2023), with no minimum R version shown on that record. Compatibility with a chosen source version must still be tested. |
| Library permissions | `file.access(.libPaths(), 2)` returned −1 for both `/Users/oliver/Library/R/4.2/library` and the framework library. A temporary writable library under `/tmp` is available. |

The initial failure happens before dependency resolution or compilation. Historical installation logs were unavailable. There is no evidence of a compiler error, incompatible R version or unavailable CRAN mirror. The least necessary change is permission for DNS and outbound HTTPS to an approved CRAN endpoint or a pre-downloaded trusted CRAN source tarball delivered locally, plus a writable library. Network escalation is disabled by the execution approval policy, so the same installation was not retried. The application already lists ECOSolveR under `Suggests`. See [validation instructions](../validation/README.md). [CRAN metadata](https://cran.r-project.org/package=ECOSolveR), [ECOS R API](https://cran.r-universe.dev/ECOSolveR/doc/manual.html).

## 2. Mathematical audit

Let the feasible set be Δ = {w : 1′w = 1, w ≥ 0}, with annual arithmetic μ, covariance Σ and annual arithmetic risk-free rate r_f. Define q = w′Σw. For independent monthly returns the sum of 12 returns has mean 12μ_m and covariance 12Σ_m; these are arithmetic quantities. For the optimization convention λ > 0 the Hessian of μ′w − λq is −2λΣ. Strict positive definiteness implies a unique maximizer. For unrestricted weights the first-order condition is 2λΣw = μ − η1, so η = (1′Σ⁻¹μ − 2λ)/(1′Σ⁻¹1). For long-only weights the KKT conditions are g_i = η on positive weights, g_i ≤ η on zero weights, where g = μ − 2λΣw. Concavity implies global optimality, and the simplex support gap max_i g_i − w′g bounds possible improvement. The core QP signs and factor 2 agree with this derivation.

GMV minimizes q; the unrestricted solution is Σ⁻¹1/(1′Σ⁻¹1). Long-only GMV uses the same QP with zero linear term. Maximum Sharpe maximizes a′w/√q where a = μ − r_f1. For positive excess opportunity, set x = w/(a′w); minimizing x′Σx subject to a′x = 1 and x ≥ 0 is equivalent after normalization. If all excess returns are nonpositive, each individual ratio is at most zero. If m is the maximum individual ratio, a′w ≤ m∑w_iσ_i ≤ m√q by the triangle inequality and m ≤ 0, so a corner attains the maximum. All-zero excess returns give zero Sharpe for every risky portfolio. The unrestricted tangency formula has a positive-normalization domain, correctly documented. Core uses scaled excess for the QP and verifies feasibility.

For covariance shrinkage, (1−α)Σ̂+αF is PSD for α ∈ [0,1] and PSD target F. Diagonal target keeps the variance; a constant-correlation target with average pairwise correlation remains PSD because the mean correlation lies in [−1/(N−1),1], from 1′R1 ≥ 0. The implementation is fixed generic shrinkage, with no estimated optimal Ledoit–Wolf intensity. Black–Litterman assumes latent μ ~ N(π,τΣ), observation Q = Pμ+ε, ε ~ N(0,Ω) independent. Conditioning gives μ_post = π+τΣP′(PτΣP′+Ω)⁻¹(Q−Pπ) and latent mean covariance τΣ−τΣP′(PτΣP′+Ω)⁻¹PτΣ. The equilibrium excess prior is 2λΣw_m under the repository utility convention; adding r_f yields total return. The code uses that prior (equal-weight proxy), a pre-specified relative view and original Σ for portfolio construction. This is a posterior-mean variant, as documented. It does not model posterior predictive covariance in the fitted objective.

For coordinate bounds |e_i| ≤ b_i, minimizing (μ+e)′w yields μ′w−∑b_i|w_i| by selecting e_i=−b_i sign(w_i). With long-only weights this replaces μ by μ−b. For ellipsoid E = {e = B′z : ||z||₂ ≤ δ}, B′B=C (including PSD singular C), minimizing e′w gives −δ||Bw||₂ by Cauchy–Schwarz. For Bw ≠ 0 the minimizer is e = −δCw/√(w′Cw). For Bw = 0 every admissible error has the same portfolio return. The robust objective is therefore exactly

    f(w) = μ̂′w − λ w′Σ̂w − δ√(w′Cw).

The norm is convex even for PSD C, so the maximization is concave and strictly concave when Σ̂ is PD. For nonzero norm its gradient is μ̂−2λΣ̂w−δCw/√(w′Cw); at a zero norm use a subgradient of the norm B′u, ||u||≤1. This is why large ordinary gradient gaps near a null space can coexist with small objective gaps. For any feasible u and w, an independent global upper bound is λw′Σ̂w + max_i(μ̂−2λΣ̂w−δB′u)_i, obtained from the tangent to −λq and the norm support inequality. Subtract f(w) to obtain a certificate. Feasibility must be checked independently.

If Σ_m is monthly covariance, Cov(12 μ̂_m) = 144Σ_m/T = 12Σ/T. Replacing Σ by Σ̂ estimates this covariance. Thus proportional robust utility is μ̂′w−λq−δ√(12/T)√q. All experimental inputs use these units and rf = .02. Risk aversion weights variance, with no factor 1/2 in the stated maximand. δ = 0 removes the norm exactly. Both existing solvers invoke nominal QP directly, and all 15 zero-radius experiment configurations reproduce nominal performance exactly.

The scalar identity ||Bw|| = inf_{t>0}(||Bw||²/t+t)/2 follows from (t−||Bw||)²/(2t) ≥ 0; at zero norm the infimum is at t=0 by continuity. The perspective is jointly convex, so partial minimization over Δ is convex. The general implementation searches over an approximate positive interval and certifies a gap using a feasible norm-dual vector and a QP, rather than guaranteeing exact attainment at a singular null space. The proportional special case with k = δ√(12/T) has QP D proportional to Σ̂ and stationarity at t=√q(w(t)). Lower bound √(λ_min(Σ̂)/N) follows from ||w||² ≥ 1/N; upper bound max_i√Σ̂_ii follows from the triangle inequality. `chol` returns upper triangular R with R′R=Σ̂. `backsolve(R,I)` is R⁻¹, the factor accepted by factorized quadprog when the quadratic matrix is Σ̂. Rescaling μ by 2λ+k/t is correct. No implicit ridge is present. The independent certificates and numerical experiments support the solver on this overlapping domain. The general lower norm floor and absolute interval stopping tolerance create approximation limits on extreme scales, discussed below.

For an independent SOCP let v ≥ q and u ≥ ||Bw||. The cone inequality ||(2Rw,v−1)|| ≤ v+1, with R′R=Σ̂, is equivalent to q ≤ v (squaring yields 4q ≤ 4v and v ≥ 0). The other cone is ||Bw|| ≤ u. Minimize −μ̂′w+λv+δu with w on Δ. λ>0 makes v tight; δ>0 makes u tight, while δ=0 leaves u irrelevant. The original conic construction has the correct signs, row order and budget equality for the ECOS convention h−Gx in the cone. The independent reference uses spectral factors and directly builds two cones without the production QP or root solver. PSD Σ is admissible in the mathematical SOCP, whereas the production QP/conic wrapper requires PD. Actual ECOS API execution is pending.

**Confidence calibration.** For independent multivariate Gaussian observations and known nonsingular Σ_m, T(μ̂_m−μ_m)′Σ_m⁻¹(μ̂_m−μ_m) ~ χ²_N, exactly. With unbiased sample S_m replacing known covariance, Hotelling's T² ~ [N(T−1)/(T−N)] F_{N,T−N}, T>N. Both formulas are correctly implemented in `confidence_radius` and documented in the module. The default δ=1 is a chosen uncertainty radius, with no implied confidence level. For iid finite-covariance non-Gaussian returns the population covariance of the mean remains exact; χ² or Hotelling coverage is generally approximate or unavailable. With known C and mean-zero estimator error, Markov's inequality on its squared Mahalanobis norm gives a conservative coverage ≥1−N/δ² when C is nonsingular. Plugging in a finite-sample covariance does not preserve that bound automatically. Student-t moment matching is not a finite-sample Hotelling calibration. [NIST Hotelling statistic](https://www.itl.nist.gov/div898/handbook/pmc/section5/pmc543.htm).

Theory references are the original [Markowitz (1952)](https://onlinelibrary.wiley.com/doi/abs/10.1111/j.1540-6261.1952.tb01525.x), [Black and Litterman (1992)](https://rpc.cfainstitute.org/research/financial-analysts-journal/1992/faj-v48-n5-28), [Ledoit and Wolf (2004)](https://ledoit.net/research.htm) and [Goldfarb and Iyengar (2003)](https://doi.org/10.1287/moor.28.1.1.14260) as catalogued in the repository. The derivations above follow directly from the objectives and stated assumptions.

## 3. Independent solver validation of original code

Prespecified acceptance uses absolute objective difference ≤ 10⁻⁸ + 10⁻⁶ times the largest absolute objective term scale (mean, λ covariance, δ uncertainty standard deviation), budget and negative-weight violations ≤ 10⁻⁷. Weight gaps are diagnostic because curvature and nonunique optima matter. These thresholds are tighter than the general solver's declared 10⁻⁵ absolute certificate at typical financial scales. The SLSQP alternative uses a differentiable norm approximation √(||Bw||²+ε²), ε=10⁻¹¹ max(1,max asset uncertainty SD); uniform error ≤δε. An independently evaluated feasible norm-dual upper bound handles almost-zero norms. The two-asset reference grid uses 100,001 weights including endpoints.

307 distinct cases (60 random two-asset, 75 five-asset synthetic at all five windows, 150 random covariance and proportional/general shapes, 15 near-singular, plus null and zero shapes, corner, PSD singular covariance and three invalid inputs). Fixed seed 917231. 303 cases in the production general solver's PD domain, 200 proportional cases, 63 two-asset grid comparisons, and one extra PSD covariance reference case. All three invalid cases were rejected by the independent and general solvers. The production general solver correctly rejected singular covariance. SLSQP reported convergence codes 3 or 4 on all 304 valid reference cases. ECOS had 307 unavailable rows and zero executions.

| Comparison to SLSQP | Max absolute objective difference | Max abs weight difference | Max L1 | Max budget violation | Max negative weight violation |
|---|---:|---:|---:|---:|---:|
| General | 3.201e−7 | 1.438e−6 | 4.444e−6 | 7.559e−9 | 5.684e−14 |
| Proportional | 3.024e−10 | 1.706e−8 | 3.411e−8 | 7.559e−9 | 3.391e−15 |
| Dense grid | 8.268e−11 | 4.581e−6 | 9.163e−6 | 0 | 0 |

Maximum independently derived feasible-dual gaps were 3.288e−7 (general), 3.024e−10 (specialized) and 7.061e−8 (SLSQP). Case 280 has rank-deficient uncertainty and general gradient gap 1.386 due to an almost-zero norm, but its independently feasible-dual bound is 3.288e−7 and the objective discrepancy is 3.201e−7 against a 3.626e−6 tolerance. Case 284 shows the same phenomenon with objective discrepancy 2.198e−8 and independent dual gap 2.185e−8. A large gradient certificate in this geometry is a loose supporting plane and cannot by itself establish a wrong objective. All comparisons met the stated thresholds. ECOS-specific primal/dual and cone residuals remain missing. The script specifies both 10⁻⁹ and 10⁻⁷ ECOS tolerances for future sensitivity comparisons. See [original case-level CSV](../validation/results/solver_comparison_original.csv).

## 4. Experimental design and accounting

The independent replay constructed baseline μ=(.08,.075,.10,.035,.05), σ=(.16,.18,.24,.065,.09) and the documented five-by-five correlation, forming Σ by elementwise multiplication. Both shifts use the specified new means/volatilities and 50% blend with constant off-diagonal .65 or .55; all positive definite. Student-t draws use common independent χ²_5 per row with scale squared 3/χ²_5, expectation 1, hence retain mean and covariance and introduce cross-asset tail dependence. Gaussian shocks have covariance Σ/12. The independent replay recreated 240 training and 240 evaluation observations from each scenario seed, prefixing training windows and independently computing means and covariance. There is no use of evaluation observations in estimated weights or tuning; only the inaccessible-in-practice evaluation-population oracle sees known evaluation moments. The shifts use different seeds and training samples, the same training distribution; comparisons within each scenario remain paired. Differences between scenarios are descriptive and do not isolate a pure shift treatment on identical draws.

L'Ecuyer-CMRG `nextRNGStream` creates 1,000 separate streams per scenario (4,000 streams; independence in the usual pseudorandom simulation sense) and 20,000 nested scenario/window repetitions. Within a stream, disjoint sequential random draws create training and evaluation samples; all methods and grid cells share them. Normal generation uses Inversion and sampling uses Rejection. Grid: 18 settings per window × 5 Gaussian windows, 90 configurations, 75 positive radii. Equal weighting is 1/5. Inference compares fixed preferences λ where intended; GMV and maximum Sharpe optimize different objectives. The oracle upper-bounds true MV utility at each λ by definition. It cannot be interpreted as a Sharpe upper bound.

| Accounting | Count |
|---|---:|
| Baseline rows | 180,000 |
| Gaussian grid rows | 90,000 |
| Grid aliases reused from Markowitz/ellipsoid | 10,000 |
| Non-alias portfolio evaluations | 260,000 |
| Fixed equal-weight and evaluation oracle evaluations in those rows | 40,000 |
| Estimated-strategy allocation requests incl. non-alias grid | 220,000 |
| Isolated-input fits | 40,000 |
| Population oracle setup MV calls | 12 (6 Gaussian, 2 per other scenario) |
| Failed allocations and isolation fits | 0 / 0 |

These are high-level evaluations and fits; the number of underlying QP calls differs because the robust optimization repeats subproblems and maximum Sharpe may return a corner directly. The 260,000 number excludes the 10,000 grid aliases and does not identify unique numerical weight vectors, nor independent observations. The fixed oracle allocations are reused across windows and repetitions. The 20,000 repetitions are nested within the 4,000 streams.

## 5. Statistical audit of original evidence

Using `--save-replicates`, the independent script replayed all 270,000 raw rows and independently calculated population, training and realized return/volatility/Sharpe, concentration, largest weight, effective assets, utility regret, training-oracle L1 distance, optimism, mean and covariance error. Known oracles were independently calculated by active-set enumeration. Five isolated-input fits per scenario/window (100 mean-only and 100 covariance-only fits) were independently solved; all 40,000 stored isolated-fit metrics were included in distribution checks. Maximum discrepancies were 7.55e−15 for raw Sharpe, 1.96e−14 for effective assets, 1.45e−15 for utility regret and 1.03e−14 for L1. Mean, median, sample SD, type-7 empirical quantiles, paired mean/SD/t interval, pair counts, instability (500 disjoint pairs) and grid statistics agree within 9.8e−15, except strict empirical win/tie probabilities as described below.

A population Sharpe is calculated under known synthetic evaluation moments for each estimated portfolio. Realized Sharpe uses the same allocation on unseen finite 240-month monthly arithmetic returns and has additional ratio-estimation variability. Training Sharpe uses the training data that selected the weights. Across-repetition distributions measure allocation sampling variation and (for realized Sharpe) additional evaluation variation. MCSE = SD(paired differences)/√n estimates simulation uncertainty of the conditional paired mean. The reported interval uses t_(n−1,.975), which is a pointwise large-sample Monte Carlo interval for the conditional mean. It is not a portfolio prediction interval or an interval about real markets. Nested windows and grid share draws, and are correlated; reported tests are pointwise with no multiplicity adjustment. The retrospective grid comparison neither selects nor validates a deployable radius. Independent-sample L1 instability has no chronological interpretation as realized turnover. Effective count is 1/∑w² per allocation, then averaged.

**Original raw-export defect.** R's `write.table` emits about 15 significant digits. At extremely small paired differences, the saved raw values round to equal or change sign, giving 554 differing fields across 288 paired comparisons (576 logged win/tie field rows, including 22 unchanged wins) against the full-precision saved summaries. The largest strict tie difference is 0.207 and largest strict win difference 0.107 across grid comparisons. For Gaussian T=60 robust versus MV, published strict win/tie = .773/.011; rounded raw replay = .760/.036. These are numerical tie artifacts, not economically meaningful distinctions. The exact deterministic summary reproduction confirms the original in-memory strict comparison; the optional raw export cannot reproduce those strict counts. [Original discrepancy evidence](../validation/results/serialization_ties.csv). Exact floating-point wins should be qualified when discussing corner portfolios. No principal mean, CI or concentration claim relies on exact machine-level equality.

## 6. Reproducibility and figures

R 4.2.3 (2023-03-15), macOS x86_64 Darwin 21.6.0, quadprog 1.5-8, shiny 1.8.0, nloptr 2.0.3 (audit only). Original R RNG default Mersenne-Twister/Inversion/Rejection; experiment explicitly L'Ecuyer-CMRG/Inversion/Rejection. `Rscript scripts/run_tests.R` passed all nine original test files. `Rscript experiments/run_experiments.R --save-replicates` in a temporary isolated copy ran all four scenarios, all five windows and all 1,000 repetitions; 260,000 non-alias evaluations and zero failures. Six committed CSVs compared exactly at parsed-value level after excluding runtime and environment metadata (which also matched in R and quadprog version). Rows: 765 sample_size, 3,060 market_stress, 640 method_comparison, 2,970 concentration, 90 parameter_sensitivity, 20 metadata. The maximum experiment gradient gap is 9.476826e−12; maximum sample covariance condition 460.914 and minimum relative eigenvalue .0021696. These are comfortably PD estimates, not evidence about high-dimensional estimators.

`Rscript experiments/plot_results.R` regenerated six PNGs byte-for-byte (`cmp`). All six original images were rendered and visually inspected. The following underlying selections match the audited CSV summaries.

| Figure | Source and verification |
|---|---|
| Estimation error | Gaussian `sample_size`, Markowitz three Sharpe metrics and three allocation distances. Log training axis and appropriate L1 units. |
| Sharpe distributions | Gaussian T=60 `sample_size`; 5/95 whiskers, 25/75 boxes, median and mean explicitly labeled; common Sharpe scale. |
| Paired Sharpe differences | `method_comparison`, Gaussian comparisons across T and four scenarios at T=60; population vs realized; pointwise mean CI and zero line. |
| Sample-size sensitivity | Gaussian `sample_size`, same selected eight methods and common y-scale, log training axis. |
| Parameter heatmap | `parameter_sensitivity`, each λ panel compares same-λ nominal population Sharpe, shared symmetric color scale and explicit pointwise significance mark. |
| Allocation concentration | Gaussian `concentration`, selected methods, largest weight, effective asset count, disjoint-pair L1 and ≥90% probability. Absolute natural scales. |

Figures use categorical positions for paired differences and heatmap, clear labels, continued synthetic subtitle, and appropriate distinction between quantile whiskers and mean CI. Minor presentation limitation: maximum Sharpe is omitted from the eight-method distribution and sensitivity plot selection, though its comparison is in the CSV and text. It is not claimed that these figures include every strategy. Browser smoke remains unverified: chromote installed but `chromote::find_chrome()` reports no Chromium browser. Existing Shiny module tests passed.

## 7. Principal claim verification

All numbers below independently recomputed from per-repetition records. [Machine-readable claim verification](../validation/results/claim_verification.csv).

### Claim 1 — Verified with qualifications

| T | Training Sharpe | Population Sharpe | Realized Sharpe |
|---:|---:|---:|---:|
| 24 | 1.032688 | .358121 | .364063 |
| 60 | .802058 | .381937 | .384668 |
| 240 | .604547 | .421674 | .422508 |

Large training optimism, true utility regret, allocation error and the mean-only versus covariance-only sensitivity provide evidence for estimation-error amplification in this market. Fixed 1/N still has small training optimism because the sample standard deviation in the denominator is random. Markowitz's out-of-sample discrepancy cannot be ascribed entirely to optimization selection because a finite-sample ratio can itself be biased. The fixed benchmark and isolated-input fits support the interpretation, without decomposing the precise contributions.

### Claim 2 — Verified with qualifications

| Scenario | Robust minus MV population | 95% paired MC CI | MCSE | MV Treasury weight | Robust Treasury weight |
|---|---:|---:|---:|---:|---:|
| Gaussian | .021370 | [.019685,.023054] | .000858 | .327947 | .476996 |
| Student-t | .022781 | [.021008,.024554] | .000904 | .310995 | .463281 |
| Risk-off | .085928 | [.081355,.090500] | .002330 | .347936 | .496591 |
| Bond drawdown | −.109053 | [−.114377,−.103730] | .002713 | .329082 | .476605 |

All pairs n=1,000. Treasury expected return is 6% and volatility 7% in risk-off versus −1.5% return and 10% volatility during bond drawdown. Equities have negative means in risk-off and positive means in bond drawdown. A larger Treasury share is consistent with both outcomes, jointly with all other allocation and covariance changes. This explanatory evidence is descriptive, with no causal decomposition of Sharpe differences. The robust objective penalizes total volatility, and hence structural low-volatility preferences depend on covariance. The same loss of advantage in the bond scenario is preserved.

### Claim 3 — Verified with qualifications

Equal weight minus robust, independent paired means and 95% MC intervals. Positive values favor equal weighting.

| T | Population difference (CI) | Realized difference (CI) |
|---:|---|---|
|24| .04365 [.03986,.04744] | .04495 [.03351,.05640] |
|36| .03581 [.03205,.03956] | .03669 [.02555,.04784] |
|60| .02440 [.02081,.02799] | .02851 [.01778,.03924] |
|120| .00985 [.00681,.01290] | .01997 [.00980,.03015] |
|240| −.00732 [−.00976,−.00489] | −.00426 [−.01368,.00517] |

The conditional mean advantages through T=120 are resolved on both population and realized Sharpe at the stated pointwise Monte Carlo level. At T=240 robust leads in population but its realized mean advantage is unresolved. These results are specific to the fixed baseline λ=3, δ=1, synthetic population and estimation design.

### Claim 4 — Verified with qualifications

At Gaussian T=60, mean L1 instability 1.336355 → 1.075084 (500 independent pairs); mean effective assets 1.830824 → 1.978708 (1,000 allocations). Greater concentration occurs in 0, 0, 1, 4 and 8 of the 15 positive-radius settings at T=24,36,60,120,240 respectively (13/75). This is a descriptive grid comparison with correlated cells. Stability and diversification are distinct outcomes, measured by weight distances and squared weights respectively. The experiment contains no realized turnover.

## 8. Identified defects and severity, original implementation

| Severity | Finding and root cause | Consequence |
|---|---|---|
| Major (edge case) | `ellipsoid_worst` uses absolute norm cutoff 1e−13. With w=(.5,.5), μ=(.1,.2), C=diag(1e−28,4e−28), δ=1e12 it returns unchanged μ, reports .13881966 worst return and .01118034 penalty, although w′returned μ=.15. | Returned worst-case mean contradicts the support function for valid small shapes. No research evaluation uses this call. |
| Minor (edge case robustness) | General scalar search stops when interval width ≤ tolerance × max(upper,1). For the same scaled shape, μ and radius with Σ=.03I, it reports gap 1.51e−5 and fails while equivalent rescaled inputs are ordinary. | Explicit failure protects research results but scale invariance is impaired. Specialized experiment solver is unaffected. |
| Major (reproduction of strict wins/ties) | Raw export uses default double serialization at about 15 significant digits, losing last-bit strict comparisons. | Strict win and tie probabilities cannot all be independently reconstructed from its saved raw CSV. The published summary itself reproduced, as did all mean differences. |
| Minor (interpretation) | Strict difference >0 and ==0 count floating-point sign changes for essentially identical allocations. | A reported win percentage may overstate economically distinguishable wins. Keep original strict estimates and qualify any communication about them. |
| Informational | General solver has positive lower t floor and a gap tolerance, rather than exact nonsmooth minimization; known solver domain excludes singular covariance. | Valid numerical approximation with checked failure, as documented. |
| Informational | Four finite synthetic scenarios, post-estimation shift, fixed preferences and pointwise MC intervals; ECOS and browser unavailable. | External validity and independent conic execution remain limited. |

No critical defect was found in the principal research claims. The published Chinese summary in `docs/experimental_findings.md` requires no numerical revision to the four central findings. The separate Rednote article was not supplied, so its exact wording is unverified. If it states that ECOS passed, implies real-world investment profitability or treats small strict win probabilities as economically meaningful, those statements require qualification.

## 9. Limitations

Independent alternative numerical validation is strong conditional evidence, with no executed ECOS solution. The ECOS-specific comparison and sensitivity to ECOS tolerances remain pending. The 307-case suite is representative and does not prove universal numerical accuracy. Full statistical verification of the two isolated fits used a sample of 200 independent re-solves and checked all their raw summaries. Potential cross-platform eigensolver and floating-point differences can change last-bit statistics. R version and platform are recorded. Population markets are synthetic with iid training, a fixed five-asset structure, a single heavy-tail degree of freedom and simplified permanent breaks. The results do not establish real-world market behavior or investment profitability.

## 10. Research summaries

**English.** In the specified five-asset synthetic market, estimated mean–variance allocation displays marked training Sharpe optimism, particularly at short estimation windows. At 60 months the baseline ellipsoidal penalty improves conditional mean population Sharpe by .0214 in the stationary Gaussian market and .0228 under moment-matched Student-t draws, yet trails equal weights. It helps under the chosen risk-off shift and harms under the bond-drawdown shift. Independent-sample allocation instability falls, while 13 of 75 positive-radius grid settings have greater average concentration than same-λ nominal allocation. These estimates are reproducible conditional Monte Carlo quantities, subject to estimation and model assumptions. Independent alternative numerical checks passed on the stated test matrix. ECOS validation is pending.

**简体中文。** 在指定的五类合成资产市场中，经典均值—方差优化在短训练期呈现明显的样本内夏普比率乐观偏差。训练期为 60 个月时，基准椭球稳健优化相对于经典方法的总体夏普比率平均提高 0.0214（高斯情景）和 0.0228（具有相同总体均值及协方差的 Student-t 情景），但仍落后于等权配置。在设定的风险厌恶冲击情景中，该方法表现相对较好；在债券下跌情景中则明显落后。独立样本之间的权重差异下降，但 75 个正半径设定中有 13 个的平均集中度高于同风险厌恶系数的经典组合。结果是可复现的、基于指定合成数据模型的条件蒙特卡洛证据，不能推断真实市场的投资收益。独立数值替代验证通过，ECOS 锥规划交叉验证仍待完成。机器精度范围内的胜负或平局应谨慎解释。

## 11. Corrections and post-audit validation

The original evidence in Sections 1–10 was completed before changing the production implementation. The independent baseline CSV and original raw-export discrepancy CSV are preserved. The smallest corrections were applied to the two general ellipsoid scale issues and the optional raw writer. `ellipsoid_worst` computes a scaled Euclidean norm and normalizes the factor projection for every nonzero computed norm. The scalar search stops with an interval length relative to its upper norm bound. The equivalent tiny-shape and rescaled cases now both converge in 39 iterations to weights (.2717409,.7282591) and objective approximately .103631, with gap 6.23e−10. The returned adverse mean in the counterexample is (.09552786,.18211146), whose portfolio return agrees with .13881966. The raw writer serializes double values with 17 significant digits, retaining exact last-bit differences. Existing experimental assumptions, strict win/tie definitions and original published numerical results are preserved. The relative PSD validation tolerance is 10⁻¹⁰ of spectral scale, larger than machine epsilon; the spectral factor clips accepted negative values and treats very small positive eigenvalues as zero. There is no automatic ridge.

Focused regression assertions cover adverse-mean consistency, shape/radius rescaling and one-ULP raw-export round trips. All nine test files passed before and after correction. The same 307-case independent solver matrix passed again. The additional SLSQP loose accuracy run (1e−9 compared to 1e−12) had max objective difference 2.540e−9 and max weight difference 3.607e−9, without changing the validation outcome. The maximum general and specialized discrepancies remained 3.201e−7 and 3.024e−10 respectively. Maximum feasibility violation was the budget error 7.559e−9; maximum weight difference among existing solvers against SLSQP was 1.438e−6 (maximum L1 4.444e−6). The dense-grid discretization difference was 4.581e−6 in a single weight. Max lifted cone residual was 4.297e−10, from mathematical epigraph construction on a returned SLSQP portfolio. This checks the cone signs and feasibility of the lift. Actual ECOS primal, dual and cone residuals remain unavailable. The largest finite covariance condition in the validation cases was 10⁹. The CSV records per-case execution times, objective scale, actual statuses, independent and reported gaps, and all applicable residuals. [Post-correction solver comparison](../validation/results/solver_comparison.csv).

The second full deterministic reproduction after the changes ran in 209.38 seconds of simulation (Gaussian 94.19, Student-t 38.65, risk-off 38.21, bond-drawdown 38.33), versus 204.82 seconds in the independent original reproduction. Both runs completed 260,000 non-alias evaluations and 40,000 isolated fits with zero failures. Both reproduced every deterministic value in all six saved summary CSVs, and all six PNGs regenerated byte-identically. The independent post-correction statistical check confirmed all 270,000 raw rows, all strict win and tie probabilities, and all other reported statistics, with maximum summary difference 5.33e−15 (excluding the independently computed covariance conditioning diagnostics, max difference 4.84e−13). Max independently recomputed raw Sharpe difference 1.78e−15; max raw budget residual 1.38e−14. The independently evaluated KKT gaps across every estimated method and Gaussian grid row were at most 9.48e−12, and the independently enumerated population oracle weights agree within 3.89e−16. The regression correction affects the raw text representation, while the general solver fixes affect the educational general solver, which the research experiment does not call. The second full experiment verifies these claims directly.

The original strict win percentages now reproduce exactly. For communication about numerical sensitivity, additionally treating absolute paired Sharpe differences ≤10⁻¹² as ties gives the following illustrative population results at T=60. This threshold is a numerical tolerance, not an investment significance criterion or a change to the saved experiment definitions.

| Scenario | Strict robust win / tie | Numerical-tolerance robust win / tie |
|---|---:|---:|
| Gaussian | 77.3% / 1.1% | 75.5% / 4.3% |
| Student-t | 77.9% / 0.6% | 77.1% / 3.5% |
| Risk-off | 87.5% / 0.5% | 86.5% / 2.9% |
| Bond drawdown | 13.6% / 0.6% | 11.8% / 3.2% |

The machine-readable [claim verification](../validation/results/claim_verification.csv) includes these additional sensitivity measures and the unchanged paired means, MCSEs and intervals. The published findings document now qualifies strict wins. No principal research conclusion changes. The original two edge-case defects and raw reproducibility defect are resolved. ECOS validation remains pending, with exact installation and reproduction commands in [validation/README.md](../validation/README.md).

**Executed commands** (repository root unless working directory indicated): `git rev-parse HEAD`, `git status --short`, `git hash-object` for reference files, `Rscript scripts/run_tests.R` (twice), `Rscript validation/run_solver_validation.R` (original and corrected), `Rscript experiments/run_experiments.R --save-replicates` (two independent temporary copies), `Rscript experiments/plot_results.R` (both copies), `cmp` for each generated PNG, and `Rscript validation/audit_experimental_results.R /path/to/isolated/experiments/results` for each reproduction. Environment diagnosis commands and prerequisites appear in Section 1. The final audit branch is `independent-audit-2026-12-20`, from the verified reference. Original audit evidence commit `0591dac740417be73fb04149d22960dc3f49a573`. The subsequent correction commit is linked in the final delivery.
