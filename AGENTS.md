# Repository guidance

- Teach portfolio mathematics with readable R and explicit formulas. Keep calculations in R/, Shiny and plots in modules/, and assertions in tests/.
- Use base R, stats, graphics, grDevices, shiny and quadprog. Optional genuine conic solving is allowed with documented dependencies. Avoid high-level portfolio packages.
- Use arithmetic monthly returns at the input boundary and annualized arithmetic means and covariance for optimization (12 times monthly values). Annual risk-free rate is an arithmetic rate. Document alternative frequencies explicitly.
- Weights sum to one. Long-only is the default, with short selling explicitly enabled where supported. Validate covariance symmetry and positive semidefiniteness. Require positive definiteness when inversion or quadprog needs it. Explicitly disclose any regularization.
- Check solver status and feasibility. Preserve exact boundary weights where possible. Use independent training and evaluation samples, population and realized metrics separately, fixed seeds, and report distributions.
- Cite verified primary references. Do not invent numerical findings or a zero-net-alpha derivation. Document incomplete methods.
- Run Rscript scripts/run_tests.R after changes. Keep module explanations, examples, controls and implementation aligned.

- Keep experimental configurations pre-specified, share training/evaluation draws across methods, retain per-method failure counts and pair denominators, and generate research figures solely from saved experiment data. Document Monte Carlo uncertainty and the limits of synthetic evidence.
