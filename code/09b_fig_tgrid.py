# 09b_fig_tgrid.py -- paper figure fig:tgrid: the naive count series at window
# lengths T = 120, 96 and 60 on one calendar axis (window end month), NBER
# recessions shaded. The diagnostic the figure carries: the GFC step is anchored
# at every T, while the post-2020 level depends on T (flat at 120, elevated at 60).
# Reads the saved sweeps: 05_sweep_edges.csv (T=120) and the Stage-10 grid
# exports 10_sweep_edges_T96.csv / 10_sweep_edges_T60.csv with their window files.
# Writes output/fig_09_tgrid.pdf
import pandas as pd
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

BASE = r"."

plt.rcParams.update({"font.size": 12, "axes.titlesize": 13, "axes.labelsize": 12,
                     "legend.fontsize": 11, "xtick.labelsize": 11, "ytick.labelsize": 11})

def parse_month(v):
    """wend as Stata %tm string ('1989m7') or Stata month number (months since 1960m1)."""
    if isinstance(v, str) and "m" in v:
        y, m = v.split("m")
        return pd.Period(year=int(y), month=int(m), freq="M")
    return pd.Period("1960-01", "M") + int(v)

def naive_series(edges_path, wend_map):
    df = pd.read_csv(edges_path)
    counts = df.assign(sig=df["pval"] < 0.05).groupby("wid")["sig"].sum()
    wend = counts.index.map(wend_map)
    return pd.Series(counts.values, index=pd.PeriodIndex(wend, freq="M").to_timestamp()).sort_index()

# T=120: wend identity, window N ends 1989m7 + (N-1)
w120 = {w: pd.Period("1989-07", "M") + (w - 1) for w in range(1, 445)}
series = {"T = 120": naive_series(BASE + r"\output\05_sweep_edges.csv", lambda w: w120[w])}

for tag, label in [("T96", "T = 96"), ("T60", "T = 60")]:
    win = pd.read_csv(BASE + rf"\output\10_sweep_windows_{tag}.csv")
    wmap = {int(r["wid"]): parse_month(r["wend"]) for _, r in win.iterrows()}
    series[label] = naive_series(BASE + rf"\output\10_sweep_edges_{tag}.csv", lambda w: wmap[w])

NBER = [("1990-07", "1991-03"), ("2001-03", "2001-11"),
        ("2007-12", "2009-06"), ("2020-02", "2020-04")]

fig, ax = plt.subplots(figsize=(12, 5.5))
for a, b in NBER:
    ax.axvspan(pd.Timestamp(a), pd.Timestamp(b), color="0.88", zorder=0)
for (label, s), ls, lw in zip(series.items(), ["-", "--", ":"], [2.0, 1.6, 1.6]):
    ax.plot(s.index, s.values, ls, lw=lw, label=label)
ax.set_xlabel("window end month (shaded: NBER recessions)")
ax.set_ylabel("naive edge count")
ax.legend(frameon=False, loc="upper left")
fig.tight_layout()
fig.savefig(BASE + r"\output\fig_09_tgrid.pdf")
print("saved " + BASE + r"\output\fig_09_tgrid.pdf")

# GATES
s120 = series["T = 120"]
for wid, want in [(66, 409), (246, 1088), (390, 396)]:
    got = int(s120[(pd.Period("1989-07", "M") + (wid - 1)).to_timestamp()])
    print(f"GATE T=120 wid {wid}: naive {got} (banked {want})")
# post-2020 level vs 2010s calm level, per T (banked: ~2.1x at T=60, ~1.5x at T=96, ~1x at T=120)
calm = (pd.Timestamp("2012-01-01"), pd.Timestamp("2019-12-01"))
post = (pd.Timestamp("2021-06-01"), pd.Timestamp("2026-06-01"))
for label, s in series.items():
    c = s[(s.index >= calm[0]) & (s.index <= calm[1])].mean()
    p = s[(s.index >= post[0]) & (s.index <= post[1])].mean()
    print(f"GATE {label}: 2010s mean {c:.0f}, post-2020 mean {p:.0f}, ratio {p / c:.2f} "
          f"(banked: ~1 at 120, ~1.5 at 96, ~2.1 at 60)")
