# Evaluation of Financial Products: Cap/Floor Volatility, CDS and CVA, Digital Option PDE

**Three pricing exercises: implied cap/floor volatility surfaces under shifted-Black and Bachelier, CDS hazard-rate bootstrapping with a unilateral CVA, and a digital put priced by finite differences.**

![Python](https://img.shields.io/badge/Python-3.10+-3776AB?logo=python&logoColor=white)
![Jupyter](https://img.shields.io/badge/Jupyter-notebooks-F37626?logo=jupyter&logoColor=white)
![Excel](https://img.shields.io/badge/Excel-Solver-217346?logo=microsoftexcel&logoColor=white)
![SciPy](https://img.shields.io/badge/SciPy-optimize%20%7C%20stats-8CAAE6?logo=scipy&logoColor=white)
![Topic](https://img.shields.io/badge/Topic-derivatives%20pricing-555555)

<p align="center"><img src="figures/capfloor_term_vol_shift_sensitivity.png" width="700"></p>
<p align="center"><i>Shifted-Black implied term volatility surfaces (EUR caps/floors, 31 Oct 2019) as the shift goes from 0.03 down to 0.014. Watch the vertical scale: once the shift gets close to the most negative strike (-1.5%), the inversion becomes ill-conditioned and the volatilities explode.</i></p>

## At a glance

| | |
|---|---|
| **Course** | *Evaluation of Financial Products*, Master in Quantitative Finance, POLIMI Graduate School of Management |
| **Team** | Group 3: Omar Arab, Riccardo Cupi, Santo Mancuso, Emanuele Manzoni, Edoardo Nebiolo |
| **Year** | a.y. 2023-2024 |
| **Tools** | Python (numpy, pandas, scipy, matplotlib) in Jupyter; Excel with Solver |
| **Data** | Ex. 1: course market data workbook (EUR OIS and EURIBOR 3M/6M curves, cap/floor prices) as of 31 Oct 2019, not included. Ex. 2 and Ex. 3: parameters given in the assignment, no external data |
| **Key result** | Bootstrapped hazard rates of 6.886% and 5.896%; CVA of -0.7742 per unit of underlying (Monte Carlo 98% CI [-0.7918, -0.7610], corrected); finite-difference digital put converging to the Black-Scholes price 0.60878 with order close to 1 |

> **Post-delivery corrections:** this project was corrected after submission. See [CORRECTIONS.md](CORRECTIONS.md); the original version is at the git tag [`as-submitted`](https://github.com/orbitalfinance/quant_finance_projects/tree/as-submitted).

## Overview

The project is made of three independent exercises, each with its own notebook, and one written report (`report/report_derivatives_valuation.pdf`, in English) covering all three.

1. **Cap/floor volatility (Ex. 1).** Caps and floors are the most liquid interest-rate options, and their quotes are converted into volatilities to compare strikes and maturities. From EUR yield curves and cap/floor market prices as of 31 October 2019, the implied **term** and **forward** volatility surfaces are built under the shifted-lognormal (Black) and normal (Bachelier) models. The study shows how the choice of shift affects the numerical inversion and compares the result with the approximate lognormal-to-normal conversion of Choi et al. (2021).
2. **CDS bootstrapping and CVA (Ex. 2).** Two quoted CDS upfronts are turned into piecewise-constant default intensities and survival probabilities. That credit curve is then used to price the counterparty risk (unilateral CVA) of an uncollateralised forward, analytically and by Monte Carlo.
3. **Digital put by PDE (Ex. 3).** A cash-or-nothing put under Black-Scholes is priced with Crank-Nicolson and implicit Euler finite differences, and the convergence order is measured against the closed-form price.

## Workflow

```mermaid
flowchart LR
    A["Market data and assignment parameters"] --> B["Ex.1 Cap/floor prices"]
    A --> C["Ex.2 CDS upfronts"]
    A --> D["Ex.3 GBM digital put"]
    B --> E["Term and forward vol surfaces, shift study, Choi 2021"]
    C --> F["Hazard rates and survival curve"]
    F --> G["Unilateral CVA, analytic vs Monte Carlo"]
    D --> H["Crank-Nicolson and implicit Euler vs Black-Scholes"]
```

## Method

### Ex. 1: implied cap/floor volatility surfaces

A cap (floor) is a strip of caplets (floorlets), each an option on one IBOR forward rate. The market quotes the strip price; the job is to find the volatility that reproduces it, first as one flat number per cap (term volatility), then as a piecewise-constant curve in time (forward volatility).

<p align="center"><img src="figures/caplet_timeline.png" width="560"></p>
<p align="center"><i>Caplet timeline (from the report): the rate fixes at the start of each period and the payoff is paid at its end.</i></p>

**1.1 Cap/floor as a sum of caplets.** Each caplet pays at $`T_i`$ the amount $`\tau_x(T_{i-1},T_i)\max\{\omega\,[L_x(T_{i-1},T_i)-K],0\}`$, so the cap/floor price is

```math
CF(t;\mathbf{T},K,\omega) = N\sum_{i=1}^{n} P_d(t,T_i)\,\tau_x(T_{i-1},T_i)\;\mathrm{Price}\left[F_{x,i}(t),\,K,\,v_{x,i}(t),\,\omega\right],
\qquad
F_{x,i}(t) = \frac{1}{\tau_x(T_{i-1},T_i)}\left(\frac{P_x(t,T_{i-1})}{P_x(t,T_i)}-1\right)
```

- $`N`$: notional; $`K`$: strike; $`\omega=+1`$ for a cap, $`\omega=-1`$ for a floor.
- $`P_d(t,T_i)`$: discount factor from the EUR OIS curve; $`P_x`$: pseudo discount factors of the EURIBOR $`x`$ curve ($`x`$ = 3M up to 2 years, 6M beyond).
- $`\tau_x(T_{i-1},T_i)`$: year fraction of the $`i`$-th period; $`F_{x,i}(t)`$: forward rate fixing at $`T_{i-1}`$.
- $`v_{x,i}(t) = \sigma^2\,\tau(t,T_{i-1})`$: total implied variance up to the fixing date.

**1.2 The two pricing models.** Bachelier (normal) prices directly on the rate and allows negative rates; shifted Black (lognormal) applies the Black formula to rates shifted by $`\lambda`$.

```math
\mathrm{Bach}\left[F,K,v,\omega\right] = \omega\,(F-K)\,\Phi\left(\omega\,d\right) + \sqrt{v}\;\phi\left(d\right),
\qquad d = \frac{F-K}{\sqrt{v}}
```

```math
\mathrm{Black}\left[\tilde F,\tilde K,v,\omega\right] = \omega\left[\tilde F\,\Phi\left(\omega\,d_{+}\right) - \tilde K\,\Phi\left(\omega\,d_{-}\right)\right],
\qquad d_{\pm} = \frac{\ln\left(\tilde F/\tilde K\right) \pm \tfrac{1}{2}v}{\sqrt{v}},
\qquad \tilde F = F+\lambda,\;\; \tilde K = K+\lambda
```

- $`\Phi`$, $`\phi`$: standard normal CDF and PDF.
- $`\lambda`$: shift (0.03 in the market convention of the workbook); the formula only exists when $`K+\lambda>0`$.
- In Bachelier $`\sigma`$ is in rate units (normal volatility), in shifted Black it is a relative volatility.

**1.3 Term volatility.** One flat $`\sigma`$ per cap/floor, found by minimising $`\left|CF^{\mathrm{mkt}} - CF^{\mathrm{model}}(\sigma)\right|`$ with `scipy.optimize.minimize` (Powell with bounds for Bachelier).

**1.4 Forward volatility bootstrap.** Volatility is piecewise constant between consecutive quoted maturities $`T^{(j-1)} < T^{(j)}`$. Walking along each strike column, the previous cap/floor is taken at its market price and only the new caplets are priced with the unknown $`\sigma_j`$:

```math
CF^{\mathrm{mkt}}\left(T^{(j)}\right) = CF^{\mathrm{mkt}}\left(T^{(j-1)}\right) + N\sum_{i:\;T^{(j-1)} < T_i \le T^{(j)}} P_d(t,T_i)\,\tau_x(T_{i-1},T_i)\;\mathrm{Price}\left[F_{x,i}(t),K,\sigma_j^2\,\tau(t,T_{i-1}),\omega\right]
```

The first available maturity of each column starts from its term volatility, and the switch from 3M to 6M caplets at 2 years is handled explicitly.

**1.5 Shift sensitivity.** The shifted-Black surfaces are recomputed for shifts from 0.03 down to 0.01 (step 0.001), each run starting from the previous solution. As $`\lambda`$ approaches $`|K|`$ for the most negative strikes, $`\tilde K \to 0`$ and the inversion becomes ill-conditioned.

**1.6 Choi et al. (2021).** The shifted-lognormal forward volatilities are mapped to normal volatilities with the approximation (as in the course slides):

```math
\sigma_N \simeq \sigma_{SLN}\,\sqrt{\tilde F\,\tilde K}\;\frac{1+\frac{1}{24}\ln^2\left(\tilde F/\tilde K\right)}{1+\frac{1}{24}\,\sigma_{SLN}^2\,\tau}
```

- $`\sigma_{SLN}`$: shifted-lognormal forward volatility; $`\sigma_N`$: equivalent normal volatility; $`\tau`$: length of the forward period.
- The forward is taken as constant over each forward period (one representative $`\tilde F`$ per period), which is an approximation since each caplet has its own forward.

The result is compared cell by cell with the Bachelier forward surface. The denominator was corrected after delivery to use the variance $`\sigma_{SLN}^2\,\tau`$ as in the formula above (the submitted code used $`\sigma_{SLN}\,\tau`$); see [Post-delivery corrections](#post-delivery-corrections).

### Ex. 2: CDS hazard-rate bootstrapping and CVA

**Part I** turns two quoted CDS upfronts into a credit curve; **Part II** uses that curve to price the counterparty risk of a forward contract.

**2.1 CDS pricing with a piecewise-constant hazard rate.** Trade date 20 Dec 2022; standard CDS with 1% running coupon, recovery 40%, flat zero rate 3%, quarterly IMM payment dates, end-of-period default-leg payments. Quoted upfronts: 8.26% (3Y, 20 Dec 2025) and 11.76% (5Y, 20 Dec 2027).

```math
Q(t) = \exp\left(-\int_0^{t}\lambda(s)\,ds\right),
\qquad
\lambda(s) = \begin{cases}\lambda_1, & 0 \le s < 3\mathrm{y}\\ \lambda_2, & 3\mathrm{y} \le s \le 5\mathrm{y}\end{cases}
```

```math
UF = \underbrace{\mathrm{LGD}\sum_{i=1}^{n} P(0,t_i)\left[Q(t_{i-1})-Q(t_i)\right]}_{\text{protection leg}} \;-\; \underbrace{s\sum_{i=1}^{n} \alpha_i\,P(0,t_i)\,Q(t_i)}_{\text{premium leg}}
```

- $`Q(t)`$: survival probability; $`\lambda_1,\lambda_2`$: default intensities on [0y, 3y] and [3y, 5y].
- $`t_i`$: quarterly IMM dates; $`\alpha_i`$: year fraction of period $`i`$; $`P(0,t_i)=e^{-r\,t_i}`$ with $`r=3\%`$.
- $`\mathrm{LGD} = 1-R = 60\%`$; $`s = 1\%`$: running coupon; $`UF`$: upfront as a fraction of notional.

$`\lambda_1`$ is solved on the 3Y CDS, then $`\lambda_2`$ on the 5Y CDS with $`\lambda_1`$ fixed, using Excel Solver (`cds excel.xlsx`).

**2.2 Unilateral CVA of a forward under Bachelier dynamics.** The underlying follows $`dX_t=\sigma\,dW_t`$ under $`\mathbb{Q}`$ and the bank is long a forward paying $`K`$ at $`T`$. With no collateral and no other trades, the loss at default is the positive part of the forward value, which is a Bachelier call. The CVA per unit of underlying, as implemented, is

```math
\mathrm{CVA} = -\,\mathrm{lgd}\int_0^{T} \mathrm{EE}(s)\;d\mathrm{PD}(s),
\qquad
\mathrm{EE}(s) = e^{-rT}\left[(X_0-K)\,\Phi\left(d_s\right) + \sigma\sqrt{s}\;\phi\left(d_s\right)\right],
\qquad
d_s = \frac{X_0-K}{\sigma\sqrt{s}},
\qquad
d\mathrm{PD}(s) = \lambda\,e^{-\lambda s}\,ds
```

- $`\mathrm{lgd}=60\%`$, $`X_0=150`$ EUR, $`\sigma=40`$ EUR per square-root year, $`K=170`$ EUR, $`T=2.5`$ years, $`r=3\%`$.
- $`\lambda=6.89\%`$: the Part I intensity on [0y, 3y], which covers the whole life of the forward; $`\mathrm{EE}(s)`$: discounted expected positive exposure.
- The negative sign follows the report's convention (CVA as a reduction of value).

The integral is evaluated with the trapezoidal rule on 8,000 time steps. As a check, the Monte Carlo estimate draws $`n=10^5`$ exponential default times (fixed seed 42) $`\tau_k = -\ln(1-U_k)/\lambda`$ and averages the loss over the draws:

```math
\widehat{\mathrm{CVA}} = \frac{1}{n}\sum_{k=1}^{n} c_k,
\qquad
c_k = -\,\mathrm{lgd}\;\mathrm{EE}(\tau_k)\,\mathbf{1}_{\{\tau_k \le T\}},
\qquad
\mathrm{CI}_{98\%} = \widehat{\mathrm{CVA}} \pm z_{0.99}\,\frac{\hat s_c}{\sqrt{n}}
```

where $`\hat s_c`$ is the sample standard deviation of the $`c_k`$ and $`z_{0.99}`$ the 99% standard normal quantile.

### Ex. 3: digital put by finite differences

**3.1 Contract and closed form.** A cash-or-nothing put pays 1 if the stock ends below the strike. Under GBM $`dS = rS\,dt + \sigma S\,dW`$ with $`S_0=K=1`$, $`r=0.1\%`$, $`\sigma=0.4`$, $`T=2`$:

```math
\varphi(S_T) = \mathbf{1}_{\{S_T < K\}},
\qquad
V_{BS} = e^{-rT}\,\Phi\left(-d_2\right),
\qquad
d_2 = \frac{\ln\left(S_0/K\right) + \left(r - \tfrac{1}{2}\sigma^2\right)T}{\sigma\sqrt{T}}
```

**3.2 Log-space PDE.** With $`x=\ln S`$ the Black-Scholes PDE has constant coefficients:

```math
\frac{\partial V}{\partial t} + \left(r-\frac{\sigma^2}{2}\right)\frac{\partial V}{\partial x} + \frac{\sigma^2}{2}\frac{\partial^2 V}{\partial x^2} - rV = 0,
\qquad V(T,x) = \mathbf{1}_{\{e^{x} < K\}}
```

It is solved backward in time on the truncated domain $`S\in[0.02,\,6]`$, with a boundary value close to the discounted payoff 1 at the lower edge and $`V=0`$ at the upper edge. The price at $`S_0`$ is read by linear interpolation on the grid.

**3.3 Theta-scheme.** Centred differences in space give the operator $`\mathcal{L}_h`$; time is stepped with a weighted average of the two time levels:

```math
\mathcal{L}_h V_i = \left(r-\frac{\sigma^2}{2}\right)\frac{V_{i+1}-V_{i-1}}{2\,\Delta x} + \frac{\sigma^2}{2}\,\frac{V_{i+1}-2V_i+V_{i-1}}{\Delta x^2} - r\,V_i
```

```math
\frac{V^{\,n+1}-V^{\,n}}{\Delta t} + (1-\theta)\,\mathcal{L}_h V^{\,n+1} + \theta\,\mathcal{L}_h V^{\,n} = 0,
\qquad n = M-1,\dots,0
```

- $`V^{\,n}`$: unknown values at time $`t_n`$, $`V^{\,n+1}`$: known values one step later.
- $`\theta=\tfrac12`$: Crank-Nicolson; $`\theta=1`$: implicit Euler. Each step solves one linear system.
- $`M=1600`$ time steps, $`N\in\{50,100,200,400,800,1600\}`$ space steps, $`\Delta x = (x_{\max}-x_{\min})/N`$, $`\Delta t = T/M`$.

**3.4 Convergence order.** If the error behaves like $`C\,h^p`$, halving the step divides it by $`2^p`$. Two estimators are used, one with the Black-Scholes reference $`u`$ and one from three successive grids only:

```math
p \approx \log_2\left|\frac{u_N-u}{u_{2N}-u}\right|,
\qquad
p \approx \log_2\left|\frac{u_N-u_{2N}}{u_{2N}-u_{4N}}\right|
```

where $`u_N`$ is the numerical price with $`N`$ space steps.

## Results

### Ex. 1: cap/floor volatility surfaces

The grid covers 13 strikes from -1.5% to 10% and 16 maturities from 1 to 30 years; cells without a market price (zero time value) are left empty.

<table>
<tr>
<td><img src="figures/capfloor_bachelier_term_vol_surface.png" width="100%"></td>
<td><img src="figures/capfloor_bachelier_forward_vol_surface.png" width="100%"></td>
</tr>
<tr>
<td align="center"><i>Bachelier implied term volatility (%): smooth, rising with strike at long maturities.</i></td>
<td align="center"><i>Bachelier implied forward volatility (%): same shape, but the bootstrap amplifies the few inconsistent input prices into isolated dips.</i></td>
</tr>
</table>

| Shifted-Black term volatility (%) | Strike -1.5% | Strike -0.25% | Strike 1% | Strike 10% |
|---|---:|---:|---:|---:|
| 10Y, shift 0.03 | 20.34 | 13.95 | 13.80 | 18.10 |
| 30Y, shift 0.03 | 22.65 | 16.81 | 15.09 | 15.13 |
| 30Y, shift 0.018 | 73.06 | 28.54 | 22.59 | 19.00 |

- **Shifted-Black term surface (shift 0.03):** the recomputed volatilities reproduce the market prices and match the volatilities given in the workbook, except at strike -0.25% for 12 and 15 months, where the market price is 1 bp at both maturities. Values range from about 5% (short maturities, strikes near -0.5%) to about 23% (strike -1.5%, 20-30 years).
- **Shift sensitivity (hero figure):** the lower the shift, the higher the volatilities, and the effect concentrates on the most negative strikes. With a shift of 0.018 the -1.5% strike reaches 73% at 30Y (22.7% with shift 0.03). The report notes that with a shift of 0.016 the volatilities become very large, and at 0.014 the -1.5% strike column has zero time value.
- **Bachelier forward surface:** normal volatilities mostly between about 0.13% and 1.46% (13 to 146 bp), increasing with strike for the long maturities (for example 0.50% at strike -1.5% and 1.00% at strike 10% for 30Y). A few cells stand out (for example strike 10% at 8Y, the -0.25% strike at short maturities); the report traces them to the input prices and the term surface, not to the bootstrap.
- **Choi et al. (2021):** in the submitted run, the converted shifted-lognormal forward volatilities are close to the Bachelier forward surface, and the outlying cells are the same in both. The conversion formula was corrected after delivery (variance instead of volatility in the denominator) but could not be re-run without the market data workbook; the correction raises the converted values by roughly 0.1% to 4% in relative terms (illustrative estimate in [CORRECTIONS.md](CORRECTIONS.md)).

### Ex. 2: CDS and CVA

<p align="center"><img src="figures/cds_hazard_survival.png" width="800"></p>
<p align="center"><i>Bootstrapped intensities (left) and the resulting survival curve on the quarterly IMM dates (right), plotted from the SURV column of <code>cds excel.xlsx</code> (not affected by the corrections). The intensity drops after 3 years, so the survival curve flattens slightly.</i></p>

| Quantity | Value |
|---|---:|
| $`\lambda_1`$ on [0y, 3y] | 6.886% |
| $`\lambda_2`$ on [3y, 5y] | 5.896% |
| Fitted upfronts, 3Y / 5Y | 8.260% / 11.760% |
| Survival probability at 1y / 2y / 3y / 4y / 5y | 0.9326 / 0.8695 / 0.8109 / 0.7638 / 0.7195 |
| Analytic CVA (per unit of underlying) | -0.7742 |
| Monte Carlo CVA ($`10^5`$ default times, seed 42) (corrected) | -0.7764 |
| Monte Carlo 98% confidence interval (corrected) | [-0.7918, -0.7610] |

The fitted intensities reproduce both upfronts. The analytic CVA lies inside the Monte Carlo confidence interval. The Monte Carlo rows are corrected values: the submitted code used $`10^6`$ draws without a seed (CVA -0.7711, CI [-0.7759, -0.7662]); it now uses the 100,000 draws of the assignment with a fixed seed, so the figures are reproducible.

### Ex. 3: digital put

<p align="center"><img src="figures/digital_put_pde_convergence.png" width="800"></p>
<p align="center"><i>Plotted from the notebook's results. Left: both schemes oscillate around the Black-Scholes price and settle on it as N grows; the two curves overlap. Right: the absolute error falls roughly like 1/N (dotted first-order guide), with a zig-zag caused by the payoff discontinuity at S = K.</i></p>

Black-Scholes reference price: **0.60878**.

| N | Crank-Nicolson | Implicit Euler | p vs Black-Scholes (CN) | p from three grids (CN) |
|---:|---:|---:|---:|---:|
| 50 | 0.62524 | 0.62524 | 2.36 | 1.046 |
| 100 | 0.60558 | 0.60557 | -0.98 | 0.980 |
| 200 | 0.61510 | 0.61509 | 2.08 | 0.997 |
| 400 | 0.61027 | 0.61026 | 0.70 | 1.005 |
| 800 | 0.60785 | 0.60784 | 1.71 | |
| 1600 | 0.60906 | 0.60905 | | |

Both schemes converge to the closed-form price and agree to about $`10^{-5}`$ at every grid size; with $`M=1600`$ time steps the error is dominated by the space discretisation. The order estimated from three successive grids is close to 1 for both schemes (implicit Euler gives the same values to three decimals). The order measured against the Black-Scholes price oscillates with N (implicit Euler: 2.36, -0.98, 2.09, 0.67, 1.77), since the error changes sign as the grid refines around the payoff discontinuity at $`S=K`$.

<details><summary>Full notebook output for the orders</summary>

| Estimator | Crank-Nicolson | Implicit Euler |
|---|---|---|
| vs Black-Scholes | 2.3628, -0.9822, 2.0802, 0.6951, 1.7136 | 2.3579, -0.9761, 2.0869, 0.6722, 1.7750 |
| three successive grids | 1.0460, 0.9802, 0.9970, 1.0051 | 1.0460, 0.9802, 0.9970, 1.0051 |

</details>

### Key takeaways

- The shift in the shifted-Black model is not a harmless convention: the closer it gets to the most negative strike, the more the implied volatilities blow up, while the Bachelier surface needs no shift at all.
- Forward volatilities are much more sensitive than term volatilities to small inconsistencies in the quoted prices, because each bootstrap step attributes the whole price difference to a short window of caplets.
- The Choi et al. (2021) conversion gave normal volatilities close to the directly bootstrapped Bachelier ones in the submitted run (the formula was corrected after delivery and not re-run).
- Two upfront quotes are enough to pin down a two-piece hazard curve (6.886% then 5.896%), with 5-year survival of about 72%; the analytic CVA (-0.7742) is confirmed by Monte Carlo.
- For the digital put, Crank-Nicolson and implicit Euler give practically identical prices and both converge with order about 1, limited by the discontinuous payoff rather than by the time scheme.

## Post-delivery corrections

| # | File | Error | Correction | Effect on results |
|---|---|---|---|---|
| 1 | `Cap&Floor.ipynb` | Choi denominator used $`\sigma_{SLN}\,\tau`$ instead of $`\sigma_{SLN}^2\,\tau`$ | Variance in the denominator | Choi values slightly higher (about 0.1% to 4% relative, illustrative); not recomputed, input workbook not available |
| 2 | `cds excel.xlsx` | Survival table computed $`e^{-n}`$ per quarter | Uses the bootstrapped $`\lambda_1`$, $`\lambda_2`$ | Table and chart now match the SURV column; hazard rates, upfronts, CVA unchanged |
| 3 | `PythonCVA.ipynb` | $`10^6`$ simulations instead of 100,000, no seed | `MC = 10**5`, seed 42 | MC CVA -0.7711 to -0.7764, CI [-0.7918, -0.7610]; analytic CVA unchanged |

The report text also has a few inconsistencies (swapped labels of the two order-of-convergence tables in Ex. 3, Monte Carlo CVA from an unseeded run, 100,000 vs $`10^6`$ simulations). Details, before/after tables and the correct values are in [CORRECTIONS.md](CORRECTIONS.md).

## How to run

Prerequisites: Python 3.10 or later.

```bash
pip install -r requirements.txt   # numpy, pandas, scipy, matplotlib, openpyxl, jupyter
cd src/cds-cva && jupyter notebook PythonCVA.ipynb
```

Open each notebook **from its own folder** (the notebooks use relative paths), then run all cells:

- `src/cds-cva/PythonCVA.ipynb` and `src/digital-put-pde/progettoMarazzina.ipynb` are self-contained and run as-is. The full convergence study in `progettoMarazzina.ipynb` (grids up to N = 1600 with dense linear solves) is slow and can take tens of minutes on a laptop CPU; the saved outputs already show the results.
- `src/cds-cva/cds excel.xlsx` opens in Excel or LibreOffice; the hazard rates were found with Excel Solver.
- `src/cap-floor-volatility/Cap&Floor.ipynb` needs the market data workbook, see below.

## Data and files not included

| File | Why it is not here | What to do instead |
|---|---|---|
| `Assignment_FI.xlsm` (Ex. 1) | Course-provided market data workbook with the EUR yield curves (OIS, EURIBOR 3M and 6M) and the cap/floor price and volatility surfaces as of 31 October 2019. It is course material, not redistributable, and no longer available to the author, so `Cap&Floor.ipynb` cannot be re-executed. | Read the saved outputs (tables and plots) in `Cap&Floor.ipynb` and the report, which show all the results. When run with the workbook in the same folder, the notebook also writes `matrice_*.xlsx` tables (e.g. `matrice_Bach_fwd.xlsx`, `matrice_Choi.xlsx`) next to itself. |
| External data for Ex. 2 and Ex. 3 | Not needed: all parameters are given in the assignment. | Run the notebooks directly. |
| Plagiarism-check (Turnitin) copies of the report | Administrative copies, not part of the work. | Use `report/report_derivatives_valuation.pdf`. |
| Professors' lecture material | Course material, not redistributable. | Not required to read or run the project. |

## Repository layout

```
derivatives-pricing/
├── README.md
├── CORRECTIONS.md                          post-delivery corrections and their effect
├── requirements.txt
├── figures/                                README images (extracted from the notebooks and report, or plotted from their results)
├── report/
│   └── report_derivatives_valuation.pdf    written report (English)
└── src/
    ├── cap-floor-volatility/
    │   └── Cap&Floor.ipynb                 Ex. 1: term/forward vol surfaces, shift study, Choi (2021)
    ├── cds-cva/
    │   ├── cds excel.xlsx                  Ex. 2 Part I: hazard-rate bootstrapping (Excel Solver)
    │   └── PythonCVA.ipynb                 Ex. 2 Part II: unilateral CVA, analytic and Monte Carlo
    └── digital-put-pde/
        └── progettoMarazzina.ipynb         Ex. 3: Crank-Nicolson and implicit Euler, convergence order
```

The notebooks and the workbook are as submitted except for the post-delivery corrections listed above, each marked in the code with a `Post-delivery correction` comment. Code comments, variable names and plot labels are partly in Italian, and the report section headings use the Italian word *Esercizio* (exercise).

## Authors

**Group 3:** Omar Arab, Riccardo Cupi, Santo Mancuso, Emanuele Manzoni, Edoardo Nebiolo. This was a group project.

Exercises set by Proff. Terraneo, Daluiso and Marazzina for the *Evaluation of Financial Products* course, Master in Quantitative Finance, POLIMI Graduate School of Management, a.y. 2023-2024.
