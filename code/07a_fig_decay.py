# 07a_fig_decay.py -- the edge-dynamics decay figure (fig:decay, destined for
# app:moved under the adopted hysteresis cut): how similar two windows' edge-strength
# rankings are, as a function of how far apart in time the windows sit.
#
# Panel (a): T=120 (the main sweep, 05_sweep_edges.csv). For every pair of windows,
#   the Spearman rank correlation of their 2,450 F-statistics; the curve is the mean
#   at each separation; the cross-GFC comparisons (wid 141 vs wids 360-368, the
#   pre-GFC vs post-GFC clean windows) are marked as points on top of the curve.
# Panel (b): T=60 (the registered short-window sweep, 10_sweep_edges_T60.csv), same
#   construction, with the saved set means from output/10_hysteresis_T60.csv printed
#   as gates and drawn as reference lines.
#
# Writes output/fig_07_decay.pdf and output/07a_decay_record.csv
import pandas as pd
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

BASE = r"."

plt.rcParams.update({"font.size": 11, "axes.titlesize": 12, "axes.labelsize": 11,
                     "legend.fontsize": 9, "xtick.labelsize": 10, "ytick.labelsize": 10})


def spearman_matrix(path):
    """Pivot an edge file to windows x pairs, rank within each window, and return
    (sorted wid list, window-by-window Spearman correlation matrix)."""
    df = pd.read_csv(path)
    bad = sorted(df.loc[df["fstat"].isna(), "wid"].unique())
    if bad:
        print(f"   dropping {len(bad)} windows with missing F-stats: {bad[:5]}...")
        df = df[~df["wid"].isin(bad)]
    df = df.copy()
    df["pair"] = df["src"] + "_" + df["dst"]
    piv = df.pivot(index="wid", columns="pair", values="fstat").sort_index()
    R = piv.rank(axis=1)
    C = np.corrcoef(R.to_numpy())
    return list(piv.index), C


def decay_curve(wids, C):
    """Mean Spearman at each wid separation (only separations with >= 5 pairs kept)."""
    pos = {w: i for i, w in enumerate(wids)}
    n = len(wids)
    out = {}
    for s in range(1, n):
        vals = [C[i, j] for i in range(n) for j in (i + s,) if j < n
                and (wids[j] - wids[i]) == s]
        if len(vals) >= 5:
            out[s] = float(np.mean(vals))
    return pd.Series(out).sort_index(), pos


# ---------------- Panel (a): T = 120 ----------------
print("[T=120] building Spearman matrix from 05_sweep_edges.csv ...")
wids120, C120 = spearman_matrix(BASE + r"\output\05_sweep_edges.csv")
curve120, pos120 = decay_curve(wids120, C120)

POST = [w for w in range(360, 369) if w in pos120]
cross_pts = [(w - 141, C120[pos120[141], pos120[w]]) for w in POST] if 141 in pos120 else []
cross_mean = float(np.mean([v for _, v in cross_pts])) if cross_pts else np.nan
far = curve120[(curve120.index >= 120) & (curve120.index <= 300)]
print(f"[T=120] GATE cross-GFC Spearman, wid 141 vs {POST[0]}-{POST[-1]}: "
      f"mean {cross_mean:.3f}  (record band: 0.074-0.100)")
print(f"[T=120] GATE all-pairs mean Spearman at separations 120-300: "
      f"{far.mean():.3f}  (record: ~0.11, flat ~0.1 beyond 120)")

# ---------------- Panel (b): T = 60 ----------------
print("[T=60]  building Spearman matrix from 10_sweep_edges_T60.csv ...")
wids60, C60 = spearman_matrix(BASE + r"\output\10_sweep_edges_T60.csv")
curve60, _ = decay_curve(wids60, C60)

sets = pd.read_csv(BASE + r"\output\10_hysteresis_T60.csv")
print("[T=60]  GATE saved set means from 10_hysteresis_T60.csv "
      "(skeleton: calm-to-calm 0.019 vs cross 0.020, floor 0.02 -- "
      "this printout settles whether those are rho or jac):")
print(sets.groupby("set")[["rho", "jac"]].mean().round(3).to_string())

# ---------------- Figure ----------------
fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(11, 4.4), sharey=False)

ax1.plot(curve120.index, curve120.values, color="0.25", lw=1.4,
         label="mean over all window pairs")
if cross_pts:
    ax1.scatter([s for s, _ in cross_pts], [v for _, v in cross_pts],
                color="crimson", zorder=5, s=28,
                label="cross-GFC (window 141 vs 360--368)")
ax1.axhline(0, color="0.8", lw=0.8)
ax1.set_title("(a) 120-month windows")
ax1.set_xlabel("separation between windows (months)")
ax1.set_ylabel("mean Spearman rank correlation of edge strengths")
ax1.legend(frameon=False, loc="upper right")

ax2.plot(curve60.index, curve60.values, color="0.25", lw=1.4,
         label="mean over all window pairs")
for name, grp in sets.groupby("set"):
    ax2.axhline(grp["rho"].mean(), ls="--", lw=1.0, alpha=0.8,
                label=f"{name} mean (saved record)")
ax2.axhline(0, color="0.8", lw=0.8)
ax2.set_title("(b) 60-month windows (registered check)")
ax2.set_xlabel("separation between windows (months)")
ax2.legend(frameon=False, loc="upper right")

fig.tight_layout()
fig.savefig(BASE + r"\output\fig_07_decay.pdf")
print("saved " + BASE + r"\output\fig_07_decay.pdf")

# Record CSV: the plotted curves plus the cross-GFC points
rec = pd.concat([
    pd.DataFrame({"panel": "T120", "sep": curve120.index, "mean_spearman": curve120.values}),
    pd.DataFrame({"panel": "T120_crossGFC", "sep": [s for s, _ in cross_pts],
                  "mean_spearman": [v for _, v in cross_pts]}),
    pd.DataFrame({"panel": "T60", "sep": curve60.index, "mean_spearman": curve60.values}),
])
rec.to_csv(BASE + r"\output\07a_decay_record.csv", index=False)
print("saved " + BASE + r"\output\07a_decay_record.csv")

# GATES:
# 1. Cross-GFC mean (wid 141 vs 360-368) must land in 0.074-0.100 (banked band).
# 2. All-pairs mean at separations 120-300 must sit near 0.11, and the curve must be
#    roughly flat (~0.1) beyond separation 120 -- that flatness IS the "no special
#    GFC rewiring against an all-pairs decay baseline" sentence.
# 3. The T=60 set-means printout must reproduce the skeleton's 0.019 / 0.020 / floor
#    0.02 in one of its two columns; whichever column matches (rho or jac) is the
#    statistic those skeleton numbers were, and the figure legend inherits it.
