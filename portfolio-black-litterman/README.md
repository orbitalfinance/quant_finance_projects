# Portfolio Optimization and Black-Litterman Views

**Mean-variance frontiers, CAPM regressions and Black-Litterman views on six S&P 500 stocks, in MATLAB.**

![MATLAB](https://img.shields.io/badge/MATLAB-R2021b+-e16737?logo=mathworks&logoColor=white)
![Optimization Toolbox](https://img.shields.io/badge/Optimization_Toolbox-fmincon-e16737)
![Python](https://img.shields.io/badge/Python-data_rebuild-3776AB?logo=python&logoColor=white)
![Topic](https://img.shields.io/badge/Topic-Asset_Management-555555)

<p align="center"><img src="figures/efficient_frontiers_constraints.png" width="700"></p>
<p align="center"><i>Efficient frontiers in the (standard deviation, expected return) plane, monthly: with the risk-free asset (blue line), risky assets only (green), and under the two weight constraints. The dashed line is the 0.5% monthly target; the "All 0.1 portfolio" dot is the portfolio with every weight at 10%.</i></p>

## At a glance

| | |
|---|---|
| **Course** | Asset Management ("Gestione dei Portafogli"), Master in Quantitative Finance, POLIMI Graduate School of Management |
| **Team** | Group 4: Riccardo Cupi, Santo Mancuso, Edoardo Nebiolo, Andrea Riparbelli |
| **Year** | a.y. 2023-2024 (deadline 10/01/2024) |
| **Tools** | MATLAB live script (`fitlm`, `fmincon`), Python for the data rebuild |
| **Data** | Monthly total returns of BWA, FI, MNST, PEAK, RF, SO and the S&P 500, Jan 2004 to Nov 2023 |
| **Key result** | Tangency portfolio with 5.11% monthly volatility and 1.47% expected return, concentrated on SO and FI; after the post-delivery corrections, the Black-Litterman views give a long FI / short SO tilt with more MNST (view 1) or about 80% on PEAK (view 2) |

> **Post-delivery corrections:** this project was corrected after submission. See [CORRECTIONS.md](CORRECTIONS.md); the original version is at the git tag [`as-submitted`](https://github.com/orbitalfinance/quant_finance_projects/tree/as-submitted).

## Overview

Each group received monthly data on six S&P 500 stocks. Group 4 had **BWA** (BorgWarner, automotive), **FI** (Fiserv, payments technology), **MNST** (Monster Beverage), **PEAK** (Healthpeak Properties, healthcare real estate), **RF** (Regions Financial, banking) and **SO** (Southern Company, utilities), from January 2004 to November 2023. The S&P 500 index (SPX) is used as the market proxy.

The project walks through the classic asset-allocation toolkit. Robust estimates of expected returns and covariances feed a Markowitz efficient frontier, with and without a risk-free asset and under weight constraints. CAPM regressions measure each stock's market exposure and abnormal return. Finally, the Black-Litterman model starts from the returns implied by market capitalizations and blends them with the group's own views, which gives portfolios that stay close to the market unless a view is strong.

The assignment asked to:

1. Describe the six stocks (sector, structure, key balance-sheet ratios).
2. Estimate the expected returns with an exponential average and the covariance matrix with shrinkage toward constant correlation.
3. Plot the efficient frontier with a risk-free asset (2% per year) and find the tangency portfolio and the minimum-variance portfolio (MVP).
4. Plot the frontier under two constraints ($`w_1 + w_2 = 0.5`$; $`w_i \ge 10\%`$ for every stock) and comment on the portfolio with a 0.5% monthly expected return.
5. Estimate CAPM alphas and betas against the S&P 500.
6. Compute the Black-Litterman implied returns and the market portfolio (market = the six stocks).
7. Formulate Black-Litterman views and comment on the resulting portfolios.

## Workflow

```mermaid
flowchart LR
    A["Monthly returns<br/>6 stocks + SPX"] --> B["Exponential mean<br/>and SCC covariance"]
    B --> C["Efficient frontiers<br/>tangency and MVP"]
    C --> D["Constrained frontiers<br/>fmincon"]
    A --> E["CAPM regressions<br/>alpha and beta"]
    B --> F["Implied returns<br/>from market caps"]
    F --> G["Black-Litterman<br/>views and portfolios"]
```

## Method

Returns $`r_t`$ are monthly total returns, $`t = 1, \dots, N`$. Stocks are ordered alphabetically (BWA, FI, MNST, PEAK, RF, SO), so $`w_1, w_2`$ are BWA and FI. All quantities are monthly; the risk-free rate is $`R_f = 0.02/12`$.

### 1. Exponentially weighted mean

Recent months should matter more for a short-horizon forecast, so each observation is weighted by a factor that decays with its age.

```math
\mu_{\mathrm{exp}} = \frac{\sum_{t=1}^{N} e^{-\lambda (N-t)}\, r_t}{\sum_{t=1}^{N} e^{-\lambda (N-t)}}, \qquad \lambda = 0.01
```

- $`r_t`$: vector of the six stock returns in month $`t`$; $`N`$: number of months.
- $`\lambda`$: decay rate; the most recent month has weight 1, a month ten years old about $`e^{-1.2} \approx 0.30`$.

Since the means are close to zero, the exponential mean is compared with the sample mean $`\mu_{\mathrm{hist}}`$ through a log variation:

```math
\Delta_{\log} = \frac{\ln \mu_{\mathrm{hist}} - \ln \mu_{\mathrm{exp}}}{\ln \mu_{\mathrm{hist}}} \times 100
```

### 2. Shrinkage toward constant correlation

The sample covariance $`\hat\Sigma`$ has a lot of estimation error; a constant-correlation model has almost none but is too rigid. Shrinkage takes a weighted average of the two.

```math
\bar\rho = \frac{\sum_{i \ne j} \hat\rho_{ij}}{n(n-1)}, \qquad R_{CC} = \bar\rho\,\mathbf{1}\mathbf{1}^\top + (1-\bar\rho)\, I, \qquad \Sigma_{CC} = D\, R_{CC}\, D
```

```math
\Sigma_{SCC} = (1-k)\,\hat\Sigma + k\,\Sigma_{CC}, \qquad k = 0.3
```

- $`\hat\rho_{ij}`$: sample correlation of stocks $`i`$ and $`j`$; $`\bar\rho`$: their average over the $`n(n-1)`$ off-diagonal entries, with $`n = 6`$.
- $`D = \mathrm{diag}(\sigma_1, \dots, \sigma_n)`$: sample standard deviations, so $`\Sigma_{CC}`$ keeps each stock's own variance.
- $`k`$: shrinkage intensity. $`\Sigma_{SCC}`$ is the covariance used in every step below, written simply $`\Sigma`$.

### 3. Efficient frontier with a risk-free asset and tangency portfolio

With the exponential mean $`\mu`$ and $`\Sigma`$ define the usual Markowitz constants:

```math
A = \mathbf{1}^\top \Sigma^{-1} \mu, \qquad B = \mu^\top \Sigma^{-1} \mu, \qquad C = \mathbf{1}^\top \Sigma^{-1} \mathbf{1}, \qquad K = B - 2 A R_f + C R_f^2
```

When the risk-free asset can be held, the frontier is a straight line (the capital market line) starting at $`R_f`$:

```math
\sigma(m) = \frac{m - R_f}{\sqrt{K}}
```

The tangency portfolio is the fully invested risky portfolio on that line:

```math
w_T = \frac{\Sigma^{-1} \left( \mu - R_f \mathbf{1} \right)}{\mathbf{1}^\top \Sigma^{-1} \left( \mu - R_f \mathbf{1} \right)}
```

- $`m`$: target expected return; $`\sigma(m)`$: minimum standard deviation that reaches it.
- $`\mathbf{1}`$: vector of ones. The constant $`K`$ equals $`\left( \mu - R_f \mathbf{1} \right)^\top \Sigma^{-1} \left( \mu - R_f \mathbf{1} \right)`$, the squared Sharpe ratio of the tangency portfolio.

### 4. Risky-only frontier and minimum-variance portfolio

Without the risk-free asset the frontier is a hyperbola in the standard deviation-mean plane:

```math
\sigma^2(m) = \frac{C}{D_M} \left( m - \frac{A}{C} \right)^2 + \frac{1}{C}, \qquad D_M = BC - A^2
```

Its vertex is the minimum-variance portfolio, with $`m_{\mathrm{MVP}} = A/C`$ and $`\sigma^2_{\mathrm{MVP}} = 1/C`$.

### 5. Constrained frontiers

With weight constraints there is no closed form, so for each target $`m`$ on a grid MATLAB's `fmincon` solves

```math
\min_{w} \; w^\top \Sigma\, w \quad \text{s.t.} \quad w^\top \left( \mu - R_f \mathbf{1} \right) = m - R_f
```

plus one of the two constraints:

| Constraint | Meaning |
|---|---|
| $`w_1 + w_2 = 0.5`$ | BWA and FI together hold half of the risky portfolio |
| $`w_i \ge 0.1`$ for every $`i`$ | every stock holds at least 10% (lower bound in `fmincon`) |

The minimum-variance point of the first constrained frontier ("MVP c1" in the legend) and the portfolio with all weights equal to 0.1 are marked on the plot.

### 6. CAPM regressions

The market return is computed from the SPX close prices, $`r_{M,t} = P_t / P_{t-1} - 1`$. For each stock, `fitlm` runs the regression of excess returns:

```math
r_{i,t} - R_f = \alpha_i + \beta_i \left( r_{M,t} - R_f \right) + \varepsilon_{i,t}
```

- $`\beta_i`$: sensitivity to the market; $`\alpha_i`$ (Jensen's alpha): average return not explained by the market.
- $`\varepsilon_{i,t}`$: residual. The p-values of $`\alpha_i`$ and $`\beta_i`$ test whether each coefficient differs from zero.

### 7. Black-Litterman

**Equilibrium.** The market portfolio uses the market caps at 30 Nov 2023, $`w_{\mathrm{mkt},i} = \mathrm{cap}_i / \sum_j \mathrm{cap}_j`$. Reverse optimization gives the excess returns that would make the market portfolio optimal:

```math
\Pi = \tau\, \Sigma\, w_{\mathrm{mkt}}, \qquad \tau = 1
```

**Views.** A set of views is written as $`P \mu = Q`$: each row of $`P`$ picks a stock (absolute view) or a long-short pair (relative view), and $`Q`$ holds the expected returns. Each view $`k`$ has a certainty $`c_k \in (0,1)`$. The uncertainty matrix $`\Omega`$ is diagonal, with the variance of each view portfolio scaled by its own $`(1-c_k)/c_k`$:

```math
\Omega = \mathrm{diag}\left( \frac{1-c_1}{c_1}\, \left( P \Sigma P^\top \right)_{11}, \; \dots, \; \frac{1-c_K}{c_K}\, \left( P \Sigma P^\top \right)_{KK} \right)
```

- $`K`$: number of views; $`\left( P \Sigma P^\top \right)_{kk}`$: variance of the portfolio of view $`k`$.
- A view held with high certainty gets a small entry in $`\Omega`$ and pulls the posterior strongly. (This per-view form is a post-delivery correction; see [CORRECTIONS.md](CORRECTIONS.md).)

**Posterior.** The Black-Litterman mean and covariance are

```math
\mu_{BL} = \left[ (\tau\Sigma)^{-1} + P^\top \Omega^{-1} P \right]^{-1} \left[ (\tau\Sigma)^{-1} \Pi + P^\top \Omega^{-1} Q \right]
```

```math
\Sigma_{BL} = \left[ \Sigma^{-1} + P^\top \Omega^{-1} P \right]^{-1}, \qquad w_{BL} = \frac{\Sigma_{BL}^{-1} \mu_{BL}}{\mathbf{1}^\top \Sigma_{BL}^{-1} \mu_{BL}}
```

- $`\mu_{BL}`$: precision-weighted average of the equilibrium $`\Pi`$ and the views $`Q`$.
- $`w_{BL}`$: Black-Litterman portfolio, normalized so the weights sum to 1.

The views are formulated for the month after the sample (December 2023). Columns of $`P`$ follow the order BWA, FI, MNST, PEAK, RF, SO:

| View | In words | Rows of $`P`$ | $`Q`$ | Source |
|---|---|---|---|---|
| 1 | MNST returns its average (absolute); FI beats SO by the historical spread (relative) | $`[0,0,1,0,0,0]`$ and $`[0,1,0,0,0,-1]`$ | MNST: historical mean or exponential mean (about 2%); FI - SO: difference of historical means (about +0.4%) | historical / exponential averages; FI and SO have the lowest variances and stable means |
| 2 | PEAK returns 4% (absolute) | $`[0,0,0,1,0,0]`$ | 4% | news: Healthpeak / Physicians Realty merger announced on 30 Oct 2023 (MarketLine, via Refinitiv) |
| 3 | BWA returns 1.556% (absolute) | $`[1,0,0,0,0,0]`$ | 1.556% | GARCH projection, value entered directly in the live script (live script only, not in the report) |

In view 1 the report uses the exponential mean for MNST with certainty 0.3 (0.1 in the variant with the historical mean), and certainty 0.6 for the FI - SO spread. The PEAK view has certainty 0.4, as stated in the report (corrected after delivery: the submitted code used 0.6); the BWA view has certainty 0.3.

## Results

The numbers below are the ones of the submitted report and live script, computed on the Refinitiv data, except the Black-Litterman portfolios, which are the corrected values (see [CORRECTIONS.md](CORRECTIONS.md)). A run on the rebuilt Yahoo data gives close but not identical values.

### Expected returns (monthly)

The exponential mean gives less weight to old observations. It lowers the means of MNST, PEAK and BWA and raises the one of RF.

| | BWA | FI | MNST | PEAK | RF | SO |
|---|---:|---:|---:|---:|---:|---:|
| Historical mean | 0.0122 | 0.0126 | 0.0346 | 0.0072 | 0.0047 | 0.0087 |
| Exponential mean | 0.0081 | 0.0125 | 0.0208 | 0.0017 | 0.0071 | 0.0089 |
| Log variation (%) | -9.30 | -0.18 | -15.13 | -29.26 | 7.70 | 0.48 |

### Correlations

<table>
<tr><td><img src="figures/correlation_matrices_sample_cc_scc.png" width="100%"></td></tr>
<tr><td align="center"><i>Correlation matrices (assets 1 to 6 = BWA, FI, MNST, PEAK, RF, SO): sample, constant correlation, and the shrunk SCC estimate. Shrinkage keeps the sample pattern but pulls extreme values toward the average. Source: report, Figure 3.</i></td></tr>
</table>

The largest sample correlations are BWA-PEAK (0.45), BWA-FI (0.44) and PEAK-SO (0.44); the lowest are RF-SO (0.11) and BWA-SO (0.12). MNST is the only stock with a correlation below 25% with all the others. Shrinkage toward constant correlation softens the extreme values.

### Efficient frontier and tangency portfolio

<table>
<tr>
<td><img src="figures/frontier_tangency_mvp.png" width="100%"></td>
<td><img src="figures/monthly_returns_stocks_spx.png" width="100%"></td>
</tr>
<tr>
<td align="center"><i>Frontier with the risk-free asset (blue line) touching the risky-only hyperbola (green) at the tangency portfolio (orange); the purple dot is the MVP.</i></td>
<td align="center"><i>Monthly returns (%) of the six stocks and the S&P 500, 2004-2023. MNST shows the largest spikes.</i></td>
</tr>
</table>

The tangency portfolio has a monthly volatility of 5.11% and an expected return of 1.47%. It is concentrated on SO and FI, with short positions in BWA and PEAK:

| | BWA | FI | MNST | PEAK | RF | SO |
|---|---:|---:|---:|---:|---:|---:|
| Tangency weight | -0.0166 | 0.4380 | 0.1827 | -0.2825 | 0.0042 | 0.6741 |

These are the weights printed by the live script (and in the report's Figure 7); the table in the report's Question 3 text shows slightly different values from an earlier version of the code (see [CORRECTIONS.md](CORRECTIONS.md#errors-in-the-report-text)).

### Constrained frontiers

Both frontiers lie inside the unconstrained one (see the hero figure); the $`w_i \ge 10\%`$ constraint is the stronger of the two. The portfolio with $`w_i = 0.1`$ for every stock sits at $`\sigma = 0.0323`$, $`E[r] = 0.0064`$, and no portfolio with a lower return meets this constraint. In particular, no portfolio with a 0.5% monthly return satisfies it, and at that return level the portfolio with the risk-free asset has the lowest volatility.

### CAPM

| | BWA | FI | MNST | PEAK | RF | SO |
|---|---:|---:|---:|---:|---:|---:|
| Alpha | 0.0030 | 0.0059 | 0.0291 | 0.0003 | -0.0041 | 0.0052 |
| p-value of alpha | 0.53 | 0.049 | 0.0003 | 0.94 | 0.47 | 0.053 |
| Beta | 1.464 | 0.981 | 0.752 | 1.006 | 1.393 | 0.350 |

All betas are significant at 99%. Alpha is significant at 1% only for MNST, at 5% also for FI and at 10% also for SO, all three positive. The report links the large MNST alpha to the growth of the energy-drink market.

### Black-Litterman

Market portfolio and implied returns (caps at 30 Nov 2023):

| | BWA | FI | MNST | PEAK | RF | SO |
|---|---:|---:|---:|---:|---:|---:|
| $`w_{\mathrm{mkt}}`$ | 0.0322 | 0.3185 | 0.2332 | 0.0385 | 0.0630 | 0.3146 |
| $`\Pi`$ | 0.0023 | 0.0022 | 0.0049 | 0.0018 | 0.0023 | 0.0012 |

The implied returns are far from the historical means, while the market portfolio is much more diversified than the tangency portfolio.

Black-Litterman portfolios (view 1 with the exponential mean for MNST). The corrected rows are computed with the corrected code; the as-submitted rows are the ones of the report:

| View | BWA | FI | MNST | PEAK | RF | SO |
|---|---:|---:|---:|---:|---:|---:|
| 1: MNST + FI-SO spread (corrected) | 0.0205 | 1.1329 | 0.5116 | 0.0245 | 0.0401 | -0.7297 |
| 2: PEAK news view, certainty 0.4 (corrected) | 0.0066 | 0.0649 | 0.0475 | 0.8040 | 0.0128 | 0.0641 |
| 3: BWA view (live script only) | 0.4342 | 0.1862 | 0.1363 | 0.0225 | 0.0368 | 0.1839 |
| *1: as submitted (weights summed to 0.69)* | *0.0093* | *0.2832* | *0.4680* | *0.0112* | *0.0183* | *-0.0998* |
| *2: as submitted (certainty 0.6)* | *0.0033* | *0.0325* | *0.0238* | *0.9018* | *0.0064* | *0.0321* |

<p align="center"><img src="figures/portfolio_weights_market_tangency_bl.png" width="700"></p>
<p align="center"><i>Weights of the market and tangency portfolios (live-script outputs) and of the corrected Black-Litterman portfolios of views 1 and 2. Each view moves the portfolio away from the market weights (blue) toward the stocks it concerns: view 1 goes long FI and short SO and raises MNST, view 2 concentrates on PEAK.</i></p>

View 1 raises MNST to about 51% and, through the FI - SO spread view (0.39% against an implied spread of 0.10%), builds a long FI / short SO position. View 2 puts about 80% of the capital on PEAK. The BWA view moves about 43% of the capital to BWA. The report then compares the views with December 2023: MNST returned 4.87% and the FI-SO spread was about 3%, both above the views; PEAK returned 14.57%, well above the 4% view.

### Key takeaways

- Shrinkage and exponential weighting give more stable inputs, but the unconstrained tangency portfolio is still concentrated (SO 68%, FI 44%) with short positions.
- Weight constraints cost efficiency: a 10% floor on every stock rules out any portfolio below a 0.64% monthly return.
- MNST is the standout: highest mean, low correlations and the only alpha significant at 1%.
- Black-Litterman starts from a diversified market portfolio and only tilts it where views are expressed; a strong view (PEAK) can still dominate the allocation, and a confident relative view (FI - SO) creates a large long-short position.
- Both views were right in sign for December 2023, with realized returns above the expected ones.

## Post-delivery corrections

| # | File | Error | Correction | Effect on results |
|---|---|---|---|---|
| 1 | `src/Project.mlx` | View 1 (exponential mean) weights used the posterior of the other view and a wrong normalisation | Use `Sigma_new_exp` and `PI_new_exp` | Weights now sum to 1 (were 0.69) |
| 2 | `src/Project.mlx` | $`\Omega`$ collapsed the view certainties into one least-squares scalar | Per-view diagonal $`\Omega`$ | View 1: long FI / short SO; single-view results unchanged |
| 3 | `src/Project.mlx` | PEAK view certainty 0.6 in the code, 40% in the report | Certainty 0.4 | PEAK weight 0.90 becomes 0.80 |

The corrected live script was re-run in MATLAB on the original Refinitiv data, and `Project.mlx` is saved with the corrected outputs; the as-submitted script, run the same way, reproduces every output of the submitted file. Details, before / after tables and the errors that remain in the report text are in [CORRECTIONS.md](CORRECTIONS.md).

## How to run

1. Rebuild the data (Python 3):

   ```bash
   pip install yfinance pandas
   python download_data.py
   ```

2. MATLAB **R2021b or later**, with the **Statistics and Machine Learning Toolbox** (`fitlm`, `corr`) and the **Optimization Toolbox** (`fmincon`).
3. Open `src/Project.mlx` and press **Run**. The path to `Dataset/` is relative (`path_to_data.m`), so nothing has to be edited. The run takes about one minute. The outputs saved in the file come from the original Refinitiv data, so a run on the rebuilt data gives slightly different numbers (see below).

As a live script, it is best read with the outputs shown next to the code. `src/Project_export.m` is a plain-text export of the same live script, added so the code can be read on GitHub. `README_original_it.txt` is the group's original run note (in Italian).

## Data and files not included

| File | Why it is not here | What to do instead |
|---|---|---|
| Refinitiv Eikon exports (`1 Month Total Return`, `Company Market Cap`, `Price Close`) | Refinitiv data cannot be redistributed | Run `download_data.py`, which rebuilds `Dataset/` from Yahoo Finance in the same format |
| `Dataset/` | Git-ignored, since the Yahoo data is not redistributed either | Created locally by `download_data.py` |
| The professors' assignment text | Course material | The seven questions are summarized in the Overview |
| The professor's distribution archive with all groups' data | Course material, other groups' data | Not needed: the script fetches this group's stocks |
| The plagiarism-check (Turnitin) receipt | Administrative document | Not needed |
| The Word version of the report | Duplicate of the PDF | Read `report/FQ_AssetManagement_Report.pdf` |
| An unfinished Python / GARCH stub | Incomplete code | The BWA view value it was meant to produce is entered directly in the live script |

### How the data is rebuilt

`download_data.py` rebuilds the `Dataset/` folder from **Yahoo Finance** (via `yfinance`) in exactly the same CSV format and with the same file names (`BWA.N.csv`, `FI.N.csv`, `MNST.OQ.csv`, `PEAK.N.csv`, `RF.N.csv`, `SO.N.csv`, `SPX.csv`), so the MATLAB code runs unchanged:

- `1 Month Total Return` is the monthly change of Yahoo's dividend-adjusted close.
- `Price Close` is the as-traded close (Yahoo's split adjustment is undone).
- `Company Market Cap` is the close times the shares outstanding at 30 Nov 2023 (from the companies' filings). Only the last row is used by the code, for the market weights.
- Fiserv and Healthpeak changed tickers (FISV / FI and PEAK / DOC). The script tries each known ticker and keeps the original file names.

The rebuilt data was checked against the original Refinitiv files:

- the market caps at 30 Nov 2023, the only ones the code uses, match exactly;
- the monthly returns have a correlation of about 0.99 with the Refinitiv series and a median absolute difference of about 0.

The results are therefore close to the ones in the report, but not identical.

## Repository layout

```
portfolio-black-litterman/
├── src/
│   ├── Project.mlx            # main live script (with post-delivery corrections and their outputs)
│   ├── Project_export.m       # plain-text export of Project.mlx, for reading on GitHub
│   ├── load_stocks.m          # reads every CSV of Dataset/ into a containers.Map
│   ├── extract_data.m         # dates, names, returns and market caps from the map
│   ├── plot_stocks.m          # plots of the stock series
│   ├── subplots_stocks.m      # one subplot per stock
│   ├── path_to_data.m         # relative path to Dataset/
│   └── load_one_stock.m       # CSV import function provided by the course (Prof. Azzone)
├── report/
│   └── FQ_AssetManagement_Report.pdf   # submitted report (Italian)
├── figures/                   # images used in this README
├── download_data.py           # rebuilds Dataset/ from Yahoo Finance
├── CORRECTIONS.md             # post-delivery corrections, before / after results
├── README_original_it.txt     # the group's original run note (Italian)
└── Dataset/                   # created by download_data.py, git-ignored
```

## Notes

- The report is in Italian. Code comments mix Italian and English.
- The MATLAB files are kept as submitted except for the post-delivery corrections in `Project.mlx` (Question 7, see [CORRECTIONS.md](CORRECTIONS.md)) and, in `load_one_stock.m`, the removal of a usage-example comment containing a local file path.
- The figures in `figures/` come from the outputs saved in `Project.mlx` and from the report, except the portfolio-weights chart, which shows the market and tangency weights printed by the live script and the corrected Black-Litterman weights.

## Authors

Group 4: **Riccardo Cupi**, **Santo Mancuso**, **Edoardo Nebiolo**, **Andrea Riparbelli**. Group project for the Asset Management course (Professors Michele Azzone and Emilio Barucci), Master in Quantitative Finance, POLIMI Graduate School of Management, 2023-2024.
