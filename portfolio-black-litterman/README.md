# Portfolio Optimization and Black-Litterman Views

## Context

Asset Management assignment ("Gestione dei Portafogli") of the Master in Quantitative Finance, POLIMI Graduate School of Management, a.y. 2023-2024. Professors Michele Azzone and Emilio Barucci. Deadline 10/01/2024.
Done by Group 4: Riccardo Cupi, Santo Mancuso, Edoardo Nebiolo, Andrea Riparbelli.

Each group received monthly data on six S&P 500 stocks. Group 4 had **BWA** (BorgWarner, automotive), **FI** (Fiserv, payments technology), **MNST** (Monster Beverage), **PEAK** (Healthpeak Properties, healthcare real estate), **RF** (Regions Financial, banking) and **SO** (Southern Company, utilities), from January 2004 to November 2023. The S&P 500 index (SPX) is used as the market proxy.

## Objective

1. Describe the six stocks (sector, structure, key balance-sheet ratios).
2. Estimate the expected returns with an exponential average and the covariance matrix with shrinkage toward constant correlation.
3. Plot the efficient frontier with a risk-free asset ($R_f = 2\%$ per year) and find the tangency portfolio and the minimum-variance portfolio (MVP).
4. Plot the frontier under two constraints ($w_1 + w_2 = 0.5$; $w_i \ge 10\%$ for every stock) and comment on the portfolio with a 0.5% monthly expected return.
5. Estimate CAPM alphas and betas against the S&P 500.
6. Compute the Black-Litterman implied returns and the market portfolio (market = the six stocks).
7. Formulate Black-Litterman views and comment on the resulting portfolios.

## Method

Returns $r_t$ are monthly total returns, $t = 1, \dots, N$. Stocks are ordered alphabetically (BWA, FI, MNST, PEAK, RF, SO), so $w_1, w_2$ are BWA and FI.

**Exponential mean** ($\lambda = 0.01$), compared with the sample mean through a log variation:

$$\mu_{exp} = \frac{\sum_{t=1}^{N} e^{-\lambda (N-t)}\, r_t}{\sum_{t=1}^{N} e^{-\lambda (N-t)}}$$

**Shrinkage toward constant correlation** ($k = 0.3$). With $\bar\rho$ the average off-diagonal sample correlation and $D = \mathrm{diag}(\sigma_i)$:

$$\Sigma_{CC} = D\,\big[\bar\rho\,\mathbf 1\mathbf 1^\top + (1-\bar\rho) I\big]\,D, \qquad \Sigma_{SCC} = (1-k)\,\hat\Sigma + k\,\Sigma_{CC}$$

**Efficient frontier.** With $A = \mathbf 1^\top\Sigma^{-1}\mu$, $B = \mu^\top\Sigma^{-1}\mu$, $C = \mathbf 1^\top\Sigma^{-1}\mathbf 1$, $D = BC - A^2$ and the monthly risk-free rate $R_f = 0.02/12$:

- risky assets only: $\sigma^2(m) = \frac{C}{D}\left(m - \frac{A}{C}\right)^2 + \frac{1}{C}$, with the MVP at $m = A/C$, $\sigma^2 = 1/C$;
- with the risk-free asset: $\sigma^2(m) = \frac{(m - R_f)^2}{B - 2AR_f + CR_f^2}$;
- tangency portfolio: $w_T = \dfrac{\Sigma^{-1}(\mu - R_f\mathbf 1)}{\mathbf 1^\top\Sigma^{-1}(\mu - R_f\mathbf 1)}$.

**Constrained frontiers.** For each target return $m$, `fmincon` solves $\min_w w^\top\Sigma_{SCC}w$ subject to $w^\top(\mu - R_f) = m - R_f$, plus either $w_1 + w_2 = 0.5$ or $w_i \ge 0.1$.

**CAPM.** For each stock, `fitlm` regresses the excess return on the market excess return, where the market return is computed from the SPX close prices:

$$r_{i,t} - R_f = \alpha_i + \beta_i\,(r_{M,t} - R_f) + \varepsilon_{i,t}$$

**Black-Litterman.** Market weights $w_{mkt}$ come from the market caps at 30 Nov 2023. With $\tau = 1$, the implied excess returns are $\Pi = \tau\,\Sigma\,w_{mkt}$. A view $P\mu = Q$ with certainty $c \in (0,1)$ gets the uncertainty $\Omega = \frac{1-c}{c}\,P\Sigma P^\top$, and the posterior is

$$\mu_{BL} = \big[(\tau\Sigma)^{-1} + P^\top\Omega^{-1}P\big]^{-1}\big[(\tau\Sigma)^{-1}\Pi + P^\top\Omega^{-1}Q\big], \qquad \Sigma_{BL} = \big[\Sigma^{-1} + P^\top\Omega^{-1}P\big]^{-1}$$

The Black-Litterman portfolio is $w \propto \Sigma_{BL}^{-1}\mu_{BL}$, normalized so that $\sum_i w_i = 1$. The views, formulated for the month after the sample (December 2023):

| View | Stocks | $Q$ | Source |
|---|---|---|---|
| 1 | MNST (absolute) and FI - SO (relative) | MNST: historical mean or exponential mean (about 2%); FI - SO: difference of historical means (about +0.4%) | historical / exponential averages; FI and SO have the lowest variances and stable means |
| 2 | PEAK (absolute) | 4% | news: Healthpeak / Physicians Realty merger announced on 30 Oct 2023 (MarketLine, via Refinitiv) |
| 3 | BWA (absolute) | 1.556% | GARCH projection, value entered directly in the live script (live script only, not in the report) |

## Data

The original inputs were monthly **Refinitiv Eikon** exports (`1 Month Total Return`, `Company Market Cap`, `Price Close`). Refinitiv data cannot be redistributed, so these files are not in the repository.

`download_data.py` rebuilds the `Dataset/` folder from **Yahoo Finance** (via `yfinance`) in exactly the same CSV format and with the same file names (`BWA.N.csv`, `FI.N.csv`, `MNST.OQ.csv`, `PEAK.N.csv`, `RF.N.csv`, `SO.N.csv`, `SPX.csv`), so the MATLAB code runs unchanged:

- `1 Month Total Return` is the monthly change of Yahoo's dividend-adjusted close.
- `Price Close` is the as-traded close (Yahoo's split adjustment is undone).
- `Company Market Cap` is the close times the shares outstanding at 30 Nov 2023 (from the companies' filings). Only the last row is used by the code, for the market weights.
- Fiserv and Healthpeak changed tickers (FISV / FI and PEAK / DOC). The script tries each known ticker and keeps the original file names.

The rebuilt data was checked against the original Refinitiv files:

- the market caps at 30 Nov 2023, the only ones the code uses, match exactly;
- the monthly returns have a correlation of about 0.99 with the Refinitiv series and a median absolute difference of about 0.

The results are therefore close to the ones in the report, but not identical. `Dataset/` is git-ignored, since the Yahoo data is not redistributed either.

## How to run

1. Rebuild the data (Python 3):

   ```bash
   pip install yfinance pandas
   python download_data.py
   ```

2. MATLAB **R2021b or later**, with the **Statistics and Machine Learning Toolbox** (`fitlm`, `corr`) and the **Optimization Toolbox** (`fmincon`).
3. Open `src/Project.mlx` and press **Run**. The path to `Dataset/` is relative (`path_to_data.m`), so nothing has to be edited. The run takes about one minute.

As a live script, it is best read with the outputs shown next to the code. `src/Project_export.m` is a plain-text export of the same live script, added so the code can be read on GitHub. `README_original_it.txt` is the group's original run note (in Italian).

## Results

The numbers below are the ones of the submitted report, computed on the Refinitiv data. A run on the rebuilt Yahoo data gives close but not identical values.

**Expected returns (monthly).** The exponential mean gives less weight to old observations. It lowers the means of MNST, PEAK and BWA and raises the one of RF.

| | BWA | FI | MNST | PEAK | RF | SO |
|---|---|---|---|---|---|---|
| Historical mean | 0.0122 | 0.0126 | 0.0346 | 0.0072 | 0.0047 | 0.0087 |
| Exponential mean | 0.0081 | 0.0125 | 0.0208 | 0.0017 | 0.0071 | 0.0089 |

**Correlations.** The largest sample correlations are BWA-PEAK (0.45), BWA-FI (0.44) and PEAK-SO (0.44); the lowest are RF-SO (0.11) and BWA-SO (0.12). MNST is the only stock with a correlation below 25% with all the others. Shrinkage toward constant correlation softens the extreme values.

**Tangency portfolio.** Volatility 5.11% and expected return 1.47% (monthly). It is concentrated on SO and FI, with short positions in BWA and PEAK:

| | BWA | FI | MNST | PEAK | RF | SO |
|---|---|---|---|---|---|---|
| $w_T$ | -0.0163 | 0.4373 | 0.1822 | -0.2839 | 0.0042 | 0.6766 |

**Constrained frontiers.** Both frontiers lie inside the unconstrained one; the $w_i \ge 10\%$ constraint is the stronger of the two. The portfolio with $w_i = 0.1$ for every stock sits at $\sigma = 0.0323$, $E[r] = 0.0064$, and no portfolio with a lower return meets this constraint. In particular, no portfolio with a 0.5% monthly return satisfies it, and at that return level the portfolio with the risk-free asset has the lowest volatility.

**CAPM.**

| | BWA | FI | MNST | PEAK | RF | SO |
|---|---|---|---|---|---|---|
| $\alpha$ | 0.0030 | 0.0059 | 0.0291 | 0.0003 | -0.0041 | 0.0052 |
| p-value $\alpha$ | 0.53 | 0.049 | 0.0003 | 0.94 | 0.47 | 0.053 |
| $\beta$ | 1.464 | 0.981 | 0.752 | 1.006 | 1.393 | 0.350 |

All betas are significant at 99%. Alpha is significant at 1% only for MNST, at 5% also for FI and at 10% also for SO, all three positive. The report links the large MNST alpha to the growth of the energy-drink market.

**Black-Litterman market portfolio and implied returns** (caps at 30 Nov 2023):

| | BWA | FI | MNST | PEAK | RF | SO |
|---|---|---|---|---|---|---|
| $w_{mkt}$ | 0.0322 | 0.3185 | 0.2332 | 0.0385 | 0.0630 | 0.3146 |
| $\Pi$ | 0.0023 | 0.0022 | 0.0049 | 0.0018 | 0.0023 | 0.0012 |

The implied returns are far from the historical means, while the market portfolio is much more diversified than the tangency portfolio.

**Black-Litterman portfolios.**

| View | BWA | FI | MNST | PEAK | RF | SO |
|---|---|---|---|---|---|---|
| 1: MNST + FI-SO spread | 0.0093 | 0.2832 | 0.4679 | 0.0112 | 0.0183 | -0.0998 |
| 2: PEAK news view | 0.0033 | 0.0325 | 0.0238 | 0.9018 | 0.0064 | 0.0321 |

View 1 moves the weight to MNST and turns SO into a short position. View 2 puts about 90% of the capital on PEAK. The report then compares the views with December 2023: MNST returned 4.87% and the FI-SO spread was about 3%, both above the views; PEAK returned 14.57%, well above the 4% view.

## Repository layout

```
portfolio-black-litterman/
├── src/
│   ├── Project.mlx            # main live script (original, with outputs)
│   ├── Project_export.m       # plain-text export of Project.mlx, for reading on GitHub
│   ├── load_stocks.m          # reads every CSV of Dataset/ into a containers.Map
│   ├── extract_data.m         # dates, names, returns and market caps from the map
│   ├── plot_stocks.m          # plots of the stock series
│   ├── subplots_stocks.m      # one subplot per stock
│   ├── path_to_data.m         # relative path to Dataset/
│   └── load_one_stock.m       # CSV import function provided by the course (Prof. Azzone)
├── report/
│   └── FQ_AssetManagement_Report.pdf   # submitted report (Italian)
├── download_data.py           # rebuilds Dataset/ from Yahoo Finance
├── README_original_it.txt     # the group's original run note (Italian)
└── Dataset/                   # created by download_data.py, git-ignored
```

## Not included

- The professors' assignment text.
- The professor's distribution archive with all groups' data.
- The plagiarism-check (Turnitin) receipt.
- The Word version of the report (the PDF is kept).
- An unfinished Python / GARCH stub. The BWA view value it was meant to produce is entered directly in the live script.

## Notes

- The report is in Italian. Code comments mix Italian and English.
- The MATLAB files are kept as submitted. The only change is in `load_one_stock.m`, where a usage-example comment containing a local file path was removed; the code is unchanged.

## Authors

Group 4: **Riccardo Cupi**, **Santo Mancuso**, **Edoardo Nebiolo**, **Andrea Riparbelli**. Master in Quantitative Finance, POLIMI Graduate School of Management, 2023-2024.
