"""Rebuild the project's input data from Yahoo Finance.

The original assignment used monthly data exported from Refinitiv Eikon,
which cannot be redistributed. This script downloads equivalent public data
with yfinance and writes it to ``Dataset/`` in exactly the format the MATLAB
code expects, so ``src/Project.mlx`` runs unchanged:

    BWA.N.csv ... SO.N.csv  ->  ,Instrument,Date,1 Month Total Return,Company Market Cap,Price Close
    SPX.csv                 ->  ,Instrument,Date,Price Close

Differences from the original Refinitiv data (results will be close, not identical):
  * "1 Month Total Return" is the monthly change of Yahoo's dividend-adjusted price.
  * "Company Market Cap" is the as-traded close price x the shares outstanding
    at the end of the sample (30 Nov 2023, see SHARES_NOV_2023). It is exact for
    the last row, which is the only one the MATLAB code uses (market portfolio
    weights), and an approximation for earlier months.
  * "Price Close" is the as-traded close: Yahoo's split-adjusted close is
    multiplied back by every split that happened after each date.
  * Fiserv and Healthpeak changed ticker after 2023, so Yahoo is queried with
    each known ticker until one returns data; the files keep the original
    names FI.N.csv and PEAK.N.csv.

Usage:  pip install yfinance pandas  &&  python download_data.py
"""

from pathlib import Path

import pandas as pd
import yfinance as yf

START, END = "2003-12-01", "2023-12-01"   # one extra month so Jan 2004 has a return
OUT = Path(__file__).resolve().parent / "Dataset"

# file name (Refinitiv RIC) -> Yahoo tickers to try, in order
# (Fiserv has traded as both FISV and FI; Healthpeak as PEAK and DOC)
STOCKS = {
    "BWA.N": ["BWA"],
    "FI.N": ["FISV", "FI"],
    "MNST.OQ": ["MNST"],
    "PEAK.N": ["DOC", "PEAK"],
    "RF.N": ["RF"],
    "SO.N": ["SO"],
}

# Shares outstanding at 30 Nov 2023, from the companies' filings. Yahoo's share
# history is unreliable here (it misses the MNST split and returns the old
# Physicians Realty share count under the DOC ticker).
SHARES_NOV_2023 = {
    "BWA.N": 235.06e6,
    "FI.N": 600.19e6,
    "MNST.OQ": 1040.44e6,
    "PEAK.N": 547.07e6,
    "RF.N": 930.06e6,
    "SO.N": 1090.62e6,
}


def month_end(series: pd.Series) -> pd.Series:
    """Last trading-day value of every month, indexed by that trading day."""
    s = series.dropna()
    return s.groupby(s.index.to_period("M")).tail(1)


def fmt_dates(idx: pd.DatetimeIndex) -> list[str]:
    return [d.strftime("%Y-%m-%dT00:00:00Z") for d in idx]


def main() -> None:
    OUT.mkdir(exist_ok=True)

    for ric, candidates in STOCKS.items():
        for ticker in candidates:
            tk = yf.Ticker(ticker)
            px = tk.history(start=START, end=END, auto_adjust=False)
            if len(px):
                break
        else:
            raise RuntimeError(f"No Yahoo data for {ric} (tried {candidates})")
        px.index = px.index.tz_localize(None)
        # undo splits that happened after each date (Yahoo back-adjusts prices)
        splits = tk.splits
        splits.index = splits.index.tz_localize(None)
        factor = pd.Series(1.0, index=px.index)
        for day, ratio in splits.items():
            factor[px.index < day] *= ratio
        close = month_end(px["Close"] * factor)
        adj = month_end(px["Adj Close"])
        ret = adj.pct_change() * 100
        keep = close.index >= "2004-01-01"
        close, ret = close[keep], ret[keep]
        shares = SHARES_NOV_2023[ric]
        df = pd.DataFrame({
            "Instrument": ric,
            "Date": fmt_dates(close.index),
            "1 Month Total Return": ret.values,
            "Company Market Cap": (close * shares).values,
            "Price Close": close.values,
        })
        df.to_csv(OUT / f"{ric}.csv")
        print(f"{ric:8s} ({ticker}): {len(df)} months, last cap {df['Company Market Cap'].iloc[-1] / 1e9:.1f}bn")

    spx = yf.Ticker("^GSPC").history(start=START, end=END, auto_adjust=False)
    spx.index = spx.index.tz_localize(None)
    close = month_end(spx["Close"])
    close = close[close.index >= "2004-01-01"]
    pd.DataFrame({
        "Instrument": ".SPX",
        "Date": fmt_dates(close.index),
        "Price Close": close.values,
    }).to_csv(OUT / "SPX.csv")
    print(f"SPX: {len(close)} months")


if __name__ == "__main__":
    main()
