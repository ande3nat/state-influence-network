# viz_network_windows.py -- visualizations of the certified influence maps.
# Three windows on a SHARED circular layout (states alphabetical around the circle,
# same position in every panel, so density comparisons are honest):
#   1994m12 calm (wid 66, 37 certified edges)
#   2008m6 crisis entry (wid 228, 65 edges)
#   2008m12 deep crisis (wid 234, 226 edges) -- the densification panel
# Node size = that window's certified degree (in+out). Arrows run source -> destination.
# Save in code/scratch/. Writes output/viz_networks.png and .pdf
import pandas as pd
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import FancyArrowPatch
from statsmodels.stats.multitest import multipletests

BASE = r"."
WINDOWS = [(66, "1994m12 (calm)"), (228, "2008m6 (crisis entry)"), (234, "2008m12 (deep crisis)")]

cl = pd.read_csv(BASE + r"\output\05_sweep_edges.csv")
states = sorted(cl["src"].unique())
S = len(states)

# fixed circular layout, shared by every panel
ang = {s: np.pi / 2 - 2 * np.pi * i / S for i, s in enumerate(states)}  # start at top, clockwise
pos = {s: (np.cos(a), np.sin(a)) for s, a in ang.items()}

fig, axes = plt.subplots(1, 3, figsize=(19, 7))
for ax, (wid, label) in zip(axes, WINDOWS):
    w = cl[cl["wid"] == wid]
    cert = multipletests(w["pval"].to_numpy(), alpha=0.05, method="fdr_bh")[0]
    edges = list(zip(w["src"].to_numpy()[cert], w["dst"].to_numpy()[cert]))
    print(f"wid {wid} {label}: {len(edges)} certified edges")

    deg = {s: 0 for s in states}
    for a, b in edges:
        deg[a] += 1
        deg[b] += 1

    # edges: curved gray arrows, lighter when the panel is dense
    alpha = max(0.12, min(0.55, 22 / max(len(edges), 1)))
    for a, b in edges:
        ax.add_patch(FancyArrowPatch(pos[a], pos[b], connectionstyle="arc3,rad=0.12",
                                     arrowstyle="-|>", mutation_scale=9,
                                     lw=0.9, color="0.35", alpha=alpha,
                                     shrinkA=7, shrinkB=7, zorder=1))
    # nodes
    xs = [pos[s][0] for s in states]
    ys = [pos[s][1] for s in states]
    sizes = [40 + 16 * deg[s] for s in states]
    ax.scatter(xs, ys, s=sizes, c="tab:blue", edgecolors="white", lw=0.8, zorder=2)
    # labels just outside the circle, rotated to the radius
    for s in states:
        a = ang[s]
        rot = np.degrees(a)
        ha = "left"
        if rot > 90 or rot < -90:
            rot += 180
            ha = "right"
        ax.text(1.10 * np.cos(a), 1.10 * np.sin(a), s, fontsize=10, rotation=rot,
                ha=ha, va="center", rotation_mode="anchor")
    ax.set_title(f"{label} --- {len(edges)} certified edges", fontsize=15)
    ax.set_xlim(-1.32, 1.32)
    ax.set_ylim(-1.32, 1.32)
    ax.set_aspect("equal")
    ax.axis("off")

fig.tight_layout()
fig.savefig(BASE + r"\output\viz_networks.png", dpi=200)
fig.savefig(BASE + r"\output\viz_networks.pdf")
print("saved output/viz_networks.png and .pdf")

# GATES: edge counts must print 37 / 65 / 226 (banked certified counts for wids 66/228/234).
