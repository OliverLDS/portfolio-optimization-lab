# Experimental findings

Synthetic Monte Carlo evidence from the portfolio optimization laboratory. All reported estimates come from the CSV files in [experiments/results](../experiments/results/). The complete pre-specified design and reproduction commands are in [experiments/README.md](../experiments/README.md).

## Design and execution

| Item | Configuration |
|---|---|
| Assets | Five synthetic assets, baseline moments in [data/README.md](../data/README.md) |
| Training months | 24, 36, 60, 120, 240 |
| Independent evaluation | 240 monthly observations |
| Repetitions | 1,000 per scenario and training window |
| Baseline preferences | λ = 3, δ = 1, α = 0.5, annual arithmetic rf = 2% |
| Parameter sensitivity | λ ∈ {1, 3, 5}, δ ∈ {0, 0.5, 1, 2, 3, 4} at every training size, Gaussian market |
| Scenarios | Gaussian, Student-t with 5 degrees of freedom and matched moments, risk-off regime shift, bond-drawdown regime shift |
| Seeds | 20261220, 20261221, 20261222, 20261223 in scenario order, L'Ecuyer-CMRG, one stream per repetition |
| Constraint set | Fully invested, long-only |
| Portfolio measures | Arithmetic annualized mean, volatility and Sharpe; concentration, max weight, effective assets, independent-pair instability |

The matrix contains 4,000 independent simulation streams and 20,000 scenario/window repetitions because the five training windows are nested within each stream. The nine baseline methods account for 180,000 portfolio evaluations. The 90 grid configurations account for 90,000 evaluations, including 10,000 allocations reused from baseline Markowitz and ellipsoidal fits. There are therefore **260,000 distinct portfolio evaluations** and an additional 40,000 isolated-input fits. The equal-weight allocation and population oracle are evaluations of fixed portfolios rather than numerical optimization calls. All completed with zero failures. Each primary pair has 1,000 observed differences, and instability is computed from 500 independent pairs per configuration.

The baseline methods include the seven requested comparisons, maximum Sharpe, and the evaluation-population mean–variance oracle. The latter is an upper bound on true MV utility at λ = 3, while maximum Sharpe solves a different objective.

The initial educational simulation took 8.49 seconds for 200 repetitions at T = 60. A 20-repetition pilot of the complete matrix took approximately 4.3 seconds of simulation time. A specialized proportional-ellipsoid solver with a reused Cholesky factor and an independently checked gradient bound made the full 1,000-repetition grid feasible. The second full simulation ran in 209.1 seconds (Gaussian 96.5, Student-t 37.0, risk-off shift 37.0, bond drawdown 38.6). It reproduced every previously saved performance, paired and parameter summary exactly, as well as every original concentration statistic. The rerun added per-asset allocation and covariance-conditioning diagnostics. The optional raw CSV writer was exercised on the pilot, and a paired statistic was independently recalculated from the saved per-repetition values. Measured timings and numerical diagnostics are in [experiment_metadata.csv](../experiments/results/experiment_metadata.csv).

## 1. Estimation error amplification

**The error-amplification phenomenon is reproduced within the stationary Gaussian market.** The optimization chooses weights that exploit noise in estimated means and covariance. Its training Sharpe overstates population Sharpe, especially with few observations. The true allocation and true utility are available here because the population is known.

| Training months | Markowitz training Sharpe | Population Sharpe | Realized Sharpe | Training minus population | L1 distance to population MV weights |
|---:|---:|---:|---:|---:|---:|
| 24 | 1.033 | 0.358 | 0.364 | 0.675 | 1.247 |
| 36 | 0.922 | 0.367 | 0.372 | 0.555 | 1.184 |
| 60 | 0.802 | 0.382 | 0.385 | 0.420 | 1.097 |
| 120 | 0.684 | 0.400 | 0.394 | 0.284 | 0.974 |
| 240 | 0.605 | 0.422 | 0.423 | 0.183 | 0.827 |

All values are means across 1,000 repetitions. The population MV oracle's Sharpe is 0.4884 at λ = 3. The mean true MV utility regret falls from 0.0257 at T = 24 to 0.0076 at T = 240 in annual utility units.

Isolating the two estimation inputs strengthens the interpretation. At T = 24, mean-only distortion produces mean L1 distance 1.229, whereas covariance-only distortion produces 0.531. At T = 240 these distances are 0.817 and 0.161. The result is conditional on the synthetic population, utility and constraints. It does not imply a general fixed ratio of sensitivity to different inputs.

The fixed 1/N portfolio has no allocation-estimation error. Its training-minus-population Sharpe is only 0.020 at T = 24 and 0.012 at T = 240, compared with 0.675 and 0.183 for estimated MV. The small fixed-weight optimism can arise from finite-sample estimation of the Sharpe ratio itself.

![Training optimism and input-specific allocation error](../experiments/figures/estimation_error.png)

Source data: [sample_size.csv](../experiments/results/sample_size.csv), metrics in_sample_sharpe, population_sharpe, realized_sharpe, sharpe_optimism and training_oracle_L1, mean_only_L1, covariance_only_L1.

## 2. Paired method comparisons

The following table uses the stationary Gaussian market at T = 60. The CI is for the paired mean **population** Sharpe difference against nominal Markowitz. Realized means use 240 independent observations, with the same evaluation draw for each portfolio.

| Method | Mean population Sharpe | Mean realized Sharpe | Population difference vs MV (95% MC CI) | Population win probability |
|---|---:|---:|---:|---:|
| Markowitz | 0.3819 | 0.3847 | Reference | — |
| 1/N | 0.4277 | 0.4315 | +0.0458 [0.0421, 0.0494] | 79.5% |
| GMV | 0.4062 | 0.4046 | +0.0243 [0.0202, 0.0284] | 62.8% |
| Maximum Sharpe | 0.3883 | 0.3892 | +0.0063 [0.0038, 0.0089] | 56.7% |
| Covariance shrinkage | 0.3841 | 0.3874 | +0.0022 [0.0013, 0.0031] | 58.3% |
| Black–Litterman | 0.4454 | 0.4476 | +0.0635 [0.0599, 0.0672] | 88.0% |
| Box robust | 0.3616 | 0.3601 | −0.0203 [−0.0239, −0.0167] | 48.4% |
| Ellipsoid robust | 0.4033 | 0.4030 | +0.0214 [0.0197, 0.0231] | 77.3% |
| Oracle MV | 0.4884 | 0.4885 | +0.1065 [0.1028, 0.1101] | 100% |

The Black–Litterman result reflects this particular pre-specified equilibrium prior and relative view. Its performance cannot establish the superiority of an arbitrary view-based model. Box robustness is more pessimistic for coordinate errors, and underperforms nominal Markowitz in this stationary configuration. The long-only maximum-Sharpe portfolio maximizes training Sharpe rather than the fixed-λ utility. Its realized difference at T = 60 is +0.0045 with CI [−0.0007, 0.0097], so a positive population difference does not imply a resolved realized advantage.

Win probabilities above count strict positive floating-point differences. In a numerical sensitivity check treating absolute Sharpe differences of at most 10⁻¹² as ties, the Gaussian T = 60 ellipsoid-versus-Markowitz population win probability is 75.5% instead of 77.3%, with 4.3% numerical ties. The mean difference and its confidence interval remain the reported values. See the [independent audit](independent_audit.md) for the calculation and raw-export precision correction.

Distributional information at T = 60 for the three main strategies follows. The population standard deviation reflects different estimated allocations. The realized standard deviation additionally includes evaluation-sample noise.

| Method | Population median / SD | Population 5th–95th percentile | Realized median / SD | Realized 5th–95th percentile |
|---|---|---|---|---|
| Markowitz | 0.390 / 0.059 | 0.231–0.468 | 0.382 / 0.227 | 0.004–0.752 |
| 1/N | 0.428 / 0.000 | 0.428–0.428 | 0.437 / 0.227 | 0.062–0.805 |
| Ellipsoid robust | 0.413 / 0.058 | 0.286–0.476 | 0.400 / 0.227 | 0.005–0.766 |

![Population and independently evaluated Sharpe distributions](../experiments/figures/sharpe_distributions.png)

### Robust versus Markowitz and 1/N across training windows

| Training months | Robust minus MV population (95% CI) | Win probability | Robust minus MV realized (95% CI) | Robust minus 1/N population (95% CI) |
|---:|---|---:|---|---|
| 24 | +0.0259 [0.0236, 0.0283] | 75.6% | +0.0225 [0.0173, 0.0277] | −0.0436 [−0.0474, −0.0399] |
| 36 | +0.0248 [0.0228, 0.0268] | 77.4% | +0.0226 [0.0180, 0.0271] | −0.0358 [−0.0396, −0.0321] |
| 60 | +0.0214 [0.0197, 0.0231] | 77.3% | +0.0184 [0.0143, 0.0224] | −0.0244 [−0.0280, −0.0208] |
| 120 | +0.0181 [0.0168, 0.0194] | 79.3% | +0.0173 [0.0141, 0.0205] | −0.0099 [−0.0129, −0.0068] |
| 240 | +0.0134 [0.0124, 0.0143] | 78.0% | +0.0133 [0.0107, 0.0159] | +0.0073 [0.0049, 0.0098] |

Nominal estimated Markowitz underperforms 1/N on mean population Sharpe at all five windows. The 1/N advantage falls from +0.0696 at T = 24 to +0.0060 at T = 240. Ellipsoid robustness improves upon Markowitz at each window under these fixed settings, but 1/N has higher mean population Sharpe through T = 120. At T = 240 the robust-minus-1/N realized difference is only +0.0043, CI [−0.0052, 0.0137]. Thus its population advantage at that setting is distinguishable from zero Monte Carlo error, whereas the realized advantage is unresolved.

At T = 60, the robust portfolio's mean population return is 5.33% and mean population volatility 8.29%, compared with 6.03% and 10.58% for nominal MV. The gain in mean Sharpe occurs alongside a reduction in return and risk, consistent with the added risk penalty. Means of ratios and ratios of means are distinct statistics.

![Sample-size sensitivity](../experiments/figures/sample_size_sensitivity.png)

Source data: [method_comparison.csv](../experiments/results/method_comparison.csv), [sample_size.csv](../experiments/results/sample_size.csv). Both population and realized paired confidence intervals and empirical win probabilities are available for every method.

## 3. Radius and risk-aversion sensitivity

The proportional ellipsoidal objective used here is

```text
maximize μ̂′w − λ w′Σ̂w − δ√(12/T)√(w′Σ̂w)
```

The last term penalizes volatility. Its strength depends jointly on δ, training size and λ. δ = 0 recovers nominal mean–variance exactly; all 15 zero-radius cells have zero paired differences and 100% ties, for both population and realized Sharpe.

For the 75 positive-radius settings in the Gaussian factorial grid:

| Comparison | Positive CI | Negative CI | CI includes zero |
|---|---:|---:|---:|
| Population Sharpe vs same-λ nominal MV | 74 | 0 | 1 |
| Realized Sharpe vs same-λ nominal MV | 73 | 0 | 2 |
| Population Sharpe vs 1/N | 17 | 54 | 4 |
| Realized Sharpe vs 1/N | 6 | 54 | 15 |

The pointwise 95% Monte Carlo intervals are descriptive. These counts do not adjust for testing multiple, correlated configurations.

At T = 24, every positive-radius setting loses to 1/N on mean population Sharpe, despite the improvements relative to nominal MV. At T = 240 and λ = 5, the population improvement at δ = 4 is +0.0004, CI [−0.0011, 0.0019], and the realized improvement is −0.0005, CI [−0.0053, 0.0043]. Increasing the penalty does not monotonically increase performance. With λ = 5 and T = 240, δ = 2 yields mean population Sharpe 0.4431 compared with 0.4392 at δ = 0 and 0.4396 at δ = 4. These are retrospective descriptions of the pre-specified grid, with no selected or recommended radius.

![Radius and risk-aversion grid](../experiments/figures/parameter_heatmap.png)

Source data: [parameter_sensitivity.csv](../experiments/results/parameter_sensitivity.csv).

## 4. Stress tests and model misspecification

At T = 60 and the baseline λ = 3, δ = 1:

| Market | Robust population Sharpe | Population difference vs MV (95% CI) | Population difference vs 1/N (95% CI) | Robust minus MV realized (95% CI) |
|---|---:|---|---|---|
| Gaussian | 0.4033 | +0.0214 [0.0197, 0.0231] | −0.0244 [−0.0280, −0.0208] | +0.0184 [0.0143, 0.0224] |
| Student-t (ν = 5) | 0.4046 | +0.0228 [0.0210, 0.0246] | −0.0231 [−0.0265, −0.0197] | +0.0221 [0.0178, 0.0264] |
| Risk-off shift | 0.0158 | +0.0859 [0.0814, 0.0905] | +0.2631 [0.2500, 0.2761] | +0.0878 [0.0826, 0.0930] |
| Bond-drawdown shift | 0.0935 | −0.1091 [−0.1144, −0.1037] | −0.2994 [−0.3141, −0.2846] | −0.1100 [−0.1164, −0.1036] |

The Student-t case retains the same population moments, so it investigates heavier-tailed sampling error. The robust advantage relative to nominal MV persists at every T, but it still underperforms 1/N in the short-window stationary setting. The ellipsoidal mean shape is a moment-based heuristic under heavy tails, not an exact Gaussian confidence region.

The two shifts change the true evaluation population. In the risk-off experiment, the lower-volatility Treasury asset performs comparatively well while equities decline. The added volatility penalty improves mean Sharpe relative to nominal MV and 1/N. GMV performs even better in this chosen shift, with mean population Sharpe 0.2443 at T = 60. In the bond-drawdown experiment the same defensive tilt is costly: 1/N has mean population Sharpe 0.3929, nominal MV 0.2026 and the robust allocation 0.0935. At T = 60, the robust portfolio allocated a mean 49.66% to Treasuries in the risk-off experiment, compared with 34.79% for nominal MV. In the bond-drawdown experiment the corresponding weights were 47.66% and 32.91%. The portfolio composition is selected from training observations before either evaluation shift. The robust-vs-MV population win probability is 87.5% in the risk-off shift and 13.6% in the bond-drawdown shift at T = 60. The sign of the relative result persists at all five T in each shift.

These counterexamples distinguish sampling uncertainty from changes in the return distribution. A robust mean-estimation penalty cannot guarantee protection against future shifts that favor different assets.

![Paired Sharpe differences and stress tests](../experiments/figures/paired_sharpe_difference.png)

Source data: [market_stress.csv](../experiments/results/market_stress.csv), [method_comparison.csv](../experiments/results/method_comparison.csv). Parameters for both shifts are specified in [configurations.R](../experiments/configurations.R).

## 5. Stability and concentration

Means in the Gaussian scenario. The last column is the proportion of allocations with one asset occupying at least 90% of the portfolio. Instability uses 500 disjoint independent training pairs.

| T | Method | Max weight | Sum of squared weights | Effective assets | L1 instability | ≥90% in one asset |
|---:|---|---:|---:|---:|---:|---:|
| 24 | Markowitz | 0.783 | 0.714 | 1.551 | 1.474 | 35.6% |
| 24 | Ellipsoid robust | 0.708 | 0.617 | 1.793 | 1.199 | 18.9% |
| 60 | Markowitz | 0.698 | 0.613 | 1.831 | 1.336 | 21.3% |
| 60 | Ellipsoid robust | 0.660 | 0.555 | 1.979 | 1.075 | 9.9% |
| 240 | Markowitz | 0.591 | 0.483 | 2.254 | 1.070 | 3.5% |
| 240 | Ellipsoid robust | 0.592 | 0.474 | 2.274 | 0.856 | 1.5% |
| All | 1/N | 0.200 | 0.200 | 5.000 | 0.000 | 0.0% |

Ellipsoid robustness reduces allocation instability in these baseline comparisons and reduces the frequency of extreme single-asset allocations. Nonetheless, it often remains highly concentrated. At T = 60 its largest weight averages 66.0% and its effective asset count is about 1.98 out of five. The mean largest weight at T = 240 is slightly higher than nominal MV even as the mean sum of squared weights is lower.

More stability does not necessarily imply more diversification. Across the 75 positive-radius grid cells, 13 have **higher** mean concentration than their same-λ nominal comparator. At T = 240 and λ = 5, increasing δ from 0 to 4 reduces mean L1 instability from 0.771 to 0.385, while concentration rises from 0.472 to 0.539. GMV is also relatively stable at T = 240 (L1 instability 0.149) with only 1.57 effective assets. Equal weights provide the most even nominal allocation but are not equal-risk weights.

![Concentration and independent-sample instability](../experiments/figures/allocation_concentration.png)

Source data: [concentration.csv](../experiments/results/concentration.csv), [parameter_sensitivity.csv](../experiments/results/parameter_sensitivity.csv).

## 6. Mathematical and numerical audit

- **Shared sampling:** the educational simulator shares estimated training and independent evaluation moments within each repetition and keeps population performance separate. The research runner additionally nests training windows and reuses random draws across the entire pre-specified grid. Tests reconstruct the first draw directly and compare the results, including the same 1/N realized Sharpe across training sizes.
- **Annualization and preferences:** arithmetic annual means and covariance equal 12 times monthly values, volatility scales by √12 and rf = 0.02 is annual. Every estimated strategy is fully invested and long-only. Nominal and robust fixed-λ methods use the same risk preference. GMV and maximum Sharpe intentionally solve different objectives. Evaluation observations never enter estimation, fitting or parameter choice.
- **Maximum Sharpe:** the homogeneous positive-excess QP is valid for a positive excess opportunity and positive definite covariance. Its excess vector is now scaled before optimization to avoid an artificially huge auxiliary vector as excess returns approach zero. If all excess returns are nonpositive, the triangle inequality proves that the best individual risky asset attains the maximum ratio; identically zero excess returns use equal weights. Tests compare positive, negative, zero and near-zero excess cases against an independent fine two-asset grid. The unrestricted tangency formula retains its positive-normalization requirement.
- **Covariance:** the sample covariance may be singular when observations are inadequate or assets are collinear. Strictly convex QP methods explicitly reject matrices at or below the positive-definiteness tolerance (relative spectral threshold 10⁻¹⁰). A singular test estimate demonstrates that 1/N and valid diagonal shrinkage can succeed while nominal, maximum Sharpe and ellipsoid optimizations retain failures. No hidden ridge is applied. Across the 20,000 training covariance estimates, none crossed the rejection threshold. The largest spectral condition number was 460.91 (Student-t, T = 24), and the smallest relative eigenvalue was 0.00217. Thus the completed experiment does not test the high-dimensional near-singular regime, which is addressed by the injected failure and near-singularity tests.
- **Robust numerical method:** the proportional-shape root solve follows from the convex scalar norm representation. A supporting-hyperplane gap independently checks the optimum on the simplex. Tests compare 72 estimated-input/radius/risk-aversion combinations against the general scalar/QP implementation, including δ = 0. The maximum observed certified gradient gap was 9.48 × 10⁻¹², below the 10⁻⁷ acceptance bound. The subsequent [hosted validation](hosted_validation.md) independently executed and verified all 911 actual ECOS SOCP solves, including the production wrapper.
- **Reporting:** every successful method's metric distribution is saved. Failures retain their messages and NA portfolio slots. Pairwise counts and confidence intervals use finite matched outcomes. The full matrix produced no failed or nonconverged allocations or auxiliary fits.

All nine test files passed, including saved-output schema, coverage, paired CI arithmetic, zero-radius equality, and per-asset allocation sums. The research artifacts are generated by the saved CSVs, using [plot_results.R](../experiments/plot_results.R).

## 7. Conclusions and claim boundaries

| Claim | Assessment in these experiments |
|---|---|
| Estimated Markowitz amplifies estimation errors, particularly in short samples. | Supported by training optimism, isolated mean sensitivity, instability and true-utility regret. |
| 1/N can outperform estimated optimization. | Supported. It beats baseline nominal MV in mean population Sharpe in all five Gaussian windows and beats the baseline ellipsoid through 120 months. |
| Ellipsoidal robustness consistently beats nominal MV or 1/N. | Qualified for nominal MV in the stationary settings, contradicted as a general statement by the bond-drawdown shift and underperformance against 1/N. |
| Robust portfolios are always more diversified. | Contradicted. The radius grid includes increased concentration alongside greater stability, and high single-asset weights remain possible. |
| One parameter setting is generally optimal, or one simulation proves investment profitability. | Unsupported. The outcomes depend on the population, estimation period, objective, uncertainty shape, radius, risk aversion and regime. |

The independent study makes no attempt to reproduce the LinkedIn author's particular Sharpe ratios. The original data-generating process and random seed were unavailable, and the supplied LinkedIn page was inaccessible during the review. The empirical findings here arise exclusively from the documented synthetic model.

### 简要研究结论

在五类合成资产、每种设定 1,000 次蒙特卡洛模拟中，训练期为 24 个月时，马科维茨组合的平均样本内夏普比率为 1.033，而基于真实总体参数计算的平均夏普比率仅为 0.358。训练期为 60 个月时，椭球稳健优化相对于经典均值—方差优化的总体夏普比率平均提高 0.0214，95% 蒙特卡洛置信区间为 [0.0197, 0.0231]，但仍落后于等权组合。在股票下跌情景中稳健策略表现相对较好，而在债券下跌情景中则明显落后。稳健性也不等于分散化：某些参数设定下，权重更稳定但集中度反而上升。这些是合成市场中的统计证据，不能据此推断真实市场的投资收益。

## Reproducibility and limitations

All inputs, random streams, comparison sets and numerical tolerances are explicit. The Monte Carlo CIs quantify numerical statistical uncertainty in the conditional simulation mean, not uncertainty about the true financial market. The Student-t simulation uses a fixed tail parameter and no serial dependence, volatility clustering or changing conditional means. Regime shifts are simplified permanent breaks between training and evaluation. No cross-validation, real market data, trading costs or rebalancing are modeled. The number of assets and candidate populations are limited, so external validity remains an open research question. The independent ECOS and live-browser Shiny checks completed on a hosted runner. See [hosted validation](hosted_validation.md) for the tested environment and evidence.

For theoretical context, see [verified academic references](references.md), particularly Michaud (1989), DeMiguel, Garlappi and Uppal (2009), and Goldfarb and Iyengar (2003).
