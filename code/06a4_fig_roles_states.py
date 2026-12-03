# 06a4_fig_roles_states.py -- paper version of persistence.py cell 9: per-state certified
# out-degree (GFC-decade senders) and in-degree (receivers) series, matplotlib, saved.
# Also the record version of persistence.py cell 10: degree-vs-volatility correlations,
# printed AND saved (closes the unbanked-volatility gap).
import pandas as pd
import numpy as np
import matplotlib.pyplot as plt
from statsmodels.stats.multitest import multipletests

BASE = r"."
SENDERS   = ["CA", "OR", "KY", "OH", "TN", "MD"]
RECEIVERS = ["VA", "MT", "NE", "KS", "SD", "OK"]
NBER = [("1990-07", "1991-03"), ("2001-03", "2001-11"),
        ("2007-12", "2009-06"), ("2020-02", "2020-04")]

cl = pd.read_csv(BASE + r"\output\05_sweep_edges.csv")

# certified membership matrix, windows x pairs (persistence.py cell 2)
piv = cl.pivot(index="wid", columns=["src", "dst"], values="pval").sort_index()
Mc = np.zeros(piv.shape, dtype=bool)
for i, w in enumerate(piv.index):
    Mc[i] = multipletests(piv.loc[w].to_numpy(), alpha=0.05, method="fdr_bh")[0]

# GATE 1: certified totals must print 66 -> 37, 246 -> 716, 390 -> 27
tot = pd.Series(Mc.sum(axis=1), index=piv.index)
print("GATE 1:", {w: int(tot.loc[w]) for w in (66, 246, 390)})

# per-state degree series (cell 9)
pairs = list(piv.columns)
srcs = np.array([p[0] for p in pairs]); dsts = np.array([p[1] for p in pairs])
states = sorted(set(srcs))
outdeg = pd.DataFrame({s: Mc[:, srcs == s].sum(axis=1) for s in states}, index=piv.index)
indeg  = pd.DataFrame({s: Mc[:, dsts == s].sum(axis=1) for s in states}, index=piv.index)
wend = pd.PeriodIndex([pd.Period("1989-07", "M") + int(w) - 1 for w in piv.index]).to_timestamp()

# GATE 2: group means at the GFC anchor (must print ~30.33 / 27.5)
w246 = piv.index.get_loc(246)
print("GATE 2: sender mean", round(outdeg[SENDERS].iloc[w246].mean(), 2),
      " receiver mean", round(indeg[RECEIVERS].iloc[w246].mean(), 2))

plt.rcParams.update({"font.size": 13, "axes.labelsize": 14, "legend.fontsize": 12})
fig, axes = plt.subplots(2, 1, figsize=(11, 6.5), sharex=True)
for ax, group, D, lab in [(axes[0], SENDERS, outdeg, "certified out-degree"),
                          (axes[1], RECEIVERS, indeg, "certified in-degree")]:
    for a, b in NBER:
        ax.axvspan(pd.Timestamp(a), pd.Timestamp(b), color="0.85", zorder=0)
    for s in group:
        ax.plot(wend, D[s], label=s, linewidth=1.6)
    ax.set_ylabel(lab)
    ax.legend(ncol=6, frameon=False, loc="lower right", bbox_to_anchor=(1, 1.0),
              borderaxespad=0, handlelength=1.4, columnspacing=1.0)
    ax.margins(x=0.01)
axes[0].set_title("(a) senders", loc="left")
axes[1].set_title("(b) receivers", loc="left")
axes[1].set_xlabel("window end month")
plt.tight_layout()
plt.savefig(BASE + r"\output\fig_06_roles_states.pdf")
plt.show()

# --- record version of cell 10: degree vs volatility (closes the unbanked gap) ---
sm = pd.read_stata(BASE + r"\data\clean\states_monthly.dta")
vol = pd.Series({s: sm["g_" + s].std() for s in states})
res = pd.DataFrame({
    "stat": ["corr_mean_outdegree_vol", "corr_mean_indegree_vol"],
    "value": [round(float(np.corrcoef(outdeg.mean()[states], vol[states])[0, 1]), 3),
              round(float(np.corrcoef(indeg.mean()[states], vol[states])[0, 1]), 3)],
})
print(res.to_string(index=False))
res.to_csv(BASE + r"\output\06a4_roles_volatility.csv", index=False)
print("saved output\\06a4_roles_volatility.csv")