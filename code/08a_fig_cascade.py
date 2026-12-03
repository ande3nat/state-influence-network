# 08a_fig_cascade.py -- the cascades body figure (fig:cascade): final active share
# vs threshold phi on the certified maps of the three GFC-entry windows (2008m6,
# 2008m12, 2009m6), historical seeds against the random-seed and random-placement
# bands. Rebuilt from the SAVED record output/11_cascade.csv (t2_cascade.py's
# output) -- no re-simulation, so the figure is a view of the record.
# Writes output/fig_08_cascade.pdf
import pandas as pd
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

BASE = r"."

plt.rcParams.update({"font.size": 12, "axes.titlesize": 13, "axes.labelsize": 12,
                     "legend.fontsize": 10, "xtick.labelsize": 11, "ytick.labelsize": 11})

res = pd.read_csv(BASE + r"\output\11_cascade.csv")

WINDOWS = [(228, "2008m6"), (234, "2008m12"), (240, "2009m6")]
SIZES = [3, 5, 10]

fig, axes = plt.subplots(3, 3, figsize=(13, 11), sharex=True, sharey=True)
for r, (wid, label) in enumerate(WINDOWS):
    for c, s in enumerate(SIZES):
        ax = axes[r, c]
        d = res[(res.wid == wid) & (res.tier == "certified") &
                (res.seed == "hist") & (res.s == s)].sort_values("phi")
        ax.fill_between(d.phi, d.A_seednull_p5, d.A_seednull_p95,
                        color="0.6", alpha=0.35, label="random seeds, 5--95%")
        ax.plot(d.phi, d.A_seednull_p50, color="0.4", lw=1.3, label="random seeds, median")
        ax.fill_between(d.phi, d.A_placenull_p5, d.A_placenull_p95,
                        color="tab:orange", alpha=0.22, label="random placement, 5--95%")
        ax.plot(d.phi, d.A_obs, "o-", color="tab:blue", lw=2.2, ms=6, label="historical seed")
        ax.set_title(f"{label} window, s = {s}  (L = {int(d.L.iloc[0])})")
        ax.set_ylim(0, 1)
        ax.grid(ls=":", alpha=0.5)
        if r == 2:
            ax.set_xlabel(r"threshold $\varphi$")
        if c == 0:
            ax.set_ylabel("final active share")
axes[0, 0].legend(frameon=False, loc="upper right")
fig.tight_layout()
fig.savefig(BASE + r"\output\fig_08_cascade.pdf")
print("saved " + BASE + r"\output\fig_08_cascade.pdf")

# GATE printout: the verdict cells (phi <= 0.3, certified, historical seeds) for the
# three plotted windows plus 2007m12 and the calm anchor, to check the banked reads:
# the historical seed sits INSIDE the random-seed band in most cells; the recorded
# below-band cell shows A_obs ~ 0.10 against a random-seed median ~ 0.62 in a dense
# window; wiring sits inside the placement band in sparse windows and below it in
# dense windows (AK/LA/TX unreachable).
t = res[(res.tier == "certified") & (res.seed == "hist") & (res.phi <= 0.3)].copy()
t["vsA"] = np.where(t.A_obs > t.A_seednull_p95, "above",
            np.where(t.A_obs < t.A_seednull_p5, "below", "inside"))
t["vsB"] = np.where(t.A_obs > t.A_placenull_p95, "above",
            np.where(t.A_obs < t.A_placenull_p5, "below", "inside"))
cols = ["label", "s", "phi", "L", "A_obs", "A_seednull_p50", "A_seednull_p95", "vsA",
        "A_placenull_p50", "A_placenull_p95", "vsB"]
print(t[cols].round(3).to_string(index=False))
