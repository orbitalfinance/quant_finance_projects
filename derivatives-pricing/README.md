# Evaluation of Financial Products: Cap/Floor Volatility, CDS and CVA, Digital Option PDE

## Context

Group project for the *Evaluation of Financial Products* course, Master in Quantitative Finance, POLIMI Graduate School of Management, a.y. 2023-2024.
Done by Group 3: Omar Arab, Riccardo Cupi, Santo Mancuso, Emanuele Manzoni and Edoardo Nebiolo.

The project has three independent exercises, each with its own notebook. The written report (`report/report_derivatives_valuation.pdf`, in English) covers all three.

## Objective

1. **Cap/floor volatility (Ex. 1):** from EUR yield curves and cap/floor market prices as of 31 October 2019, build the implied **term** and **forward** volatility surfaces under the shifted-lognormal (Black) and normal (Bachelier) models, study how the shift affects the numerical inversion, and compare with the approximate lognormal-to-normal conversion of Choi et al. (2021).
2. **CDS bootstrapping and CVA (Ex. 2):** bootstrap piecewise-constant default intensities from two quoted CDS upfronts, compute survival probabilities, then compute the unilateral CVA of an uncollateralised forward with that counterparty, analytically and by Monte Carlo.
3. **Digital put by PDE (Ex. 3):** price a cash-or-nothing put under Black-Scholes with Crank-Nicolson and implicit Euler finite differences and measure the convergence order against the closed form.

## Method

### Ex. 1: implied cap/floor volatility surfaces

A cap/floor is a sum of caplets/floorlets on the IBOR forward $F_{x,i}(t)$ (EURIBOR 3M up to 2 years, 6M beyond), discounted on the EUR OIS curve:

$$
CF(t;T,K,\omega) = N\sum_{i} P_d(t,T_i)\,\tau_x(T_{i-1},T_i)\;\mathrm{Price}\big[F_{x,i}(t),K,v_i,\omega\big],\qquad \omega=\pm1 .
$$

The two pricing models are

$$
\mathrm{Bach}[F,K,v,\omega] = \omega(F-K)\,\Phi(\omega d) + \sqrt v\,\phi(d),\quad d=\frac{F-K}{\sqrt v},
$$

$$
\mathrm{Black}[\tilde F,\tilde K,v,\omega] = \omega\big[\tilde F\,\Phi(\omega d_+) - \tilde K\,\Phi(\omega d_-)\big],\quad d_\pm=\frac{\ln(\tilde F/\tilde K)\pm v/2}{\sqrt v},\quad \tilde F=F+\lambda,\ \tilde K=K+\lambda .
$$

- **Term volatility:** one flat volatility per cap/floor, found by minimising $|P^{mkt} - P^{model}(\sigma)|$ with `scipy.optimize.minimize`.
- **Forward volatility:** piecewise constant in time. Moving along each strike column, the volatility of the new caplets between two consecutive maturities is solved so that the previous market price plus the new caplets matches the next market price. The 3M/6M switch at 2 years is handled explicitly.
- **Shift sensitivity:** the shifted-Black surfaces are recomputed for shifts from 0.03 down to 0.01 (step 0.001). As the shift approaches $|K|$ for the most negative strikes, the inversion becomes ill-conditioned and the volatility explodes.
- **Choi et al. (2021):** the shifted-lognormal forward volatilities are mapped to normal volatilities with

$$
\sigma_N \simeq \sigma_{SLN}\sqrt{\tilde F\tilde K}\;\frac{1+\frac{1}{24}\ln^2(\tilde F/\tilde K)}{1+\frac{1}{24}\sigma_{SLN}^2\,\tau}
$$

and compared with the Bachelier forward surface. The forward is taken as constant over each forward period, which is an approximation.

### Ex. 2: CDS hazard-rate bootstrapping and CVA

Trade date 20 Dec 2022; standard CDS with 1% running coupon, recovery 40%, flat zero rate 3%, quarterly IMM dates, end-of-period default-leg payments. Quoted upfronts: 8.26% (3Y, 20 Dec 2025) and 11.76% (5Y, 20 Dec 2027). With survival $Q(t_i)=e^{-\int_0^{t_i}\lambda(s)ds}$ and $\lambda$ piecewise constant on [0y, 3y] and [3y, 5y]:

$$
UF = \underbrace{LGD\sum_i P(0,t_i)\big[Q(t_{i-1})-Q(t_i)\big]}_{\text{protection leg}} \;-\; \underbrace{s\sum_i \alpha_i\,P(0,t_i)\,Q(t_i)}_{\text{premium leg}} .
$$

$\lambda_1$ is solved on the 3Y CDS, then $\lambda_2$ on the 5Y CDS with $\lambda_1$ fixed, using Excel Solver (`cds excel.xlsx`).

For the CVA, the underlying follows Bachelier dynamics $dX_t=\sigma\,dW_t$ under $\mathbb Q$, and the bank is long a forward paying $K$ at $T$. With no collateral and no other trades, the positive exposure at default time $s$ is a Bachelier call, so

$$
CVA = -\,lgd\int_0^T D(0,s)\;\mathbb E^{\mathbb Q}\big[(X_s-K)^+\big]\;\lambda e^{-\lambda s}\,ds ,
$$

with $lgd=60\%$, $X_0=150$, $\sigma=40\ \mathrm{EUR\,y^{-1/2}}$, $K=170$, $T=2.5$y and $\lambda=6.89\%$ from Part I. The integral is evaluated with the trapezoidal rule on 8,000 time steps; the Monte Carlo check samples exponential default times, prices the exposure at each $\tau\le T$ and builds a 98% confidence interval.

### Ex. 3: digital put by finite differences

Payoff $\varphi(S)=\mathbf 1_{S<K}$, GBM with $S_0=K=1$, $r=0.1\%$, $\sigma=0.4$, $T=2$. In $x=\ln S$ the pricing PDE is

$$
\frac{\partial V}{\partial t} + \Big(r-\frac{\sigma^2}{2}\Big)\frac{\partial V}{\partial x} + \frac{\sigma^2}{2}\frac{\partial^2 V}{\partial x^2} - rV = 0 ,
$$

solved backward on the truncated domain $S\in[0.02, 6]$ with centred differences in space, $M=1600$ time steps and $N\in\{50,\dots,1600\}$ space steps, using the $\theta$-scheme with $\theta=\tfrac12$ (Crank-Nicolson) and implicit Euler. The reference is the Black-Scholes price $e^{-rT}\Phi(-d_2)$. The convergence order is estimated with $p\approx\log_2\big|(u_{N}-u)/(u_{2N}-u)\big|$ against the reference and with $p\approx\log_2\big|(u_{N}-u_{2N})/(u_{2N}-u_{4N})\big|$ from three successive grids.

## How to run

- Python 3.10 or later.
- `pip install -r requirements.txt` (numpy, pandas, scipy, matplotlib, openpyxl, jupyter).
- Start Jupyter and open a notebook **from its own folder** (the notebooks use relative paths), then run all cells:
  - `src/cds-cva/PythonCVA.ipynb` and `src/digital-put-pde/progettoMarazzina.ipynb` are self-contained and run as-is. The full convergence study in `progettoMarazzina.ipynb` (grids up to N = 1600 with dense linear solves) is slow and can take tens of minutes on a laptop CPU; the saved outputs already show the results.
  - `src/cds-cva/cds excel.xlsx` opens in Excel or LibreOffice; the hazard rates were found with Excel Solver.
  - `src/cap-floor-volatility/Cap&Floor.ipynb` needs the market data workbook, see below.

## Data and files not included

- **`Assignment_FI.xlsm`** (Ex. 1): the course-provided market data workbook with the EUR yield curves (OIS, EURIBOR 3M and 6M) and the cap/floor price and volatility surfaces as of 31 October 2019. It is not part of this repository: it is course material, not redistributable, and no longer available to the author. As a result `Cap&Floor.ipynb` cannot be re-executed. Its saved outputs (tables and plots) and the report show all the results. When it is run with the workbook in the same folder, the notebook also writes `matrice_*.xlsx` tables (e.g. `matrice_Bach_fwd.xlsx`, `matrice_Choi.xlsx`) next to itself.
- The other two exercises need no external data.
- Plagiarism-check (Turnitin) copies of the report and the professors' lecture material are also excluded.

## Results

### Ex. 1: cap/floor volatility surfaces

The grid covers 13 strikes from -1.5% to 10% and 16 maturities from 1 to 30 years; cells without a market price (zero time value) are left empty.

- **Shifted-Black term surface (shift 0.03):** the recomputed volatilities reproduce the market prices and match the volatilities given in the workbook, except at strike -0.25% for 12 and 15 months, where the market price is 1 bp at both maturities. Values range from about 5% (short maturities, strikes near -0.5%) to about 23% (strike -1.5%, 20-30 years); for example 13.95% at 10Y and 15.13% at 30Y for strike -0.25%.
- **Shift sensitivity:** with a shift of 0.018 the same surface reaches 73% at strike -1.5% and 30Y (22.7% with shift 0.03). The report notes that with a shift of 0.016 the volatilities become very large, and at 0.014 the -1.5% strike column has zero time value.
- **Bachelier forward surface:** normal volatilities mostly between about 0.13% and 1.46% (13 to 146 bp), increasing with strike for the long maturities (for example 0.50% at strike -1.5% and 1.00% at strike 10% for 30Y). A few cells stand out (strike 10% at 8Y, the -0.25% strike at short maturities); the report traces them to the input prices and the term surface, not to the bootstrap.
- **Choi et al. (2021):** the converted shifted-lognormal forward volatilities are close to the Bachelier forward surface; the outlying cells are the same in both.

### Ex. 2: CDS and CVA

| Quantity | Value |
|---|---|
| $\lambda_1$ on [0y, 3y] | 6.886% |
| $\lambda_2$ on [3y, 5y] | 5.896% |
| Survival probability at 1y / 2y / 3y / 4y / 5y | 0.9326 / 0.8695 / 0.8109 / 0.7638 / 0.7195 |
| Analytic CVA (per unit of underlying) | -0.7742 |
| Monte Carlo CVA, report run | -0.7804, 98% CI [-0.7959, -0.7650] |
| Monte Carlo CVA, saved notebook run | -0.7711, 98% CI [-0.7759, -0.7662] |

The fitted bootstrap reproduces the upfronts (8.260% and 11.760%). The Monte Carlo has no fixed seed, so its figures change from run to run; the analytic value lies inside both confidence intervals. The notebook also plots the distribution of the simulated default times and of the CVA values.

### Ex. 3: digital put

Black-Scholes reference price: **0.60878**.

| N | Crank-Nicolson | Implicit Euler |
|---|---|---|
| 50 | 0.62524 | 0.62524 |
| 100 | 0.60558 | 0.60557 |
| 200 | 0.61510 | 0.61509 |
| 400 | 0.61027 | 0.61026 |
| 800 | 0.60785 | 0.60784 |
| 1600 | 0.60906 | 0.60905 |

Both schemes converge to the closed-form price and agree to about $10^{-5}$ at every grid size; with $M=1600$ time steps the error is dominated by the space discretisation. The order estimated from three successive grids is close to 1 for both schemes (1.046, 0.980, 0.997, 1.005). The order measured against the Black-Scholes price oscillates with N (Crank-Nicolson: 2.36, -0.98, 2.08, 0.70, 1.71), since the error changes sign as the grid refines around the payoff discontinuity at $S=K$.

## Repository layout

```
derivatives-pricing/
├── README.md
├── requirements.txt
├── report/
│   └── report_derivatives_valuation.pdf   written report (English)
└── src/
    ├── cap-floor-volatility/
    │   └── Cap&Floor.ipynb                Ex. 1: term/forward vol surfaces, shift study, Choi (2021)
    ├── cds-cva/
    │   ├── cds excel.xlsx                 Ex. 2 Part I: hazard-rate bootstrapping (Excel Solver)
    │   └── PythonCVA.ipynb                Ex. 2 Part II: unilateral CVA, analytic and Monte Carlo
    └── digital-put-pde/
        └── progettoMarazzina.ipynb        Ex. 3: Crank-Nicolson and implicit Euler, convergence order
```

## Notes

- The notebooks and the workbook are kept exactly as they were submitted. Code comments, variable names and plot labels are partly in Italian.
- The report section headings use the Italian word *Esercizio* (exercise).

## Authors and credits

**Group 3:** Omar Arab, Riccardo Cupi, Santo Mancuso, Emanuele Manzoni, Edoardo Nebiolo.

Exercises set by Proff. Terraneo, Daluiso and Marazzina for the *Evaluation of Financial Products*, Master in Quantitative Finance, POLIMI Graduate School of Management, a.y. 2023-2024.
