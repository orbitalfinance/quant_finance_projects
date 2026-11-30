# Post-delivery corrections

This project was submitted in January 2024 (deadline 10/01/2024). The corrections below were made after delivery. The original version is available at the git tag [`as-submitted`](https://github.com/orbitalfinance/quant_finance_projects/tree/as-submitted). The PDF report is unchanged and shows the original results.

MATLAB is not available where the corrections were made, so the live script could not be re-run: the outputs saved inside `src/Project.mlx` are still those of the submitted run and will refresh the next time the script is run in MATLAB. The "after" numbers below come from a Python replica of the live script (loading, means, SCC covariance, tangency and market portfolios, implied returns, all Black-Litterman views), run on the original Refinitiv data. With the submitted formulas the replica reproduces every saved output of the live script to the printed precision ($`\mu_{\mathrm{hist}}`$, $`\mu_{\mathrm{exp}}`$, $`\Sigma_{SCC}`$, $`w_{\mathrm{eff}}`$, $`w_{\mathrm{mkt}}`$, $`\Pi`$, `w_new_hist`, `w_new_exp`, `w_new_c2`, `w_new_garch`); the corrections were then applied to it.

All changed lines in `src/Project.mlx` are marked with `% Post-delivery correction: ...`, and a text paragraph before each corrected code block says that it was corrected after delivery. `src/Project_export.m` was regenerated from the corrected live script.

| # | File | Error | Correction | Effect on results |
|---|---|---|---|---|
| 1 | `src/Project.mlx` (Question 7, view 1 with exponential mean) | `w_new_exp` used `Sigma_new` (historical view) and normalised with `PI_new` instead of `PI_new_exp` | Use `Sigma_new_exp` and `PI_new_exp` in both places | The weights now sum to 1 (they summed to 0.6902) |
| 2 | `src/Project.mlx` (Question 7, all four views) | `Omega=P*Sigma_SCC*P'*((1-Certainty)*1/Certainty)`: with two views, `/` collapses the certainties into one least-squares scalar | Per-view diagonal $`\Omega`$, one factor $`(1-c_k)/c_k`$ per view | View 1 changes a lot (long FI, short SO); single-view results unchanged |
| 3 | `src/Project.mlx` (Question 7, PEAK view) | Certainty 0.6 in the code, 40% in the report and in the live-script text | `Certainty_c2=0.4` | PEAK weight 0.9018 becomes 0.8040 |

## 1. Weights of view 1 with the exponential mean

The Black-Litterman portfolio of view 1 with the exponential mean (the one shown in the report) was computed with the posterior covariance of the other view (historical mean), and it was normalised by the sum of a different vector:

```matlab
% before
w_new_exp=round((Sigma_new\PI_new_exp)/sum(Sigma_new\PI_new),4)
% after
w_new_exp=round((Sigma_new_exp\PI_new_exp)/sum(Sigma_new_exp\PI_new_exp),4)
```

The submitted weights sum to 0.6902, so they are not a fully invested portfolio, and they mix the two variants of the view. With only this correction (the $`\Omega`$ of the submitted code kept), the weights are:

| | BWA | FI | MNST | PEAK | RF | SO | Sum |
|---|---:|---:|---:|---:|---:|---:|---:|
| `w_new_exp` as submitted | 0.0093 | 0.2832 | 0.4680 | 0.0112 | 0.0183 | -0.0998 | 0.6902 |
| `w_new_exp`, correction 1 only | 0.0141 | 0.4069 | 0.6646 | 0.0168 | 0.0276 | -0.1299 | 1.0001 |
| `w_new_exp`, corrections 1 and 2 (final) | 0.0205 | 1.1329 | 0.5116 | 0.0245 | 0.0401 | -0.7297 | 0.9999 |

Sums that differ from 1 in the last digit come from rounding the weights to 4 decimals.

## 2. Uncertainty matrix of the views

Each view $`k`$ has a certainty $`c_k \in (0,1)`$, and the uncertainty of the view should be the variance of the view portfolio scaled by $`(1-c_k)/c_k`$:

```math
\Omega = \mathrm{diag}\left( \frac{1-c_1}{c_1}\, \left( P \Sigma P^\top \right)_{11}, \; \dots, \; \frac{1-c_K}{c_K}\, \left( P \Sigma P^\top \right)_{KK} \right)
```

- $`P`$: view matrix (one row per view); $`\Sigma`$: SCC covariance; $`K`$: number of views.

In the submitted code `Certainty` is a row vector, and `(1-Certainty)*1/Certainty` is a MATLAB right division of two row vectors. It returns the single scalar $`x`$ that solves $`x\,c = 1 - c`$ in the least-squares sense, so $`\Omega`$ was the whole matrix $`P \Sigma P^\top`$ (off-diagonal terms included) times one number: 0.8919 for view 1 with the historical mean (certainties 0.1 and 0.6) and exactly 1.0000 with the exponential mean (certainties 0.3 and 0.6). The two views therefore did not get their own confidence.

```matlab
% before
Omega=P*Sigma_SCC*P'*((1-Certainty)*1/Certainty);
% after
Omega=diag(diag(P*Sigma_SCC*P').*((1-Certainty)./Certainty)');
```

The same change was made to `Omega_exp`, `Omega_c2` and `Omega_garch`. For a single view (`Omega_c2`, `Omega_garch`) the two lines give exactly the same number, so the correction there only makes the code consistent.

$`\Omega`$ of view 1 ($`\times 10^{-4}`$; the off-diagonal entry is the MNST / FI-SO term):

| | MNST view | FI - SO view | Off-diagonal |
|---|---:|---:|---:|
| Historical mean, as submitted | 139.49 | 35.73 | 10.06 |
| Historical mean, corrected | 1407.54 | 26.71 | 0 |
| Exponential mean, as submitted | 156.39 | 40.06 | 11.27 |
| Exponential mean, corrected | 364.92 | 26.71 | 0 |

With per-view certainties the MNST view (certainty 0.1 or 0.3) becomes weaker and the FI - SO spread view (certainty 0.6) becomes stronger. The spread view (+0.39% per month) is well above the spread implied by the market (0.22% - 0.12% = 0.10%), so the stronger view builds a large long FI / short SO position.

Black-Litterman weights of view 1:

| | BWA | FI | MNST | PEAK | RF | SO | Sum |
|---|---:|---:|---:|---:|---:|---:|---:|
| Historical mean, as submitted | 0.0093 | 0.2086 | 0.7778 | 0.0112 | 0.0183 | -0.0252 | 1.0000 |
| Historical mean, corrected | 0.0258 | 1.4277 | 0.3845 | 0.0309 | 0.0506 | -0.9195 | 1.0000 |
| Exponential mean, as submitted | 0.0093 | 0.2832 | 0.4680 | 0.0112 | 0.0183 | -0.0998 | 0.6902 |
| Exponential mean, corrected (1 and 2) | 0.0205 | 1.1329 | 0.5116 | 0.0245 | 0.0401 | -0.7297 | 0.9999 |

Posterior expected returns $`\mu_{BL}`$ of view 1 (% per month; the "as submitted" values are not printed in the live script and come from the validated replica):

| | BWA | FI | MNST | PEAK | RF | SO |
|---|---:|---:|---:|---:|---:|---:|
| Implied returns $`\Pi`$ | 0.227 | 0.224 | 0.488 | 0.182 | 0.232 | 0.122 |
| Historical mean, as submitted | 0.529 | 0.456 | 2.059 | 0.353 | 0.468 | 0.202 |
| Historical mean, corrected | 0.346 | 0.381 | 0.825 | 0.222 | 0.324 | 0.098 |
| Exponential mean, as submitted | 0.404 | 0.390 | 1.284 | 0.270 | 0.370 | 0.144 |
| Exponential mean, corrected | 0.375 | 0.398 | 0.995 | 0.241 | 0.346 | 0.109 |

The BWA view (`w_new_garch`) is unchanged: 0.4342, 0.1862, 0.1363, 0.0225, 0.0368, 0.1839 (BWA to SO) before and after, with $`\Omega = 0.0219`$.

## 3. Certainty of the PEAK view

The report and the comment of the live script state that the PEAK view (4% in December 2023) is held with a certainty of 40% ("Supporremo una certezza del 40 %"), but the code used 0.6:

```matlab
% before
Certainty_c2=0.6;
% after
Certainty_c2=0.4;
```

With 40% the uncertainty of the view rises from 0.0046 to 0.0102, so the view pulls less:

| | BWA | FI | MNST | PEAK | RF | SO |
|---|---:|---:|---:|---:|---:|---:|
| `w_new_c2`, certainty 0.6 (as submitted) | 0.0033 | 0.0325 | 0.0238 | 0.9018 | 0.0064 | 0.0321 |
| `w_new_c2`, certainty 0.4 (corrected) | 0.0066 | 0.0649 | 0.0475 | 0.8040 | 0.0128 | 0.0641 |
| $`\mu_{BL}`$ (%), certainty 0.6 | 0.912 | 0.766 | 1.053 | 2.473 | 1.015 | 0.592 |
| $`\mu_{BL}`$ (%), certainty 0.4 | 0.684 | 0.585 | 0.865 | 1.709 | 0.754 | 0.435 |

The portfolio is still concentrated on PEAK, about 80% instead of 90%.

## Errors in the report text

The PDF cannot be changed; the correct values are:

- **Tangency weights (Question 3).** The table in the text gives -0.0163, 0.4373, 0.1822, -0.2839, 0.0042, 0.6766, while Figure 7 and the live script give -0.0166, 0.4380, 0.1827, -0.2825, 0.0042, 0.6741. The replica settles it: the submitted code, which rounds the exponential mean to 4 decimals before using it, gives exactly the Figure 7 values; the table values are obtained exactly when the exponential mean is not rounded, so they come from an earlier version of the code. The values consistent with the submitted code are those of Figure 7. The volatility (5.11%) and expected return (1.47%) in the text are consistent with them (5.111% and 1.469%).
- **View 1 weights (Question 7).** The table shows the as-submitted `w_new_exp` (affected by corrections 1 and 2; the MNST weight is printed 0.4679, the live script shows 0.4680). The corrected weights are in section 2 above.
- **PEAK view (Question 7).** The text states 40% certainty, but the weights shown (PEAK 0.9018) were obtained with 0.6. With 40% the PEAK weight is 0.8040 (section 3).
- **Month of the views.** The assignment asks for views on January 2024; the views are formulated for December 2023 (the report explains the choice, since the data ends in November 2023).
- **RF company name.** RF is called "Regional Financial Corporation" in the report (and in the Question 1 text of the live script); the company is Regions Financial Corporation.
- **Number of views.** The report announces three views ("Le visioni considerate sono tre") but describes two; the third one (BWA, 1.556%) exists only in the live script.

## Not corrected

- **BWA GARCH view.** The third view uses $`Q = 1.556\%`$ for BWA, described as a GARCH projection, but no GARCH model is estimated anywhere in the submitted code: the value is typed in directly (the Python stub meant to produce it was unfinished and is not in the repository). Estimating a GARCH model would be new analysis rather than a correction, so the value is left as it is.
- **Saved outputs of the live script.** They could not be refreshed because MATLAB is not available; they still show the submitted results until the script is run again.
