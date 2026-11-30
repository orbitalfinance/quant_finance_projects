# Post-delivery corrections

The project was submitted in March 2024 (the PDF report was produced on 2 March 2024). The corrections below were made after delivery. The original version is available at the git tag [`as-submitted`](https://github.com/orbitalfinance/quant_finance_projects/tree/as-submitted). The PDF report (`report/report_derivatives_valuation.pdf`) is unchanged and shows the original results.

| # | File | Error | Correction | Effect on results |
|---|---|---|---|---|
| 1 | `src/cap-floor-volatility/Cap&Floor.ipynb` | Choi et al. (2021) denominator used $`\sigma_{SLN}\,\tau`$ instead of the variance $`\sigma_{SLN}^2\,\tau`$ | Denominator set to `1+1/24*sigma_SBN**2*yf` | Choi normal volatilities slightly higher (roughly 0.1% to 4% in relative terms, illustration only); not recomputed, the input workbook is not available |
| 2 | `src/cds-cva/cds excel.xlsx` | "Probabilità Sopravvivenza" table computed $`e^{-n}`$ with $`n`$ the period number | Formulas now use the bootstrapped $`\lambda_1`$, $`\lambda_2`$ | Table and its chart now match the SURV column (5Y survival 0.7195 instead of $`2\cdot10^{-9}`$); hazard rates, upfronts and CVA unchanged |
| 3 | `src/cds-cva/PythonCVA.ipynb` | Monte Carlo used $`10^6`$ draws instead of the 100,000 of the assignment, no seed | `MC = 10**5`, `np.random.seed(42)` | MC CVA -0.7711 becomes -0.7764, 98% CI [-0.7918, -0.7610]; analytic CVA unchanged at -0.7742 |

## 1. Choi et al. (2021) normal-volatility approximation (Ex. 1)

**What was wrong.** The report (section 3.3) and the course slides give the approximation

```math
\sigma_N \simeq \sigma_{SLN}\,\sqrt{\tilde F\,\tilde K}\;\frac{1+\frac{1}{24}\ln^2\left(\tilde F/\tilde K\right)}{1+\frac{1}{24}\,\sigma_{SLN}^2\,\tau}
```

but the function `choi` in the notebook used the volatility instead of the variance in the denominator:

```python
# before
sigma_N=sigma_SBN*np.sqrt(fwd*K)*(1+1/24*(np.log(fwd/K))**2)/(1+1/24*sigma_SBN*yf)
# after
sigma_N=sigma_SBN*np.sqrt(fwd*K)*(1+1/24*(np.log(fwd/K))**2)/(1+1/24*sigma_SBN**2*yf)
```

A markdown cell placed right before the corrected cell states that the correction was made after delivery and that the saved outputs are from the submitted version.

**Why it matters.** The denominator is a small convexity correction. Since $`\sigma_{SLN}`$ is a fraction well below 1, $`\sigma_{SLN}\,\tau`$ is 4 to 20 times larger than $`\sigma_{SLN}^2\,\tau`$, so the submitted code divided by a denominator that was too large and slightly understated the converted normal volatilities.

**Before / after.** The corrected Choi surface **could not be recomputed**: the notebook needs the course workbook `Assignment_FI.xlsm`, which is not available, so the notebook was not executed and its outputs were left as submitted. The Choi table in the report (Fig. 11) is the submitted result.

The ratio between corrected and submitted values is

```math
\frac{\sigma_N^{\mathrm{corr}}}{\sigma_N^{\mathrm{sub}}} = \frac{1+\frac{1}{24}\,\sigma_{SLN}\,\tau}{1+\frac{1}{24}\,\sigma_{SLN}^2\,\tau}
```

and depends only on $`\sigma_{SLN}`$ and $`\tau`$. As an **illustration, not a result**, the table below evaluates it for representative values: shifted-Black volatilities at shift 0.03 are mostly between 5% and 23%, and the forward-period lengths `yf` used in the notebook are 0.5, 1, 2, 3 and 5 years.

| $`\sigma_{SLN}`$ | $`\tau`$ = 0.5y | $`\tau`$ = 1y | $`\tau`$ = 3y | $`\tau`$ = 5y |
|---:|---:|---:|---:|---:|
| 5% | +0.10% | +0.20% | +0.59% | +0.99% |
| 10% | +0.19% | +0.38% | +1.12% | +1.87% |
| 15% | +0.27% | +0.53% | +1.59% | +2.64% |
| 20% | +0.33% | +0.67% | +1.99% | +3.31% |
| 25% | +0.39% | +0.78% | +2.33% | +3.86% |

For example, with $`\sigma_{SLN}=15\%`$ and $`\tau=1`$ the denominator goes from 1.00625 to 1.00094. The corrected normal volatilities would therefore be a few tenths of a percent higher (relative) at short forward periods and up to about 2% to 4% higher for the 20Y, 25Y and 30Y buckets, where $`\tau=5`$. These are relative changes: a Choi value of 0.50% (50 bp) would move to roughly 0.51%. The pattern of outlying cells, which comes from the forward shifted-Black surface, would not change.

## 2. Survival probability table in `cds excel.xlsx` (Ex. 2, Part I)

**What was wrong.** The "Probabilità Sopravvivenza" table (`Foglio2!B46:D66`, also plotted in the workbook chart "Probabilità di sopravvivenza") computed $`e^{-n}`$, with $`n = 1,\dots,20`$ the quarter number in column C, instead of using the bootstrapped default intensities:

```
before   D47:  =EXP(-C47)
after    D47:  =EXP(-$E$8*MIN(C8-$C$7,$C$19-$C$7)/360-$E$34*MAX(C8-$C$19,0)/360)
```

Each row now refers to its quarterly IMM date in the bootstrap tables (rows 8 to 19 for 2023 to 2025, rows 34 to 41 for 2026 and 2027):

```math
Q(t) = \exp\left(-\lambda_1\,\min(t,T_3) - \lambda_2\,\max(t-T_3,0)\right)
```

- $`\lambda_1`$ = `E8` = 6.886%, $`\lambda_2`$ = `E34` = 5.896%: the Solver intensities, left unchanged.
- $`t`$: ACT/360 year fraction from the trade date (20 Dec 2022) to the row's date, the same convention as the INTEGRALE column; $`T_3`$: the same year fraction at 20 Dec 2025, where $`\lambda_1`$ switches to $`\lambda_2`$.

A note describing the correction was added in cell `E46`.

**Why it matters.** $`e^{-n}`$ is not a survival probability of this name (it gives 0.37 after one quarter and about $`2\cdot10^{-9}`$ after five years), so the table and its chart contradicted the bootstrapped curve. The pricing itself (SURV column, premium and protection legs, Solver) was always correct and does not depend on this table.

**How it was recalculated.** Only the 20 formula cells, their cached values, the cached series of the workbook chart and the note cell were changed; every other part of the file (Solver settings, chart, add-in pane, formatting) has the same content as submitted. The new cached values come from a LibreOffice headless recalculation of the corrected workbook. Reading the result back with openpyxl (`data_only=True`) shows that every other cell is unchanged, including $`\lambda_1`$ = 0.06886033199, $`\lambda_2`$ = 0.05895884225 and the fitted upfronts 8.260% (`K19`) and 11.760% (`K41`), and that the corrected table equals the SURV column to within $`5\cdot10^{-16}`$.

**Before / after.**

| Quarter | Date | Before: $`e^{-n}`$ | After: $`Q(t)`$ | SURV column |
|---|---|---:|---:|---:|
| Q1-2023 | 20 Mar 2023 | 0.367879 | 0.982932 | 0.982932 |
| Q2-2023 | 20 Jun 2023 | 0.135335 | 0.965786 | 0.965786 |
| Q3-2023 | 20 Sep 2023 | 0.049787 | 0.948939 | 0.948939 |
| Q4-2023 | 20 Dec 2023 | 0.018316 | 0.932565 | 0.932565 |
| Q1-2024 | 20 Mar 2024 | 0.006738 | 0.916473 | 0.916473 |
| Q2-2024 | 20 Jun 2024 | 0.002479 | 0.900486 | 0.900486 |
| Q3-2024 | 20 Sep 2024 | 0.000912 | 0.884778 | 0.884778 |
| Q4-2024 | 20 Dec 2024 | 0.000335 | 0.869511 | 0.869511 |
| Q1-2025 | 20 Mar 2025 | 0.000123 | 0.854670 | 0.854670 |
| Q2-2025 | 20 Jun 2025 | 0.000045 | 0.839761 | 0.839761 |
| Q3-2025 | 20 Sep 2025 | 0.000017 | 0.825113 | 0.825113 |
| Q4-2025 | 20 Dec 2025 | 0.000006 | 0.810875 | 0.810875 |
| Q1-2026 | 20 Mar 2026 | 0.000002 | 0.799011 | 0.799011 |
| Q2-2026 | 20 Jun 2026 | 8.3e-07 | 0.787062 | 0.787062 |
| Q3-2026 | 20 Sep 2026 | 3.1e-07 | 0.775292 | 0.775292 |
| Q4-2026 | 20 Dec 2026 | 1.1e-07 | 0.763823 | 0.763823 |
| Q1-2027 | 20 Mar 2027 | 4.1e-08 | 0.752647 | 0.752647 |
| Q2-2027 | 20 Jun 2027 | 1.5e-08 | 0.741392 | 0.741392 |
| Q3-2027 | 20 Sep 2027 | 5.6e-09 | 0.730305 | 0.730305 |
| Q4-2027 | 20 Dec 2027 | 2.1e-09 | 0.719501 | 0.719501 |

The hazard rates, fitted upfronts, the CVA and the README figure `figures/cds_hazard_survival.png` (plotted from the SURV column) are not affected.

## 3. Monte Carlo CVA: number of simulations and seed (Ex. 2, Part II)

**What was wrong.** The assignment asks for a 98% confidence interval from 100,000 simulations, and the code comment says 100k, but the code drew $`10^6`$ default times. No random seed was set, so the Monte Carlo figures changed at every run and could not be reproduced.

```python
# before
MC = 10**6
randoms = np.random.uniform(size = MC)
# after
MC = 10**5                # Post-delivery correction: 100,000 simulations as in the assignment (was 10**6)
np.random.seed(42)        # Post-delivery correction: fixed seed for reproducibility
randoms = np.random.uniform(size = MC)
```

**Why it matters.** The confidence interval must refer to the sample size requested by the assignment (with 10 times fewer draws it is about $`\sqrt{10}\approx 3.2`$ times wider), and a fixed seed makes the reported numbers reproducible. The notebook was re-executed in place; two runs give identical output.

**Before / after** (CVA per unit of underlying):

| Quantity | Submitted notebook ($`10^6`$, no seed) | Corrected ($`10^5`$, seed 42) |
|---|---:|---:|
| Analytic CVA (trapezoidal rule) | -0.7742 | -0.7742 |
| Monte Carlo CVA | -0.7711 | -0.7764 |
| 98% CI, lower bound | -0.7759 | -0.7918 |
| 98% CI, upper bound | -0.7662 | -0.7610 |
| CI width | 0.0097 | 0.0308 |

The analytic CVA (-0.7742120) lies inside both intervals.

## Errors in the report text

These inconsistencies are only in the PDF report, which is kept as submitted.

- **Ex. 3, order-of-convergence tables with swapped labels.** The table introduced as the comparison with the Black-Scholes reference value lists the orders 1.0460, 0.9802, 0.9970, 1.0051, and the table introduced as the case where the reference is not known lists 2.3628, -0.9822, 2.0802, 0.6951, 1.7136 (Crank-Nicolson). In the notebook (`progettoMarazzina.ipynb`, cells 6 and 7) it is the other way round: the orders computed against the Black-Scholes price $`\log_2\left|(u_N-u)/(u_{2N}-u)\right|`$ are 2.3628, -0.9822, 2.0802, 0.6951, 1.7136, and the orders from three successive grids $`\log_2\left|(u_N-u_{2N})/(u_{2N}-u_{4N})\right|`$ are 1.0460, 0.9802, 0.9970, 1.0051. The comment that follows the tables ("varies greatly as N changes, at least in the case where the real value is unknown") inherits the swap: the oscillating orders are the ones measured against the known Black-Scholes price, while the estimate without a reference is close to 1.
- **Ex. 2, Monte Carlo CVA.** The report gives a Monte Carlo CVA of -0.7804 with 98% CI [-0.7959, -0.7650]. These numbers come from a run that cannot be reproduced, because no seed was set; the submitted notebook's saved run shows -0.7711 with CI [-0.7759, -0.7662]. The reproducible corrected values are -0.7764 and [-0.7918, -0.7610] (correction 3).
- **Ex. 2, number of simulations.** The report states that 100,000 realizations were simulated, while the submitted code used $`10^6`$. The corrected code uses 100,000, as the report and the assignment say.

## Not corrected

- The Choi et al. (2021) surface in `Cap&Floor.ipynb` and in the report was not recomputed after correction 1, because the input workbook `Assignment_FI.xlsm` is not available. The code is corrected; the numbers are not.
- `src/digital-put-pde/progettoMarazzina.ipynb` has no code errors and was not changed.
