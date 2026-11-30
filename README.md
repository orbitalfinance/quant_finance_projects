# Quantitative Finance Projects

**Group projects from the Master in Quantitative Finance at POLIMI Graduate School of Management (Milan), academic year 2023-2024.**

![Python](https://img.shields.io/badge/Python-3.10+-3776AB?logo=python&logoColor=white)
![MATLAB](https://img.shields.io/badge/MATLAB-R2021b+-e16737?logo=mathworks&logoColor=white)
![Excel](https://img.shields.io/badge/Excel-VBA-217346?logo=microsoftexcel&logoColor=white)
![Jupyter](https://img.shields.io/badge/Jupyter-notebooks-F37626?logo=jupyter&logoColor=white)

Four projects across the main areas of quantitative finance: **derivatives pricing**, **risk management**, **portfolio management** and **machine learning**. Each one has its own page with the objective, the method and its equations, the results with figures, and how to run the code.

## Projects

<table>
<tr>
<td width="50%" valign="top">

### [Derivatives pricing](derivatives-pricing)

<a href="derivatives-pricing"><img src="derivatives-pricing/figures/capfloor_term_vol_shift_sensitivity.png" width="100%"></a>

Cap/floor implied volatility surfaces (shifted Black vs Bachelier, Choi et al. 2021), CDS hazard-rate bootstrapping and CVA, digital put priced with Crank-Nicolson and implicit Euler.

`Python` `Excel` `SciPy`

</td>
<td width="50%" valign="top">

### [VaR and tail dependence](var-tail-dependence-sovereign-bonds)

<a href="var-tail-dependence-sovereign-bonds"><img src="var-tail-dependence-sovereign-bonds/figures/var_by_method.png" width="100%"></a>

1-month 99% VaR of a EUR 22bn euro-area government bond portfolio (Delta-Normal, historical, Monte Carlo) and tail dependence between countries with empirical copulas.

`Excel/VBA` `Python` `pycop`

</td>
</tr>
<tr>
<td width="50%" valign="top">

### [Portfolio optimization and Black-Litterman](portfolio-black-litterman)

<a href="portfolio-black-litterman"><img src="portfolio-black-litterman/figures/efficient_frontiers_constraints.png" width="100%"></a>

Shrinkage covariance, efficient frontiers with and without constraints, CAPM alpha and beta, Black-Litterman implied returns and views on six S&P 500 stocks.

`MATLAB` `fmincon` `fitlm`

</td>
<td width="50%" valign="top">

### [S&P 500 news headlines classifier](ml-news-sentiment-sp500)

<a href="ml-news-sentiment-sp500"><img src="ml-news-sentiment-sp500/figures/accuracy_by_model.png" width="100%"></a>

Scraped Google News headlines labelled with the stock's price move, classified with bag-of-words models, word embeddings and a fine-tuned DistilBERT.

`Python` `scikit-learn` `transformers`

</td>
</tr>
</table>

## Summary

| Area | Project | Main topics | Tools |
|---|---|---|---|
| Derivatives pricing | [Evaluation of financial products](derivatives-pricing) | Caps/floors, implied and forward volatility, CDS, CVA, finite-difference PDE pricing | Python, Excel |
| Risk management | [VaR and tail dependence of sovereign bonds](var-tail-dependence-sovereign-bonds) | Parametric, historical and Monte Carlo VaR, fat tails, copulas, tail dependence | Excel/VBA, Python |
| Portfolio management | [Portfolio optimization and Black-Litterman](portfolio-black-litterman) | Mean-variance optimization, covariance shrinkage, CAPM, Black-Litterman | MATLAB |
| Machine learning | [S&P 500 news headlines classifier](ml-news-sentiment-sp500) | Web scraping, NLP preprocessing, classification, word embeddings, transformers | Python |

## Skills demonstrated

- **Derivatives:** interest-rate caps and floors, Black and Bachelier models, implied volatility inversion and bootstrapping, credit default swaps, counterparty credit risk (CVA), PDE methods for option pricing
- **Risk management:** parametric, historical and Monte Carlo VaR, fat-tailed distributions, copulas and tail dependence
- **Portfolio management:** mean-variance optimization, covariance shrinkage, constrained optimization, CAPM, Black-Litterman
- **Machine learning and NLP:** data collection by scraping, text preprocessing, supervised classification, word embeddings, transformer fine-tuning
- **Tools:** Python (NumPy, pandas, SciPy, scikit-learn, matplotlib, Jupyter), MATLAB (Live Scripts, Optimization and Statistics toolboxes), Excel/VBA

## Repository layout

```
quant_finance_projects/
├── derivatives-pricing/                  # caps/floors, CDS and CVA, digital option PDE
├── var-tail-dependence-sovereign-bonds/  # VaR and tail dependence
├── portfolio-black-litterman/            # mean-variance and Black-Litterman
└── ml-news-sentiment-sp500/              # news headlines classification
```

Each project follows the same structure:

| Folder | Contents |
|---|---|
| `src/` | notebooks, scripts, workbooks and the input data they read |
| `report/` | written report as submitted (PDF) |
| `CORRECTIONS.md` | post-delivery corrections and their effect on the results |
| `figures/` | figures shown in the project page |

## Running the code

- **Python projects:** Python 3.10 or later. Install the dependencies with `pip install -r requirements.txt` in the project folder and run the notebooks from their own folder, since they read input files by relative name.
- **MATLAB project:** MATLAB R2021b or later. The input data are rebuilt first with `download_data.py` (see the project page).
- The code, notebooks and workbooks are the submitted versions with the post-delivery corrections described below. Comments and two of the reports are partly in **Italian**.

## Post-delivery corrections

After delivery, the projects were reviewed and the errors found were corrected. Every changed line is marked `Post-delivery correction` in the code, and each project has a `CORRECTIONS.md` with the error, the fix and its effect on the results (before and after). The PDF reports are unchanged. The original version of every file is preserved at the git tag [`as-submitted`](https://github.com/orbitalfinance/quant_finance_projects/tree/as-submitted).

| Project | Main corrections | Effect on results |
|---|---|---|
| [Derivatives pricing](derivatives-pricing/CORRECTIONS.md) | Choi et al. (2021) denominator, CDS survival-probability table, CVA Monte Carlo size and seed | CDS survival table and Monte Carlo CVA recomputed; Choi surface corrected in code, not recomputable (input data unavailable) |
| [VaR and tail dependence](var-tail-dependence-sovereign-bonds/CORRECTIONS.md) | Empirical upper and lower tail dependence estimators and threshold grid, mislabelled heatmaps, pandas 3 compatibility | Tail dependence coefficients recomputed; VaR results unchanged |
| [Portfolio and Black-Litterman](portfolio-black-litterman/CORRECTIONS.md) | Black-Litterman weights with the exponential-mean view, per-view uncertainty matrix, PEAK view certainty | Black-Litterman portfolios recomputed; frontier, CAPM and market portfolio unchanged |
| [News headlines classifier](ml-news-sentiment-sp500/CORRECTIONS.md) | Swapped rows in two classification reports, scraping test setting, `min_df` text | Per-class metrics relabelled; accuracies and conclusions unchanged |

## Data and files not included

Some inputs could not be published. Each project page explains what is missing, why, and how the project can still be run or read:

| What | Why | What was done instead |
|---|---|---|
| Refinitiv Eikon stock data (portfolio project) | Licensed data, not redistributable | `download_data.py` rebuilds the same files from Yahoo Finance |
| Cap/floor market data workbook (derivatives project) | Course material, not available | The notebook is shown with its saved outputs, the report has all results |
| Institutional portfolio sheet in the risk data workbook | Confidential course data | A reduced copy with only the sheets the notebook reads |
| Plagiarism-check receipts, assignment texts, lecture material | Administrative or professors' material | Not needed to read or run the projects |

## Authors

All projects are group work; the team members are credited on each project page.
