# viz_blocs_hubs_separate.py -- the three contrast diagrams for window 2008m12
# (wid 234), each written as its OWN image:
#   1. viz_blocs_fill     -- the apparent blocs as a filled map (Leiden choropleth)
#   2. viz_hub_fans       -- hub structure, single map: each top sender's certified
#                            edges in its own color, all other senders' edges gray
#   3. viz_hub_grid       -- hub structure, small multiples: one mini-map per top
#                            sender showing only that hub's fan
# Save in code/scratch/. Writes output/viz_blocs_fill.png/.pdf,
# output/viz_hub_fans.png/.pdf, output/viz_hub_grid.png/.pdf
# Requires: pandas, numpy, matplotlib, statsmodels, igraph, leidenalg.
import json
import urllib.request
import pandas as pd
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import FancyArrowPatch
from statsmodels.stats.multitest import multipletests
import igraph as ig
import leidenalg as la

BASE = r"."
WID, LABEL = 234, "2008m12"
GEOJSON_URL = "https://raw.githubusercontent.com/PublicaMundi/MappingAPI/master/data/geojson/us-states.json"

NAME2AB = {
 "Alabama":"AL","Arizona":"AZ","Arkansas":"AR","California":"CA","Colorado":"CO",
 "Connecticut":"CT","Delaware":"DE","Florida":"FL","Georgia":"GA","Idaho":"ID",
 "Illinois":"IL","Indiana":"IN","Iowa":"IA","Kansas":"KS","Kentucky":"KY",
 "Louisiana":"LA","Maine":"ME","Maryland":"MD","Massachusetts":"MA","Michigan":"MI",
 "Minnesota":"MN","Mississippi":"MS","Missouri":"MO","Montana":"MT","Nebraska":"NE",
 "Nevada":"NV","New Hampshire":"NH","New Jersey":"NJ","New Mexico":"NM","New York":"NY",
 "North Carolina":"NC","North Dakota":"ND","Ohio":"OH","Oklahoma":"OK","Oregon":"OR",
 "Pennsylvania":"PA","Rhode Island":"RI","South Carolina":"SC","South Dakota":"SD",
 "Tennessee":"TN","Texas":"TX","Utah":"UT","Vermont":"VT","Virginia":"VA",
 "Washington":"WA","West Virginia":"WV","Wisconsin":"WI","Wyoming":"WY",
}
CENTERS = {
 "AL": (-86.8, 32.8), "AZ": (-111.7, 34.3), "AR": (-92.4, 34.9), "CA": (-119.6, 37.2),
 "CO": (-105.5, 39.0), "CT": (-72.7, 41.6), "DE": (-75.5, 39.0), "FL": (-81.6, 28.6),
 "GA": (-83.4, 32.6), "ID": (-114.6, 44.4), "IL": (-89.2, 40.0), "IN": (-86.3, 39.9),
 "IA": (-93.5, 42.0), "KS": (-98.4, 38.5), "KY": (-85.3, 37.5), "LA": (-92.5, 31.1),
 "ME": (-69.2, 45.4), "MD": (-76.8, 39.2), "MA": (-71.8, 42.3), "MI": (-84.8, 43.5),
 "MN": (-94.3, 46.3), "MS": (-89.7, 32.7), "MO": (-92.5, 38.4), "MT": (-109.6, 47.0),
 "NE": (-99.8, 41.5), "NV": (-116.6, 39.3), "NH": (-71.6, 43.7), "NJ": (-74.6, 40.1),
 "NM": (-106.1, 34.4), "NY": (-75.5, 43.0), "NC": (-79.4, 35.5), "ND": (-100.5, 47.4),
 "OH": (-82.8, 40.3), "OK": (-97.5, 35.6), "OR": (-120.6, 43.9), "PA": (-77.8, 40.9),
 "RI": (-71.4, 41.7), "SC": (-80.9, 33.9), "SD": (-100.2, 44.4), "TN": (-86.3, 35.8),
 "TX": (-99.3, 31.4), "UT": (-111.7, 39.3), "VT": (-72.7, 44.1), "VA": (-78.8, 37.5),
 "WA": (-120.4, 47.4), "WV": (-80.6, 38.6), "WI": (-89.8, 44.6), "WY": (-107.6, 43.0),
 "AK": (-125.5, 28.0), "HI": (-119.5, 26.0),   # repositioned
}
REPOSITIONED = {"AK", "HI"}
COSLAT = np.cos(np.radians(38.0))

def xy(lon, lat):
    return (lon * COSLAT, lat)

polys_by_state, outline = {}, []
try:
    with urllib.request.urlopen(GEOJSON_URL, timeout=30) as f:
        gj = json.load(f)
    for feat in gj["features"]:
        name = feat["properties"].get("name", "")
        if name not in NAME2AB:
            continue
        geom = feat["geometry"]
        polys = geom["coordinates"] if geom["type"] == "MultiPolygon" else [geom["coordinates"]]
        rings = [np.array([xy(lon, lat) for lon, lat in poly[0]]) for poly in polys]
        polys_by_state[NAME2AB[name]] = rings
        outline.extend(rings)
    print(f"outline loaded: {len(outline)} polygons, {len(polys_by_state)} states")
except Exception as e:
    print(f"WARNING: could not load the US outline ({e}); the fill map needs it")

# ---------------- shared data prep ----------------
cl = pd.read_csv(BASE + r"\output\05_sweep_edges.csv")
w = cl[cl["wid"] == WID].copy()
states = sorted(cl["src"].unique())
pos = {s: xy(*CENTERS[s]) for s in states}
idx = {s: i for i, s in enumerate(states)}

g = ig.Graph(directed=True)
g.add_vertices(len(states))
g.add_edges([(idx[a], idx[b]) for a, b in zip(w["src"], w["dst"])])
g.es["weight"] = np.log1p(w["fstat"].to_numpy()).tolist()
best = None
for seed in range(1, 16):
    part = la.find_partition(g, la.ModularityVertexPartition, weights="weight", seed=seed)
    if best is None or part.quality() > best.quality():
        best = part
member = {states[v]: best.membership[v] for v in range(len(states))}
print(f"wid {WID}: Leiden communities = {len(set(best.membership))} "
      f"(all-window record average 2.92), Q = {best.quality():.4f}")

certmask = multipletests(w["pval"].to_numpy(), alpha=0.05, method="fdr_bh")[0]
cedges = list(zip(w["src"].to_numpy()[certmask], w["dst"].to_numpy()[certmask]))
print(f"GATE wid {WID}: certified edges = {len(cedges)} (banked 226)")
outdeg = {s: 0 for s in states}
for a, b in cedges:
    outdeg[a] += 1
top_senders = sorted(states, key=lambda s: -outdeg[s])[:6]
hub_share = sum(outdeg[s] for s in top_senders) / max(len(cedges), 1)
print("top senders:", [(s, outdeg[s]) for s in top_senders],
      f"-- carrying {hub_share:.0%} of the {len(cedges)} certified edges")

BLOC_FILLS = plt.get_cmap("Set2").colors
HUB_COLORS = ["#d62728", "#1f77b4", "#2ca02c", "#9467bd", "#ff7f0e", "#17becf"]
hubcol = {s: HUB_COLORS[i] for i, s in enumerate(top_senders)}

def save(fig, stem):
    fig.savefig(BASE + rf"\output\{stem}.png", dpi=200, bbox_inches="tight")
    fig.savefig(BASE + rf"\output\{stem}.pdf", bbox_inches="tight")
    plt.close(fig)
    print(f"saved output/{stem}.png and .pdf")

# ---------------- image 1: the blocs choropleth ----------------
fig, ax = plt.subplots(figsize=(12, 8))
for s, rings in polys_by_state.items():
    col = BLOC_FILLS[member[s] % len(BLOC_FILLS)]
    for ring in rings:
        ax.fill(ring[:, 0], ring[:, 1], color=col, lw=0.7, edgecolor="white", zorder=1)
for s in states:
    x, y = pos[s]
    if s in REPOSITIONED:
        ax.scatter([x], [y], s=240, c=[BLOC_FILLS[member[s] % len(BLOC_FILLS)]],
                   edgecolors="white", lw=0.8, zorder=2)
    ax.text(x, y, s + ("*" if s in REPOSITIONED else ""),
            fontsize=11, ha="center", va="center", zorder=3)
ax.set_title(f"The apparent blocs, {LABEL}\n"
             f"fill = Leiden community of the complete weighted map;\n"
             f"the null models explain these blocs by density and hubs", fontsize=16)
ax.set_aspect("equal")
ax.axis("off")
fig.text(0.01, 0.01, "* AK and HI repositioned", fontsize=10)
save(fig, "viz_blocs_fill")

# ---------------- image 2: hub fans, single map ----------------
fig, ax = plt.subplots(figsize=(13, 8.5))
for ring in outline:
    ax.plot(ring[:, 0], ring[:, 1], color="0.55", lw=0.9, zorder=0)
for a, b in cedges:
    if a not in hubcol:
        ax.add_patch(FancyArrowPatch(pos[a], pos[b], connectionstyle="arc3,rad=0.15",
                                     arrowstyle="-", lw=0.8, color="0.60", alpha=0.6,
                                     shrinkA=5, shrinkB=5, zorder=1))
for a, b in cedges:
    if a in hubcol:
        ax.add_patch(FancyArrowPatch(pos[a], pos[b], connectionstyle="arc3,rad=0.15",
                                     arrowstyle="-|>", mutation_scale=9,
                                     lw=1.4, color=hubcol[a], alpha=0.65,
                                     shrinkA=5, shrinkB=5, zorder=2))
for s in states:
    x, y = pos[s]
    if s in hubcol:
        ax.scatter([x], [y], s=120 + 26 * outdeg[s], c=[hubcol[s]],
                   edgecolors="black", lw=1.4, zorder=3)
        ax.text(x, y - 0.85, f"{s} ({outdeg[s]})", fontsize=12, fontweight="bold",
                ha="center", va="top", zorder=4)
    else:
        ax.scatter([x], [y], s=30 + 10 * outdeg[s], c="0.45",
                   edgecolors="white", lw=0.6, zorder=3)
        ax.text(x, y - 0.7, s + ("*" if s in REPOSITIONED else ""),
                fontsize=8, color="0.35", ha="center", va="top", zorder=4)
ax.set_title(f"The hub structure that survives, {LABEL}\n"
             f"each top sender's certified edges in its own color "
             f"({hub_share:.0%} of {len(cedges)} edges from six states); other senders in gray",
             fontsize=16)
ax.set_aspect("equal")
ax.axis("off")
fig.text(0.01, 0.01, "* AK and HI repositioned", fontsize=10)
save(fig, "viz_hub_fans")

# ---------------- image 3: hub small multiples ----------------
fig, axes = plt.subplots(2, 3, figsize=(16.5, 9))
for i, h in enumerate(top_senders):
    ax = axes[i // 3, i % 3]
    for ring in outline:
        ax.plot(ring[:, 0], ring[:, 1], color="0.55", lw=0.8, zorder=0)
    col = hubcol[h]
    fan = [(a, b) for a, b in cedges if a == h]
    receivers = {b for _, b in fan}
    for a, b in fan:
        ax.add_patch(FancyArrowPatch(pos[a], pos[b], connectionstyle="arc3,rad=0.12",
                                     arrowstyle="-|>", mutation_scale=7,
                                     lw=1.3, color=col, alpha=0.75,
                                     shrinkA=4, shrinkB=4, zorder=1))
    for s in states:
        x, y = pos[s]
        if s == h:
            continue
        ax.scatter([x], [y], s=26 if s in receivers else 12,
                   c=col if s in receivers else "0.45",
                   edgecolors="white", lw=0.4, zorder=2)
    hx, hy = pos[h]
    ax.scatter([hx], [hy], s=330, c=[col], edgecolors="black", lw=1.6, zorder=3)
    ax.text(hx, hy - 1.1, h, fontsize=13, fontweight="bold", ha="center", va="top", zorder=4)
    ax.set_title(f"{h}: {outdeg[h]} certified out-edges", fontsize=14)
    ax.set_aspect("equal")
    ax.axis("off")
fig.suptitle(f"The hub structure that survives, {LABEL}: the top six senders carry "
             f"{hub_share:.0%} of the {len(cedges)} certified edges", fontsize=16)
fig.text(0.01, 0.01, "* AK and HI repositioned", fontsize=10)
save(fig, "viz_hub_grid")

# GATES: certified count must print 226 (banked, wid 234); Leiden community count
# printed vs the 2.92 all-window average; hub-share % computed at run time --
# bank it from the printout before quoting.
