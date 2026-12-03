# 10c_fig_power.py -- fig:power in the original harvest style: one plot, shaded min-max bands over
# the 5 planted panels, left axis = recovery share, right axis (red) = false
# certified edges, dashed line = the registered power gate (0.80). Values from
# the Stage-9 summary Part F table (banked record). Paper terminology only.
import matplotlib
BASE = r"."
matplotlib.use("Agg")
import matplotlib.pyplot as plt

plt.rcParams.update({"font.size": 12, "axes.labelsize": 12,
                     "legend.fontsize": 10, "xtick.labelsize": 11, "ytick.labelsize": 11})

betas = [0.2, 0.5, 1.0]
naive_lo, naive_hi = [0.20, 0.54, 0.56], [0.37, 0.64, 0.70]
bh_lo, bh_hi       = [0.01, 0.27, 0.41], [0.06, 0.37, 0.58]
fc_lo, fc_hi       = [0, 6, 140], [3, 37, 437]
mid = lambda lo, hi: [(a + b) / 2 for a, b in zip(lo, hi)]

fig, ax = plt.subplots(figsize=(10, 5.2))
axr = ax.twinx()

ax.fill_between(betas, naive_lo, naive_hi, color="tab:orange", alpha=0.3)
ax.plot(betas, mid(naive_lo, naive_hi), "o-", color="tab:orange", lw=2,
        label="naive $p<0.05$, range over 5 panels")
ax.fill_between(betas, bh_lo, bh_hi, color="tab:blue", alpha=0.3)
ax.plot(betas, mid(bh_lo, bh_hi), "s-", color="tab:blue", lw=2,
        label="BH-certified, range over 5 panels")
ax.axhline(0.80, color="black", ls="--", lw=1.4,
           label="registered power gate (0.80)")

axr.fill_between(betas, fc_lo, fc_hi, color="tab:red", alpha=0.25)
axr.plot(betas, mid(fc_lo, fc_hi), "^-", color="tab:red", lw=2)
ax.plot([], [], "^-", color="tab:red",
        label="false certified, in-equation (right axis)")

ax.set_xlabel(r"planted link strength $\beta$")
ax.set_ylabel("share of 100 planted pairs recovered")
axr.set_ylabel("false certified edges (in-equation), per window", color="tab:red")
axr.tick_params(axis="y", colors="tab:red")
ax.set_xticks(betas)
ax.set_ylim(0, 1.0)
axr.set_ylim(0, 460)
ax.legend(loc="upper left", bbox_to_anchor=(0.01, 0.76), frameon=True,
          framealpha=0.95, edgecolor="0.8")
fig.tight_layout()
fig.savefig(BASE + r"\output\fig_s9_power.pdf")
print("saved")
