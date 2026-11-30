# Quantitative Finance Projects

Group projects I carried out during the **Master in Quantitative Finance** at **POLIMI Graduate School of Management** (Milan, Italy), academic year 2023-2024.

They cover four areas of quantitative finance: **derivatives pricing**, **risk management**, **portfolio management** and **machine learning for finance**. Each project folder has its own README covering the objective, method, equations, how to run it and the results.

## Projects

| Area | Project | Topics | Tools | Year |
|---|---|---|---|---|
| Derivatives pricing | [Evaluation of financial products](derivatives-pricing) | Cap/floor implied term and forward volatility surfaces (shifted-lognormal Black vs Bachelier, Choi et al. 2021 approximation), CDS hazard-rate bootstrapping, unilateral CVA (analytic vs Monte Carlo), digital put by Crank-Nicolson and implicit Euler with convergence study | Python, Excel | 2024 |
| Risk management | [VaR and tail dependence of sovereign bonds](var-tail-dependence-sovereign-bonds) | 1-month 99% VaR of a EUR 22bn euro-area government bond portfolio (Delta-Normal, historical simulation, Monte Carlo with Normal and Student-t shocks), empirical copula, lower/upper tail dependence coefficients | Excel/VBA, Python | 2024 |
| Portfolio management | [Portfolio optimization and Black-Litterman views](portfolio-black-litterman) | Exponential mean, shrinkage toward constant correlation, efficient frontier with risk-free asset, constrained frontiers, CAPM alpha/beta, Black-Litterman implied returns and views | MATLAB | 2024 |
| Machine learning | [S&P 500 news headlines classifier](ml-news-sentiment-sp500) | Web scraping of Google News headlines, text cleaning, next-day direction labelling, bag-of-words models (logistic regression, SVM, XGBoost), word embeddings (GloVe, word2vec), DistilBERT fine-tuning | Python (scikit-learn, gensim, TensorFlow, transformers) | 2024 |

## Skills demonstrated

- **Derivatives:** interest-rate caps/floors, Black and Bachelier models, implied volatility inversion and bootstrapping, credit default swaps, counterparty credit risk (CVA), PDE methods for option pricing
- **Risk management:** parametric, historical and Monte Carlo VaR, fat-tailed distributions, copulas and tail dependence
- **Portfolio management:** mean-variance optimization, covariance shrinkage, constrained optimization, CAPM, Black-Litterman
- **Machine learning and NLP:** data collection by scraping, text preprocessing, supervised classification, word embeddings, transformer fine-tuning
- **Tools:** Python (NumPy, pandas, SciPy, scikit-learn, matplotlib, Jupyter), MATLAB (Live Scripts, Optimization and Statistics toolboxes), Excel/VBA

## Repository layout

```
quant_finance_projects/
├── derivatives-pricing/
├── var-tail-dependence-sovereign-bonds/
├── portfolio-black-litterman/
└── ml-news-sentiment-sp500/
```

Each project follows the same structure:

| Folder | Contents |
|---|---|
| `src/` | notebooks, scripts, workbooks and the input data they read |
| `report/` | written report as submitted (PDF) |
| `figures/` | result figures, where available |

## Running the code

- **Python projects:** Python 3.10 or later. Install the project's dependencies with `pip install -r requirements.txt` and run the notebooks from their own folder, since they read input files by relative name.
- **MATLAB project:** MATLAB R2021b or later. The input data are rebuilt first with `download_data.py` (see that project's README).
- The code, notebooks and workbooks are kept exactly as submitted for the exams. Comments and two of the reports are partly in **Italian**.

## Data and files not included

Some inputs could not be published. Each project README explains what is missing, why, and how the project can still be run or read:

- **Licensed market data:** the Refinitiv Eikon stock data of the portfolio project are replaced by a script that rebuilds the same files from Yahoo Finance.
- **Course data:** the cap/floor market data workbook of the derivatives project was provided by the course and is not included, so that notebook is shown with its saved outputs only.
- **Confidential content:** the risk project's data workbook is published as a reduced copy holding only the sheets the notebook reads.
- **Not part of the projects:** plagiarism-check receipts, assignment texts and lecture material by the professors.

## Authors

All projects are group work. The team members are credited in each project's README.
