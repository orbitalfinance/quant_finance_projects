# VaR and Tail Dependence of a Euro-Area Sovereign Bond Portfolio

## Context

Group project ("Project Work B") for the Risk Management course of the Master in Quantitative Finance at the POLIMI Graduate School of Management, a.y. 2023-2024 (report dated May 1, 2024).
Done by Omar Arab, Davide Mariano Carlucci, Sergio Locatelli, Santo Mancuso and Francesco Renato Triboldi.

The input is a set of monthly credit spread series, January 2000 to December 2022 (276 months), for 22 government bonds of seven euro-area countries: Belgium, Greece, Portugal, Ireland, Germany and France (1Y, 5Y, 10Y) and Italy (1Y, 3Y, 5Y, 7Y). Each spread is the bond yield minus a single bootstrapped interbank (risk-free) curve. The portfolio has a market value of EUR 22bn: EUR 1.1bn (5%) per bond, except Greece 5Y/10Y and Portugal 1Y/5Y/10Y at EUR 440m (2%) each and Italy 7Y at EUR 2.2bn (10%).

## Objective

1. Estimate the **1-month 99% Value at Risk** of the portfolio with the spread as the only risk factor, using the Delta-Normal approach and historical simulation, and use a Monte Carlo simulation (Normal and Student-t) as a cross-check.
2. Study the dependence between the spread changes: linear (Pearson) and rank (Spearman) correlation, then **tail dependence coefficients (TDC)** estimated non-parametrically from the empirical copula, to see whether large spread widenings happen together (which correlation alone does not show).

## Method

### Data preparation (Excel)

- Monthly spread changes $\Delta s_{i,t} = s_{i,t} - s_{i,t-1}$ for each bond $i$ (275 observations), and their correlation matrix $C$.
- The spread duration $D_i$ is approximated by the bond maturity (1, 3, 5, 7 or 10 years).
- P&L of bond $i$ in month $t$: $\mathrm{P\&L}_{i,t} = -D_i\, MV_i\, \Delta s_{i,t}$; the portfolio P&L is the sum over the 22 bonds.

### Delta-Normal VaR

For each bond, $V_i = k\, D_i\, MV_i\, \sigma_i$, with $\sigma_i$ the sample standard deviation of $\Delta s_i$ and $k = \Phi^{-1}(0.99) \approx 2.326$. The portfolio VaR is

$$
\mathrm{VaR}_{99\%}^{1M} = \sqrt{V^\top C\, V}.
$$

### Historical simulation

The 275 monthly portfolio P&L values are sorted and the 1% quantile is taken with three Excel functions: `PERCENTILE.EXC` and `PERCENTILE.INC` (both interpolate) and `SMALL` (k-th smallest value, no interpolation). The VaR of each single bond is computed the same way.

### Monte Carlo check (VBA macro)

No coupons or pricing model were available, so a full revaluation Monte Carlo of the spread scenarios was not possible. The Monte Carlo is used instead as a check of the other two methods: with $\mu$ and $\sigma$ the mean and standard deviation of the historical portfolio P&L, 1000 scenarios are drawn as

$$
\mathrm{P\&L}^{sim} = \mu + \sigma\, \Phi^{-1}(U),\qquad U \sim \mathcal U(0,1),
$$

and the 99% VaR is computed with the three percentile formulas. The `Simula` macro repeats this 100 times and averages the VaRs. A second sheet replaces $\Phi^{-1}$ with the quantile of a Student-t with 5 degrees of freedom, to account for the fat tails of the empirical P&L.

### Tail dependence (Python)

With $\hat F_{X,n}$, $\hat F_{Y,n}$ the empirical marginal CDFs of two spread-change series, the empirical copula is

$$
\hat C_n(u,v) = \frac1n \sum_{j=1}^{n} \mathbb 1\{\hat F_{X,n}(X_j) \le u\}\,\mathbb 1\{\hat F_{Y,n}(Y_j) \le v\},
$$

and the lower and upper TDCs at threshold $u = i/n$ are

$$
\hat\lambda_L(u) = \frac{\hat C_n(u,u)}{u},\qquad
\hat\lambda_U(u) = \frac{2u - 1 + \hat C_n(1-u,1-u)}{u},
$$

which estimate $\lambda_L = \lim_{u\to0^+} P[X \le G^{-1}(u) \mid Y \le H^{-1}(u)]$ and the corresponding upper limit. A small $u$ gives a noisy estimator, a large $u$ measures the body of the copula instead of the tail. The threshold is therefore chosen with the plateau-finding algorithm of Schmidt and Stadtmüller (2006), as implemented in the `pycop` library (`optimal_tdc`). The notebook:

- plots the spread series by country and by maturity, the Pearson correlation matrices (all bonds, PIGS + Italy, single PIGS country vs. the "core" countries) and pair plots;
- computes TDC matrices for all bond pairs: hand-coded empirical estimator at $u = 0.1$ (checked against `pycop`), and the optimal-plateau estimator;
- plots $\hat\lambda_L$ as a function of $i$ for one pair and the empirical lower tail copula $\Lambda_L(x,y)$ over a grid of $(x,y)$ at the optimal threshold;
- computes a third TDC matrix that uses the historical per-bond VaR as the threshold, $\hat\lambda_L = P(Y < \mathrm{VaR}_\alpha(Y) \mid X < \mathrm{VaR}_\alpha(X))$, read from `RM_Data_VaR.xlsx`.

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

- The notebook was verified to execute end-to-end with pandas 2.x. pandas 3 is not supported, hence the `pandas<3` pin. Running it saves some figures as PNG files in `src/`.

### Excel workbook

Open `src/Esame_gruppo_Risk.xlsm` in Microsoft Excel. All Delta-Normal and historical-simulation results are plain formulas. The Monte Carlo sheets need **macros enabled**: the `Simula` button reruns the 100 simulations (results change at every run since they use `RAND()`).

## Results

### VaR, 1 month, 99%, portfolio of EUR 22bn

| Method | VaR (EUR) | % of portfolio |
|---|---:|---:|
| Delta-Normal | 452,409,628 | 2.06% |
| Historical simulation, `PERCENTILE.EXC` | 837,224,201 | 3.81% |
| Historical simulation, `PERCENTILE.INC` | 638,656,487 | 2.90% |
| Historical simulation, `SMALL` | 900,127,107 | 4.09% |
| Monte Carlo Normal, `PERCENTILE.INC` (mean of 100 runs) | 445,921,828 | 2.03% |
| Monte Carlo Normal, `PERCENTILE.EXC` | 458,300,695 | 2.08% |
| Monte Carlo Normal, `SMALL` | 459,467,736 | 2.09% |
| Monte Carlo Student-t (5 d.o.f.), `PERCENTILE.INC` | 653,349,061 | 2.97% |

- The historical P&L has mean EUR 0.24m, standard deviation EUR 194.5m, skewness -0.9 and kurtosis 11.4: it is clearly leptokurtic, with fat tails.
- The historical VaR is well above the Delta-Normal VaR whatever percentile formula is used. The Delta-Normal method only uses the first-order (spread duration) sensitivity and a Normal distribution, while the historical P&L carries the fat tails of the spread changes.
- The Normal Monte Carlo reproduces the Delta-Normal figure (about EUR 450m), as expected for a linear portfolio. The Student-t Monte Carlo with 5 degrees of freedom gives a VaR close to the historical one (`PERCENTILE.INC`).

### Correlation and tail dependence

- Spread changes of the PIGS countries (Portugal, Ireland, Greece) and Italy are strongly correlated with each other and much less with Germany, France and Belgium (sometimes negatively). Within a country, short and long maturities move together more for the PIGS + Italy than for the core countries: under stress the whole PIGS curve widens, while core countries only see small moves at the short end.
- For spread changes the relevant tail is the **upper** one (joint large widenings mean joint losses). With $u = 0.1$, upper TDCs between bonds of different PIGS/Italy countries are about 0.3 to 0.6, and higher between bonds of the same country. German spreads have TDCs close to zero with the others.
- The optimal-plateau TDCs are lower but more stable than the fixed-threshold ones. With only 275 observations the estimator drops to zero for small thresholds; the VaR-threshold method in particular needs high $\alpha$ (10% to 25%) to leave enough points in the tail.
- Practical conclusion of the report: the diversification suggested by linear correlation is weaker in the tails, so bonds from different countries diversify better than several maturities of the same country.

## Repository layout

```
var-tail-dependence-sovereign-bonds/
├── README.md
├── requirements.txt
├── report/
│   └── Progetto_Risk_Management.pdf   group report (Italian, 26 pages)
└── src/
    ├── Esame_gruppo_Risk.xlsm         Excel/VBA workbook: spreads, Delta-Normal, HS and Monte Carlo VaR
    ├── RM_Data_VaR.xlsx               reduced data copy read by the notebook (P&L and sorted P&L)
    └── TDA_new.ipynb                  Python notebook: correlation, empirical copula, TDC matrices
```

Main sheets of `Esame_gruppo_Risk.xlsm`: `Serie_Spread` (input series and charts), `Delta Spread`, `Matrici di Correlazione`, `Input_Calcolo Delta-Normal VaR`, `P&L_per_HS`, `Sorted_P&L`, `VaR MC - Check for Delta-Normal`, `VaR MC - Check for HS (T-st.)`.

## Data and files not included / modified

- The original `RM_Data_VaR.xlsx` also contained a sheet with a (partly anonymised) institutional portfolio provided by the course, and the assignment sheets. These cannot be published. The file in this repository is a **reduced copy** with only the two sheets the notebook reads (`P&L` and `SortedP&L`), with the same cell positions and values, so the notebook runs unchanged.
- An earlier near-duplicate of the VaR workbook (`Esame di gruppo_Risk_MGT_2024_Delta-Normal_VaRMC.xlsm`) is not included.
- The plagiarism-check (Turnitin) report and receipt are not included.
- The spread time series come from the course assignment data.

## Notes

- The report is in Italian, and the notebook comments and some plot titles are partly in Italian.
- Apart from the reduced data copy, the files are kept as they were submitted.

## References

- R. Schmidt and U. Stadtmüller (2006). Non-parametric estimation of tail dependence. *Scandinavian Journal of Statistics*, 33(2).
- M. Garcin and M. L. D. Nicolas (2023). Nonparametric estimator of the tail dependence coefficient: balancing bias and variance.

## Authors

Omar Arab, Davide Mariano Carlucci, Sergio Locatelli, Santo Mancuso, Francesco Renato Triboldi.
