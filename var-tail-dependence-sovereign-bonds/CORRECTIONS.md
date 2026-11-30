# Post-delivery corrections

This project was submitted on 1 May 2024 (date of the report). The corrections below were made after delivery. The original version is available at the git tag [`as-submitted`](https://github.com/orbitalfinance/quant_finance_projects/tree/as-submitted). The PDF report is unchanged and shows the original results.

All corrections are in the Python notebook `src/TDA_new.ipynb`; the Excel/VBA VaR workbooks are unchanged. Every changed line is marked with `# Post-delivery correction: ...` and a short markdown note above each corrected cell says what was changed. The notebook was re-executed end to end after the corrections (pandas 2.3), so all its saved outputs are current; it was also run end to end with pandas 3.1 without errors. The "before" values come from the outputs saved in the submitted notebook (reproduced exactly by re-running the submitted code: the 55 printed optimal thresholds and the heatmap values match), the "after" values from the re-executed notebook.

| # | File | Error | Correction | Effect on results |
|---|---|---|---|---|
| 1 | `src/TDA_new.ipynb` (`upp_tdc`, `emp_cop_biv_upp`, `upp_tdc_biv`) | Upper TDC and upper tail copula built from $`2u-1+\hat{C}_n(1-u,1-u)`$ with the theoretical margins $`1-u`$ instead of the empirical ones; the notebook itself noted that the upper tail copula "does not give a correct result" | Count the joint exceedances $`\hat{F}_{X,n} > 1-u`$, $`\hat{F}_{Y,n} > 1-u`$ directly and divide by $`nu`$ | At $`u = 0.1`$ every upper TDC rises by $`1/(nu) = 0.036`$ (one value was negative); the estimator now equals `pycop` exactly at every threshold $`u = i/n`$ |
| 2 | `src/TDA_new.ipynb` (PIGS & Italy TDC heatmap) | Titled *Empirical upper TDCs matrix, u=0.1* but showed optimal-plateau **lower** TDCs | Computes the empirical upper TDC at $`u = 0.1`$ (new argument `metodo` of `tdc_matrix`) | Heatmap values change: cross-country mean 0.412 to 0.497, Greece 1Y vs Ireland 1Y 0.197 to 0.436 |
| 3 | `src/TDA_new.ipynb` (tail copula 3D plot) | Titled *Upper tail copula* but plots $`\hat{\Lambda}_L`$ (`low_tdc_biv`) | Title *Lower tail copula*, file `lowcop.png` | Label only, no number changes |
| 4 | `src/TDA_new.ipynb` (three TDC matrices) | `pd.DataFrame(0, ...)` is integer and is then filled with floats, which raises a `TypeError` with pandas 3 | Initialise with `0.0` | None; the notebook now runs on pandas 2 and 3 |
| 5 | `src/TDA_new.ipynb` (`indicator`, used by `emp_cop`, `low_tdc`, `emp_cop_biv`) | Strict `<`: at a grid threshold $`u = i/n`$ the lower empirical copula counted only the $`i-1`$ lowest ranks | `<=`, as in the definition of $`\hat{C}_n`$ | None on its own (no threshold used in the submitted notebook falls on the grid $`i/275`$); the hand-coded lower TDC now equals `pycop` at $`u = i/n`$ |
| 6 | `src/TDA_new.ipynb` (*TDC al variare di i* curve) | Threshold $`u = i/276`$ (number of spread levels) for a TDC computed on 275 spread changes, so the point labelled $`i`$ used $`i-1`$ observations | $`u = i/n`$ with $`n`$ = `len(spreads1)` = 275 | Curve changes at small $`i`$ (i = 5: 0.201 to 0.600); plateau mean ($`i`$ = 15 to 55) 0.460 to 0.470; printed $`18/n`$ 0.0652 to 0.0655 |

## 1. Empirical upper TDC and upper tail copula

The upper TDC at threshold $`u`$ is the probability that both variables are in their upper tail, divided by $`u`$:

```math
\hat{\lambda}_U(u) = \frac{1}{u}\,\hat{P}_n\left( U > 1-u,\ V > 1-u \right) = \frac{1}{nu} \sum_{j=1}^{n} \mathbb{1}\left\{ \hat{F}_{X,n}(X_j) > 1-u \right\} \mathbb{1}\left\{ \hat{F}_{Y,n}(Y_j) > 1-u \right\}
```

- $`n = 275`$: monthly spread changes; $`\hat{F}_{X,n}, \hat{F}_{Y,n}`$: empirical margins (rank divided by $`n`$)
- $`\hat{\Lambda}_U(x,y)`$ is the same count with thresholds $`1-xt`$ and $`1-yt`$, divided by $`nt`$

The submitted code wrote this probability by inclusion-exclusion, $`1 - 2(1-u) + \hat{C}_n(1-u,1-u)`$, but with the theoretical margin $`1-u`$. With an empirical copula the margins are step functions: the share of observations with rank below $`1-u`$ is not $`1-u`$ (at $`u = 0.1`$ it is 247/275 = 0.898, not 0.9), so the result is shifted by $`O(1/(nu))`$ and can become negative. In the tail copula the same error is divided by a small $`t`$, which is why the notebook flagged it as not correct. Both functions now count the joint exceedances directly, symmetric to the lower versions:

```python
# before (upp_tdc)
cop=(2*u-1+emp_cop(spreads1,spreads2,1-u)/len(spreads1))
TDC=cop/u
# after
cop=0
for j in range(0,len(spreads1)):
    cop=cop+(1 if ecdf(spreads1, j) > 1-u else 0)*(1 if ecdf(spreads2, j) > 1-u else 0)
TDC=cop/(len(spreads1)*u)

# before (upp_tdc_biv)
cop=(x+y-(1-emp_cop_biv_upp(spreads1,spreads2,x,y,tres)/len(spreads1))/tres)
# after (emp_cop_biv_upp now counts U > 1-x*tres and V > 1-y*tres)
cop=emp_cop_biv_upp(spreads1,spreads2,x,y,tres)/(len(spreads1)*tres)
```

Checks on all 231 pairs of the 22 bonds: at $`u = 0.1`$ the corrected value is exactly $`1/27.5 = 0.036`$ above the submitted formula for every pair (the submitted formula gave -0.036 for Germany 5Y vs Ireland 1Y); at the grid thresholds $`u = i/n`$ ($`i`$ = 10, 20, 27, 28, 40) it equals `pycop`'s `UTDC(1-u)` to machine precision.

In the submitted notebook these upper functions were defined but not used for any output (the `upp_tdc` call in `tdc_matrix` was commented out and `upp_tdc_biv` was never called), so this correction changes the outputs only through correction 2. Upper tail copula of Ireland 5Y vs Italy 7Y at the notebook threshold $`t = 0.0836`$:

| $`(x, y)`$ | $`\hat{\Lambda}_U`$ submitted formula | $`\hat{\Lambda}_U`$ corrected | $`\hat{\Lambda}_L`$ (unchanged) |
|---|---:|---:|---:|
| (0.1, 0.1) | -0.017 | 0.043 | 0.000 |
| (0.7, 0.7) | 0.139 | 0.217 | 0.391 |
| (1.3, 1.3) | 0.426 | 0.435 | 0.565 |
| Minimum on the 15 x 15 grid | -0.030 | 0.043 | 0.000 |

## 2. PIGS and Italy heatmap: upper TDC instead of optimal lower TDC

The heatmap *Empirical upper TDCs matrix: PIGS & Italia, u=0.1* (saved as `TDCmat_pigi_upp.png`) called `tdc_matrix`, whose only active branch was the optimal-plateau **lower** TDC, so it showed lower TDCs with a different threshold for each pair. The report text and Figure 12 refer to the empirical upper TDC at $`u = 0.1`$, so the cell now computes that:

```python
# before
TDC_matrix_PIGI.iloc[:,:]=tdc_matrix(spreads_diff_pigi,u)
# after (tdc_matrix has a new argument metodo, default unchanged)
TDC_matrix_PIGI.iloc[:,:]=tdc_matrix(spreads_diff_pigi,u,metodo="emp_upper")
```

The global heatmap (*Optimal plateau formulation: Lower TDC Matrix*) was already labelled correctly and is unchanged.

| Pair | Submitted heatmap (optimal lower) | Report Figure 12 (`pycop`, upper) | Corrected (empirical upper) |
|---|---:|---:|---:|
| Greece 1Y vs Greece 5Y | 0.861 | 0.945 | 0.945 |
| Greece 1Y vs Greece 10Y | 0.756 | 0.836 | 0.800 |
| Portugal 5Y vs Portugal 10Y | 0.735 | 0.836 | 0.836 |
| Ireland 5Y vs Ireland 10Y | 0.706 | 0.727 | 0.764 |
| Italy 1Y vs Italy 5Y | 0.700 | 0.655 | 0.655 |
| Greece 1Y vs Ireland 1Y | 0.197 | 0.473 | 0.436 |
| Greece 5Y vs Portugal 5Y | 0.484 | 0.655 | 0.691 |
| Portugal 5Y vs Italy 1Y | 0.415 | 0.655 | 0.618 |
| Ireland 10Y vs Italy 1Y | 0.421 | 0.364 | 0.327 |
| Different countries, mean of 45 pairs | 0.412 | 0.516 | 0.497 |
| Different countries, min / max | 0.159 / 0.577 | 0.364 / 0.655 | 0.327 / 0.691 |
| Same country, mean of 10 pairs | 0.704 | 0.785 | 0.782 |

Germany is not in this matrix; the Germany vs periphery coefficients are in the global optimal-plateau lower matrix and in the report's Figure 14 (upper), both unchanged.

## 3. Tail copula plot title

The surface `Z` plotted in 3D is computed with `low_tdc_biv`, i.e. $`\hat{\Lambda}_L(x,y)`$, but the plot was titled *Upper tail copula* and saved as `uppcop.png`. The report (Annex 2, Figure 17 *lower tail copula*) shows the lower one, so the title is now *Lower tail copula* and the file `lowcop.png`. The values are unchanged.

## 4. pandas 3 compatibility

```python
# before
TDC_matrix_global=pd.DataFrame(0, index=correlation_matrix.index, columns=correlation_matrix.columns)
# after
TDC_matrix_global=pd.DataFrame(0.0, index=correlation_matrix.index, columns=correlation_matrix.columns)
```

The same change was made to `TDC_matrix_PIGI` and `tcd_var`. With pandas 3 assigning a float array to an integer frame raises `TypeError: Invalid value ... for dtype 'int64'`; with pandas 2 it only upcast silently. No value changes. The `pandas<3` pin was removed from `requirements.txt`.

## 5. Lower empirical copula: `<=` instead of `<`

The empirical copula is $`\hat{C}_n(u,v) = \frac{1}{n}\sum_j \mathbb{1}\{\hat{F}_{X,n}(X_j) \le u\}\,\mathbb{1}\{\hat{F}_{Y,n}(Y_j) \le v\}`$, but the helper `indicator` used by `emp_cop`, `low_tdc` and `emp_cop_biv` tested a strict inequality:

```python
# before
def indicator(x, u):
    return 1 if x < u else 0
# after
def indicator(x, u):
    return 1 if x <= u else 0
```

Since $`\hat{F}_{X,n}(X_j)`$ takes the values $`k/n`$, at a threshold on the grid $`u = i/n`$ the strict version left out the observation of rank $`i`$ and computed the lower TDC from the $`i-1`$ lowest ranks. With `<=` the hand-coded lower TDC equals `pycop`'s `LTDC(i/n)` for all 231 pairs and all $`i = 1, \dots, 137`$, except 9 of the 31,647 (pair, $`i`$) combinations where the observation of rank $`i`$ is tied with another one (Germany 1Y, Portugal 1Y and a few other 1Y series contain repeated spread changes; `pycop` then counts all tied values).

On its own this correction does not change any saved output, because none of the thresholds used in the submitted notebook is a multiple of $`1/275`$ (the curve used $`i/276`$, see correction 6, which puts it on the grid):

| Output | Threshold used | Before | After |
|---|---|---:|---:|
| *TDC al variare di i* curve (Ireland 5Y vs Italy 7Y), $`i = 10, 18, 30, 55`$ | $`u = i/276`$ | 0.703, 0.558, 0.435, 0.474 | 0.703, 0.558, 0.435, 0.474 |
| Same curve, mean over the plateau $`i = 15`$ to 55 | $`u = i/276`$ | 0.460 | 0.460 |
| Lower tail copula $`\hat{\Lambda}_L`$ at (0.1, 0.1), (0.7, 0.7), (1.3, 1.3) | $`x t`$, $`t = 0.0836`$ | 0.000, 0.391, 0.565 | 0.000, 0.391, 0.565 |
| Hand-coded lower TDC at $`u = 0.1`$, all 231 pairs | $`u = 0.1`$ | | max change 0.000 |

The lower TDC matrices (global and PIGS & Italy) and all the optimal thresholds are computed with `pycop` and are not affected (the 231 printed thresholds are identical before and after).

## 6. Threshold of the *TDC al variare di i* curve

The curve of the hand-coded lower TDC of Ireland 5Y vs Italy 7Y as a function of the tail size $`i`$ (report Figure 7) used the number of spread **levels** (276) in the threshold, while the TDC is computed on the 275 spread **changes**:

```python
# before
list_tdc.append(low_tdc(spreads1,spreads2,i/len(spreads.iloc[:,0])))
print(18/len(spreads.iloc[:,0]))
# after
list_tdc.append(low_tdc(spreads1,spreads2,i/len(spreads1)))
print(18/len(spreads1))
```

With $`u = i/276`$ the point labelled $`i`$ counted only the $`i-1`$ lowest ranks (rank $`\le 275\,i/276`$) and divided by $`275\,i/276`$, so the x axis was shifted by about one observation. With $`u = i/275`$ and the `<=` of correction 5, every point is the empirical lower TDC from exactly the $`i`$ lowest ranks; it equals `pycop`'s `LTDC(i/n)` at all 137 points (max difference $`10^{-16}`$). The range of $`i`$ (1 to 137) is unchanged.

| $`i`$ | 3 | 5 | 10 | 18 | 30 | 40 | 55 | 80 | 100 | 137 | Mean, $`i`$ = 15 to 55 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Submitted ($`u = i/276`$, `<`) | 0.000 | 0.201 | 0.703 | 0.558 | 0.435 | 0.452 | 0.474 | 0.489 | 0.592 | 0.659 | 0.460 |
| Corrected ($`u = i/275`$, `<=`) | 0.333 | 0.600 | 0.700 | 0.556 | 0.433 | 0.475 | 0.473 | 0.500 | 0.600 | 0.664 | 0.470 |

135 of the 137 points change; the largest change is 0.399 at $`i = 5`$, and for $`i \ge 15`$ no point moves by more than 0.057. The shape of the curve (erratic for small $`i`$, a plateau around $`i`$ = 15 to 55, rising for large $`i`$) and its use to motivate the plateau algorithm are unchanged. The printed value of the threshold for $`i = 18`$ changes from 0.06522 (18/276) to 0.06545 (18/275); the optimal thresholds chosen by `pycop` are not affected.

## Other output changes from re-running

The cell `VaR_DN[0]` showed `array([-4005114.96])` in the submitted notebook, a value left over from an earlier session (the cell was run before the cell that loads `VaR_DN` from `RM_Data_VaR.xlsx`). Run in order it shows `array([-762990.8])`, the first element of the array printed by the previous cell. Apart from this cell and the outputs changed by corrections 2 and 6, all outputs (data, correlations, optimal thresholds, lower TDC matrices, VaR-threshold matrix) are identical to the submitted ones; the scatter-plot matrix differs only in its randomly bootstrapped regression bands.

## Errors in the report text

- Figure 12 (*Matrice empirica dei upper TDCs, PIGS & Italia, u=0.1*) and Figure 10 were computed with `pycop`'s `UTDC(1-u)`. Since $`nu = 27.5`$ is not an integer, `pycop` rounds the threshold to the 248th order statistic but keeps the margin 0.9 in the formula, so 34 of the 55 entries of Figure 12 differ from the corrected estimator by 0.036 (29 lower, 5 higher after correction). The pattern and the conclusions are unchanged. Figure 14 (optimal plateau, upper) uses thresholds on the grid $`i/n`$, where `pycop` and the corrected code agree.
- The text says that the upper TDCs between bonds of different countries range from 0.3 to 0.6. Figure 12 shows 0.36 to 0.65; the corrected values range from 0.33 to 0.69 (mean 0.50).
