# 08b_fig_rphi.py -- the branching-condition series: R over the 444 windows,
# certified (solid) vs naive (dashed), panels at phi = 0.1 and 0.2, line at R = 1,
# NBER recessions shaded. Plots straight from the saved record
# output/06_cascade_condition_classical.csv (persistence.py cell 12's output) --
# no re-computation. Replaces the screen-only persistence.py cell-13 figure.
# Writes output/fig_08_rphi.pdf
import pandas as pd
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

BASE = r"."

plt.rcParams.update({"font.size": 12, "axes.titlesize": 13, "axes.labelsize": 12,
                     "legend.fontsize": 10, "xtick.labelsize": 11, "ytick.labelsize": 11})

casc = pd.read_csv(BASE + r"\output\06_cascade_condition_classical.csv")
wend = pd.PeriodIndex([pd.Period("1989-07", "M") + w - 1
                       for w in sorted(casc["wid"].unique())]).to_timestamp()

NBER = [("1990-07", "1991-03"), ("2001-03", "2001-11"),
        ("2007-12", "2009-06"), ("2020-02", "2020-04")]

fig, axes = plt.subplots(3, 1, figsize=(12, 10), sharex=True)
for ax, phi in zip(axes, [0.1, 0.2, 0.3]):
    for a, b in NBER:
        ax.axvspan(pd.Timestamp(a), pd.Timestamp(b), color="0.88", zorder=0)
    for tier, ls in [("certified", "-"), ("naive", "--")]:
        d = casc[(casc.tier == tier) & (casc.phi == phi)].sort_values("wid")
        ax.plot(wend, d["R"].values, ls, lw=1.6, label=tier)
        n_above = int((d["R"] > 1).sum())
        print(f"phi {phi} {tier}: {n_above} windows with R > 1")
    ax.axhline(1, color="crimson", lw=1.0)
    ax.set_ylabel(f"$R$ at $\\varphi = {phi}$")
    ax.legend(frameon=False, loc="upper right")
axes[1].set_xlabel("window end date (shaded: NBER recessions)")
fig.tight_layout()
fig.savefig(BASE + r"\output\fig_08_rphi.pdf")
print("saved " + BASE + r"\output\fig_08_rphi.pdf")

# GATES: the printed R>1 counts must reproduce the banked record:
# phi 0.1 certified 225, naive 307; phi 0.2 certified 79, naive 150.
