# VaR and Tail Dependence of a Euro-Area Sovereign Bond Portfolio

**How much can a EUR 22bn portfolio of 22 euro-area government bonds lose in one month at 99% confidence, and do the spreads of different countries blow up together? Delta-Normal, historical and Monte Carlo VaR in Excel/VBA, plus non-parametric tail dependence coefficients in Python.**

![Python](https://img.shields.io/badge/Python-3.10+-3776AB?logo=python&logoColor=white)
![Jupyter](https://img.shields.io/badge/Jupyter-Notebook-F37626?logo=jupyter&logoColor=white)
![Excel](https://img.shields.io/badge/Excel-VBA%20macros-217346?logo=microsoftexcel&logoColor=white)
![pycop](https://img.shields.io/badge/pycop-empirical%20copula-555555)
![Topic](https://img.shields.io/badge/Topic-Market%20%26%20credit%20risk-555555)

<p align="center"><img src="figures/var_by_method.png" width="760"></p>
<p align="center"><i>1-month 99% VaR of the EUR 22bn portfolio by method, drawn from the numbers in the report and workbook. The fat-tailed methods (historical simulation, Student-t Monte Carlo) give a much larger VaR than the Normal ones.</i></p>

## At a glance

| | |
|---|---|
| **Course** | Risk Management ("Project Work B"), Master in Quantitative Finance, POLIMI Graduate School of Management |
| **Team** | Omar Arab, Davide Mariano Carlucci, Sergio Locatelli, Santo Mancuso, Francesco Renato Triboldi |
| **Year** | a.y. 2023-2024 (report dated May 1, 2024) |
| **Tools** | Excel with VBA (VaR), Python: pandas, NumPy, seaborn, pycop (correlation and tail dependence) |
| **Data** | Monthly credit spreads of 22 government bonds of 7 euro-area countries, Jan 2000 to Dec 2022 (276 months, 275 monthly changes) |
| **Key result** | 1-month 99% VaR of **EUR 452m (2.06%)** with Delta-Normal against **EUR 639m to 900m (2.90% to 4.09%)** with historical simulation: the P&L has fat tails (kurtosis 11.4). Spread widenings of Greece, Portugal, Ireland and Italy are strongly **tail-dependent**, Germany is close to independent |

> **Post-delivery corrections:** this project was corrected after submission. See [CORRECTIONS.md](CORRECTIONS.md); the original version is at the git tag [`as-submitted`](https://github.com/orbitalfinance/quant_finance_projects/tree/as-submitted).

## Overview

A bank holding euro-area government bonds is exposed to **credit spread risk**: when a country's spread widens, the price of its bonds falls. The project measures this risk for a EUR 22bn portfolio of 22 bonds with the **1-month 99% Value at Risk**, using the spread as the only risk factor. It compares the parametric Delta-Normal method with historical simulation and uses a Monte Carlo simulation (Normal and Student-t) as a cross-check. Because VaR alone does not say whether bad months for one country are also bad months for another, the second part studies the **dependence between spread changes**: linear and rank correlation, and then **tail dependence coefficients (TDC)** estimated non-parametrically from the empirical copula, which measure how likely extreme widenings are to happen together. This is exactly what matters for diversification under stress.

## Workflow

```mermaid
flowchart LR
    A["Spread series<br/>22 bonds, 2000-2022"] --> B["Monthly spread changes<br/>and correlation matrix"]
    B --> C["Bond P&L<br/>duration x value x change"]
    C --> D["Delta-Normal VaR"]
    C --> E["Historical simulation VaR"]
    E --> F["Monte Carlo check<br/>Normal and Student-t"]
    B --> G["Empirical copula<br/>in Python"]
    G --> H["TDC matrices<br/>fixed and optimal threshold"]
```

## Method

### 1. Portfolio and data

The portfolio has a market value of **EUR 22bn** split over 22 bonds:

| Country | Maturities | Value per bond | Weight per bond |
|---|---|---:|---:|
| Belgium, Ireland, Germany, France | 1Y, 5Y, 10Y | EUR 1.1bn | 5% |
| Greece | 1Y | EUR 1.1bn | 5% |
| Greece | 5Y, 10Y | EUR 440m | 2% |
| Portugal | 1Y, 5Y, 10Y | EUR 440m | 2% |
| Italy | 1Y, 3Y, 5Y | EUR 1.1bn | 5% |
| Italy | 7Y | EUR 2.2bn | 10% |

Each series is a monthly credit spread from January 2000 to December 2022: the bond yield minus a single interbank (risk-free) curve obtained by bootstrapping, the same for all bonds and dates. The risk factor is the monthly spread change $`\Delta s_{i,t} = s_{i,t} - s_{i,t-1}`$, which gives 275 observations per bond.

<p align="center"><img src="figures/spreads_by_maturity.png" width="900"></p>
<p align="center"><i>Monthly credit spreads of the bonds in the portfolio at 1Y, 5Y and 10Y maturity, 2000 to 2022 (notebook output, Italian titles). Greece (orange), Portugal (green) and Ireland (red) explode during the 2010-2012 sovereign debt crisis, while Germany, France and Belgium stay close to zero.</i></p>

### 2. From spread changes to P&L

If the spread of bond $`i`$ widens by $`\Delta s_{i,t}`$, its price falls by approximately its spread duration times the change. The spread duration is approximated by the bond maturity (1, 3, 5, 7 or 10 years), so

```math
\mathrm{PnL}_{i,t} = -D_i \, MV_i \, \Delta s_{i,t}, \qquad \mathrm{PnL}_{t} = \sum_{i=1}^{22} \mathrm{PnL}_{i,t}
```

- $`D_i`$: spread duration of bond $`i`$ (approximated by its maturity in years)
- $`MV_i`$: market value of bond $`i`$ in EUR
- $`\Delta s_{i,t}`$: spread change of bond $`i`$ in month $`t`$, in decimal units (0.01 = 100 bp)
- $`\mathrm{PnL}_{t}`$: portfolio P&L in month $`t`$; a widening ($`\Delta s > 0`$) is a loss

### 3. Delta-Normal VaR

Spread changes are assumed jointly Normal and the P&L is linear in them. The stand-alone 99% VaR of each bond is collected in a vector $`V`$ and aggregated with the correlation matrix of the spread changes:

```math
V_i = k \, D_i \, MV_i \, \sigma_i, \qquad \mathrm{VaR}_{99\%}^{1M} = \sqrt{V^\top C \, V}
```

- $`k = \Phi^{-1}(0.99) \approx 2.326`$: 99% quantile of the standard Normal
- $`\sigma_i`$: sample standard deviation of the monthly spread changes of bond $`i`$ (`STDEV.S`)
- $`C`$: 22 x 22 Pearson correlation matrix of the spread changes
- $`V`$: vector of the 22 stand-alone VaRs (from EUR 2.3m for France 1Y to EUR 91.7m for Italy 7Y)

This is the same as $`k\sqrt{w^\top \Sigma \, w}`$ with exposures $`w_i = D_i \, MV_i`$ and covariance matrix $`\Sigma`$ of the spread changes.

### 4. Historical simulation

The 275 historical portfolio P&L values are sorted and the 1% quantile is read directly, so no distribution is assumed and the correlations are captured implicitly. With only 275 points, the 1% quantile falls between the 2nd and 4th worst months, so the choice of percentile convention matters. Three Excel functions were used (with $`x_{(1)} \le x_{(2)} \le \dots`$ the sorted P&L, $`n = 275`$, $`p = 0.01`$):

| Excel function | Position in the sorted sample | Rule |
|---|---|---|
| `PERCENTILE.INC` | $`(n-1)\,p + 1 = 3.74`$ | interpolates between the 3rd and 4th worst month |
| `PERCENTILE.EXC` | $`(n+1)\,p = 2.76`$ | interpolates between the 2nd and 3rd worst month |
| `SMALL(range, n p)` | $`n\,p = 2.75`$, truncated to 2 | takes the 2nd worst month, no interpolation |

The VaR of each single bond is computed the same way.

### 5. Monte Carlo check (VBA)

No coupons or pricing model were available, so a full revaluation of simulated spread scenarios was not possible. The Monte Carlo is used instead as a check of the other two methods: 1000 portfolio P&L scenarios are drawn from a distribution with the historical mean and standard deviation,

```math
\mathrm{PnL}^{\mathrm{sim}} = \mu + \sigma \, F^{-1}(U), \qquad U \sim \mathcal{U}(0,1)
```

- $`\mu = \mathrm{EUR}\ 0.24\mathrm{m}`$, $`\sigma = \mathrm{EUR}\ 194.5\mathrm{m}`$: mean and standard deviation of the historical portfolio P&L
- $`F^{-1}`$: standard Normal quantile $`\Phi^{-1}`$ (`NORMSINV(RAND())`) or, in a second sheet, the quantile of a Student-t with 5 degrees of freedom (`T.INV(RAND(), 5)`) to reproduce the fat tails

The 99% VaR of each batch is computed with the three percentile formulas, and the `Simula` macro repeats the 1000-scenario batch **100 times** and averages the VaRs.

### 6. Correlation: Pearson and Spearman

The notebook computes both the Pearson (linear) and the Spearman (rank) correlation of the monthly spread changes, for all bonds and for subgroups (PIIGS plus Italy, each peripheral country against the "core" countries):

```math
\rho_{XY} = \frac{\mathrm{Cov}(X, Y)}{\sigma_X \, \sigma_Y}, \qquad \rho^{S}_{XY} = \rho\left( \mathrm{rank}(X), \mathrm{rank}(Y) \right)
```

Both summarize the whole distribution in one number. Neither says whether **extreme** moves happen together, which is the question tail dependence answers.

### 7. Empirical copula and tail dependence coefficients

A copula $`C(u,v)`$ is the joint distribution of the two series after each has been transformed to uniform ranks, so it describes dependence independently of the marginals (Sklar's theorem). The **tail dependence coefficients** are the limit probabilities that one variable is extreme given that the other one is:

```math
\lambda_L = \lim_{u \to 0^{+}} P\left( X \le G^{-1}(u) \mid Y \le H^{-1}(u) \right) = \lim_{u \to 0^{+}} \frac{C(u,u)}{u}
```

```math
\lambda_U = \lim_{u \to 0^{+}} P\left( X > G^{-1}(1-u) \mid Y > H^{-1}(1-u) \right) = \lim_{u \to 0^{+}} \frac{2u - 1 + C(1-u,1-u)}{u}
```

- $`X, Y`$: spread changes of two bonds, with marginal CDFs $`G`$ and $`H`$
- $`\lambda_L`$: lower TDC, joint extreme tightenings (gains for the portfolio)
- $`\lambda_U`$: upper TDC, joint extreme **widenings** (joint losses): the one that matters here
- $`\lambda = 0`$ means asymptotic independence in that tail; a Gaussian copula with correlation below 1 has $`\lambda_L = \lambda_U = 0`$ however high the correlation

No parametric copula is assumed. The copula is replaced by the **empirical copula** (Deheuvels) and the limit by a small threshold $`u = i/n`$:

```math
\hat{C}_n(u,v) = \frac{1}{n} \sum_{j=1}^{n} \mathbb{1}\left\{ \hat{F}_{X,n}(X_j) \le u \right\} \mathbb{1}\left\{ \hat{F}_{Y,n}(Y_j) \le v \right\}
```

```math
\hat{\lambda}_L\left( \tfrac{i}{n} \right) = \frac{\hat{C}_n\left( \tfrac{i}{n}, \tfrac{i}{n} \right)}{i/n}, \qquad \hat{\lambda}_U\left( \tfrac{i}{n} \right) = \frac{2\tfrac{i}{n} - 1 + \hat{C}_n\left( 1 - \tfrac{i}{n}, 1 - \tfrac{i}{n} \right)}{i/n}
```

- $`n = 275`$: number of monthly observations; $`(X_j, Y_j)`$: the j-th pair of spread changes
- $`\hat{F}_{X,n}, \hat{F}_{Y,n}`$: empirical marginal CDFs (rank divided by $`n`$)
- $`i`$: number of observations in the tail used for the estimate

The estimators were coded by hand and checked against the `pycop` library. The hand-coded upper estimator counts the joint exceedances $`\hat{F}_{X,n} > 1-u`$, $`\hat{F}_{Y,n} > 1-u`$ directly (corrected after delivery, see [Post-delivery corrections](#post-delivery-corrections)) and, like the lower one (whose indicator was also corrected to $`\le`$), equals `pycop` at every threshold $`u = i/n`$.

<details><summary>Tail copula and the VaR-threshold variant</summary>

The TDC is the value at $`(1,1)`$ of the **tail copula**, which describes the whole dependence structure in the corner of the distribution:

```math
\Lambda_L(x,y) = \lim_{t \to \infty} t \, C\left( \tfrac{x}{t}, \tfrac{y}{t} \right), \qquad \lambda_L = \Lambda_L(1,1)
```

The notebook plots the empirical $`\hat{\Lambda}_L(x,y)`$ on a grid $`x, y \in [0.1, 1.3]`$ for one pair at its optimal threshold.

A third TDC matrix uses the historical **per-bond VaR** as the threshold, directly on the bond P&L, for a tail probability $`\alpha`$:

```math
\hat{\lambda}(\alpha) = \frac{1}{n\,\alpha} \sum_{j=1}^{n} \mathbb{1}\left\{ \mathrm{PnL}_{X,j} < \mathrm{VaR}_{\alpha}(X) \right\} \mathbb{1}\left\{ \mathrm{PnL}_{Y,j} < \mathrm{VaR}_{\alpha}(Y) \right\}
```

Since a P&L below its VaR means a large spread widening, this is a loss-side (upper spread tail) coefficient. With 275 points a 1% VaR leaves too few observations in the tail, so the report uses $`\alpha`$ between 10% and 25%.

</details>

### 8. Choosing the threshold: the plateau algorithm

The threshold drives a bias-variance trade-off. A small $`i`$ leaves only a handful of joint extremes and the estimate is noisy (it often drops to zero); a large $`i`$ measures the body of the copula instead of the tail. Schmidt and Stadtmueller (2006) show that the tail copula is homogeneous, so in the right range of $`i`$ the estimate should be roughly flat. The **plateau-finding** algorithm, as implemented in `pycop` (`optimal_tdc`), smooths $`\hat{\lambda}(i/n)`$ over $`i`$, looks for the first region where consecutive estimates stay nearly constant, and returns the TDC averaged over that plateau.

<p align="center"><img src="figures/tdc_vs_threshold.png" width="520"></p>
<p align="center"><i>Empirical lower TDC of one pair of spread changes (Ireland 5Y and Italy 7Y) as a function of the tail size i, with u = i/n. It is erratic for small i, rises for large i, and is stable in the circled plateau region (about i = 15 to 55) where the optimal threshold is chosen. From the report: this is the as-submitted curve, with u = i/276; the corrected notebook uses u = i/275, which changes the curve mainly for i below 15 (plateau mean 0.460 to 0.470), see [Post-delivery corrections](#post-delivery-corrections).</i></p>

## Results

### VaR, 1 month, 99%, portfolio of EUR 22bn

| Method | Quantile rule | VaR (EUR) | % of portfolio |
|---|---|---:|---:|
| Delta-Normal | Normal, $`k = 2.326`$ | 452,409,628 | 2.06% |
| Historical simulation | `PERCENTILE.INC` | 638,656,487 | 2.90% |
| Historical simulation | `PERCENTILE.EXC` | 837,224,201 | 3.81% |
| Historical simulation | `SMALL` | 900,127,107 | 4.09% |
| Monte Carlo, Normal (mean of 100 runs) | `PERCENTILE.INC` | 445,921,828 | 2.03% |
| Monte Carlo, Normal (mean of 100 runs) | `PERCENTILE.EXC` | 458,300,695 | 2.08% |
| Monte Carlo, Normal (mean of 100 runs) | `SMALL` | 459,467,736 | 2.09% |
| Monte Carlo, Student-t 5 dof (mean of 100 runs) | `PERCENTILE.INC` | 653,349,061 | 2.97% |

<table>
<tr>
<td colspan="2" align="center"><img src="figures/pnl_distribution.png" width="70%"></td>
</tr>
<tr>
<td colspan="2" align="center"><i>Historical monthly portfolio P&L (from the workbook) against a Normal with the same mean and standard deviation. The peak is much narrower and the left tail much longer than Normal, which is why the historical VaR lines sit far to the left of the Delta-Normal one.</i></td>
</tr>
</table>

- The historical P&L has mean EUR 0.24m, standard deviation EUR 194.5m, skewness -0.9 and kurtosis 11.4: it is clearly **leptokurtic**, with fat tails.
- The historical VaR is well above the Delta-Normal VaR whatever percentile formula is used. The Delta-Normal method only uses the first-order (spread duration) sensitivity and a Normal distribution, while the historical P&L carries the fat tails of the spread changes.
- The spread across the three historical figures (EUR 639m to 900m) comes only from the percentile convention: with 275 months, the 1% quantile sits among the 2nd to 4th worst months, and these are far apart.
- The Normal Monte Carlo reproduces the Delta-Normal figure (about EUR 450m), as expected for a linear portfolio. The Student-t Monte Carlo with 5 degrees of freedom gives EUR 653m, close to the historical `PERCENTILE.INC` VaR. Across the 100 runs, the standard deviation of the simulated VaR is about 0.1% of the portfolio value for the Normal and 0.26% for the Student-t.

### Correlation of spread changes

<p align="center"><img src="figures/correlation_matrix_delta_spreads.png" width="850"></p>
<p align="center"><i>Pearson correlation of the monthly spread changes of all 22 bonds. Look at the bright blocks of the same country on the diagonal, the warm block among Greece, Portugal, Ireland and Italy, and the blue (negative) entries between Germany and the peripheral countries. From the notebook outputs.</i></p>

- Spread changes of the peripheral countries (Greece, Portugal, Ireland) and Italy are clearly correlated with each other (about 0.25 to 0.55 across countries) and much less with Germany, France and Belgium.
- **Germany is negatively correlated with the periphery and Italy** (for example -0.41 between Germany 5Y and Italy 7Y): when stress hits the periphery, investors move to Bunds and German spreads tighten. This is the **flight to quality**.
- Within a country, short and long maturities move together more for the PIIGS and Italy (Italy 1Y vs 7Y: 0.82, Greece 1Y vs 10Y: 0.81) than for the core countries (Germany 1Y vs 10Y: 0.37, France 1Y vs 10Y: 0.27). Under stress the whole peripheral curve widens, while core countries only see small moves at the short end.

### Tail dependence

For spread changes the relevant tail is the **upper** one: joint large widenings mean joint losses.

<table>
<tr>
<td><img src="figures/tdc_upper_piigs_italy_u010.png" width="100%"></td>
<td><img src="figures/tdc_upper_optimal_plateau.png" width="100%"></td>
</tr>
<tr>
<td align="center"><i>Empirical upper TDC at a fixed threshold u = 0.1, Greece, Portugal, Ireland and Italy (1Y and 5Y). Values of 0.33 to 0.69 across countries and up to 0.95 within Greece. Notebook output after the post-delivery corrections.</i></td>
<td align="center"><i>Upper TDC with the optimal plateau threshold, all 22 bonds. Look at the dark row and column of Germany 5Y (0.00 to 0.06 against the periphery and Italy) next to the warm peripheral block. From the report.</i></td>
</tr>
</table>

- With $`u = 0.1`$, upper TDCs between bonds of **different** peripheral countries and Italy range from 0.33 to 0.69 with a mean of 0.50 (corrected), and are higher within the same country (Greece 1Y and 5Y: 0.95, Portugal 5Y and 10Y: 0.84, mean 0.78). Large widenings of the PIIGS spreads tend to come **together**.
- **Germany has TDCs close to zero** with the peripheral countries (for example 0.00 between Germany 5Y and Ireland or Italy with the optimal threshold): an extreme widening in the periphery says nothing about a German widening, consistent with the flight-to-quality reading of the correlations.
- The optimal-plateau TDCs are lower but more stable than the fixed-threshold ones. With only 275 observations the estimator drops to zero for very small thresholds, and the VaR-threshold method in particular needs a high $`\alpha`$ (10% to 25%) to leave enough points in the tail; the larger $`\alpha`$, the larger the coefficient.

### Key takeaways

- **The Normal assumption understates the risk.** The 1-month 99% VaR is EUR 452m with Delta-Normal and EUR 639m to 900m with historical simulation, because the spread P&L has fat tails (kurtosis 11.4).
- **A fat-tailed Monte Carlo closes most of the gap:** the Student-t with 5 degrees of freedom gives EUR 653m, while the Normal Monte Carlo only reproduces the Delta-Normal number.
- **Small samples make the tail estimate fragile:** with 275 monthly points, the percentile convention alone moves the historical VaR by EUR 260m.
- **Diversification is weaker in the tails than correlation suggests** for the peripheral countries: their spreads widen together in crises, so holding several maturities of the same peripheral country diversifies little. Bonds from different countries diversify better, and German bonds act as a hedge.

## Post-delivery corrections

All in `src/TDA_new.ipynb` (re-executed); the Excel VaR workbook is unchanged.

| # | Error | Correction | Effect on results |
|---|---|---|---|
| 1 | Upper TDC and upper tail copula used the theoretical margins $`1-u`$ with the empirical copula (flagged in the notebook as not correct) | Count the joint upper-tail exceedances directly | At $`u = 0.1`$ every upper TDC +0.036; now equal to `pycop` at $`u = i/n`$ |
| 2 | PIGS & Italy heatmap titled *empirical upper, u=0.1* but showed optimal-plateau lower TDCs | Computes the empirical upper TDC at $`u = 0.1`$ | Cross-country mean 0.412 to 0.497 (min 0.33, max 0.69) |
| 3 | 3D plot titled *Upper tail copula* but plots the lower one | Title *Lower tail copula* | Label only |
| 4 | Integer `DataFrame(0, ...)` filled with floats fails on pandas 3 | `DataFrame(0.0, ...)` | None; runs on pandas 2 and 3 |
| 5 | Lower empirical copula used a strict `<`, dropping the observation of rank $`i`$ at $`u = i/n`$ | `<=`, as in the definition of $`\hat{C}_n`$ | None on its own (no grid threshold was used); hand-coded lower TDC now equals `pycop` at $`u = i/n`$ |
| 6 | *TDC al variare di i* curve used $`u = i/276`$ (spread levels) for 275 spread changes | $`u = i/n`$, $`n = 275`$ | Curve changes at small $`i`$ (i = 5: 0.201 to 0.600); plateau mean 0.460 to 0.470 |

Before/after tables and the notes on the report figures are in [CORRECTIONS.md](CORRECTIONS.md).

## How to run

### Python notebook

- Python 3.10 or later.
- Install the dependencies (from this folder):

  ```bash
  pip install -r requirements.txt
  ```

- Start Jupyter **from `src/`** and run `TDA_new.ipynb` top to bottom. The notebook reads `Esame_gruppo_Risk.xlsm` (sheet `Serie_Spread`) and `RM_Data_VaR.xlsx` by relative file name, so the working directory must be `src/`:

  ```bash
  cd src
  jupyter notebook TDA_new.ipynb
  ```

- The notebook was verified to execute end-to-end with pandas 2.3 and pandas 3.1. Running it saves some figures as PNG files in `src/`.

### Excel workbook

Open `src/Esame_gruppo_Risk.xlsm` in Microsoft Excel. All Delta-Normal and historical-simulation results are plain formulas. The Monte Carlo sheets need **macros enabled**: the `Simula` button reruns the 100 simulations (results change at every run since they use `RAND()`).

## Data and files not included

| File | Why it is not here | What to do instead |
|---|---|---|
| Original `RM_Data_VaR.xlsx` | It also contained a sheet with a (partly anonymised) institutional portfolio provided by the course, and the assignment sheets, which cannot be published | Use the **reduced copy** in `src/`: it keeps only the two sheets the notebook reads (`P&L` and `SortedP&L`), with the same cell positions and values, so the notebook runs unchanged |
| `Esame di gruppo_Risk_MGT_2024_Delta-Normal_VaRMC.xlsm` | Earlier near-duplicate of the VaR workbook | Use `src/Esame_gruppo_Risk.xlsm`, which holds all the VaR calculations |
| Plagiarism-check (Turnitin) report and receipt | Administrative documents, not part of the analysis | Nothing needed |
| Spread time series source | The series come from the course assignment data | They are included in the `Serie_Spread` sheet of `src/Esame_gruppo_Risk.xlsm` |

Apart from the reduced data copy and the post-delivery corrections to the notebook (see [CORRECTIONS.md](CORRECTIONS.md)), the files are kept as they were submitted. The report is in Italian, and the notebook comments and some plot titles are partly in Italian. The figures in `figures/` were extracted from the notebook outputs and the report, or drawn from the report and workbook numbers as stated in each caption.

## Repository layout

```
var-tail-dependence-sovereign-bonds/
├── README.md
├── CORRECTIONS.md                     # post-delivery corrections and their effect
├── requirements.txt
├── figures/                           # images used in this README
├── report/
│   └── Progetto_Risk_Management.pdf   # group report (Italian, 26 pages)
└── src/
    ├── Esame_gruppo_Risk.xlsm         # Excel/VBA workbook: spreads, Delta-Normal, HS and Monte Carlo VaR
    ├── RM_Data_VaR.xlsx               # reduced data copy read by the notebook (P&L and sorted P&L)
    └── TDA_new.ipynb                  # Python notebook: correlation, empirical copula, TDC matrices
```

Main sheets of `Esame_gruppo_Risk.xlsm`: `Serie_Spread` (input series and charts), `Delta Spread`, `Matrici di Correlazione`, `Input_Calcolo Delta-Normal VaR`, `P&L_per_HS`, `Sorted_P&L`, `VaR MC - Check for Delta-Normal`, `VaR MC - Check for HS (T-st.)`.

## References

- R. Schmidt and U. Stadtmueller (2006). Non-parametric estimation of tail dependence. *Scandinavian Journal of Statistics*, 33(2), 307-335.
- M. Garcin and M. L. D. Nicolas (2023). Nonparametric estimator of the tail dependence coefficient: balancing bias and variance.

## Authors

Omar Arab, Davide Mariano Carlucci, Sergio Locatelli, Santo Mancuso, Francesco Renato Triboldi, for the Risk Management course of the Master in Quantitative Finance, POLIMI Graduate School of Management. Group project.
