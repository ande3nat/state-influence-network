# 10b_fig_bands.py -- fig:bands rebuilt with paper terminology. Values are the Stage-9 summary's
# Part E table (the banked record): per specification and statistic, the 5th /
# median / 95th percentile of the crisis-to-calm era ratio over the fifty
# zero-link panels, and the real data's value.
import matplotlib
BASE = r"."
matplotlib.use("Agg")
import matplotlib.pyplot as plt

plt.rcParams.update({"font.size": 13, "axes.titlesize": 15, "axes.labelsize": 13,
                     "legend.fontsize": 11, "xtick.labelsize": 12, "ytick.labelsize": 12})

stats = ["p50 of $F$", "p90 of $F$", "p99 of $F$", "naive count"]
data = {
    "In-equation specification": {
        "p5":   [0.907, 0.916, 0.845, 0.763],
        "med":  [1.002, 1.004, 0.999, 1.003],
        "p95":  [1.099, 1.126, 1.131, 1.426],
        "real": [2.02, 1.75, 1.60, 2.66],
    },
    "Residual specification": {
        "p5":   [0.951, 0.935, 0.894, 0.781],
        "med":  [1.004, 0.999, 0.993, 0.997],
        "p95":  [1.062, 1.064, 1.080, 1.209],
        "real": [1.22, 1.21, 1.15, 1.63],
    },
}

fig, axes = plt.subplots(1, 2, figsize=(11, 5), sharey=True)
for ax, (title, d) in zip(axes, data.items()):
    x = range(len(stats))
    for i in x:
        ax.add_patch(plt.Rectangle((i - 0.22, d["p5"][i]), 0.44, d["p95"][i] - d["p5"][i],
                                   facecolor="0.75", edgecolor="0.4", zorder=1))
        ax.hlines(d["med"][i], i - 0.22, i + 0.22, color="0.2", lw=1.6, zorder=2)
    ax.scatter(list(x), d["real"], marker="D", s=70, color="crimson", zorder=3,
               label="real data")
    ax.axhline(1.0, color="0.5", lw=0.9, ls=":")
    ax.set_xticks(list(x))
    ax.set_xticklabels(stats, rotation=15)
    ax.set_title(title)
    ax.set_ylim(0.6, 2.9)
axes[0].set_ylabel("crisis-to-calm ratio (GFC anchor / calm anchor)")
# proxy legend entries
band_patch = plt.Rectangle((0, 0), 1, 1, facecolor="0.75", edgecolor="0.4")
med_line = plt.Line2D([0], [0], color="0.2", lw=1.6)
real_pt = plt.Line2D([0], [0], marker="D", color="w", markerfacecolor="crimson", markersize=9)
axes[0].legend([band_patch, med_line, real_pt],
               ["zero-link panels, 5th–95th percentile", "zero-link median", "real data"],
               frameon=False, loc="upper left")
fig.tight_layout()
fig.savefig(BASE + r"\output\fig_s9_bands.pdf")
print("saved")
