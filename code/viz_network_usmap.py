# viz_network_usmap.py -- certified influence maps drawn on US geography: each
# node sits at (approximately) the center of its state, over a light outline of
# the lower-48 state boundaries. AK and HI are repositioned to the lower left
# (standard map-inset convention) and marked as such. Same three windows and the
# same node/arrow conventions as viz_network_windows.py.
# Save in code/scratch/. Writes output/viz_networks_usmap.png and .pdf
import json
import urllib.request
import pandas as pd
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import FancyArrowPatch
from statsmodels.stats.multitest import multipletests

BASE = r"."
WINDOWS = [(66, "1994m12 (calm)"), (228, "2008m6 (crisis entry)"), (234, "2008m12 (deep crisis)")]
GEOJSON_URL = "https://raw.githubusercontent.com/PublicaMundi/MappingAPI/master/data/geojson/us-states.json"

# approximate state centers (lon, lat); AK and HI repositioned to the inset corner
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
    """flat projection: scale longitude so east-west distances are not stretched"""
    return (lon * COSLAT, lat)

# lower-48 outline from a public states GeoJSON; the figure still draws without it
outline = []
try:
    with urllib.request.urlopen(GEOJSON_URL, timeout=30) as f:
        gj = json.load(f)
    for feat in gj["features"]:
        name = feat["properties"].get("name", "")
        if name in ("Alaska", "Hawaii", "Puerto Rico"):
            continue
        geom = feat["geometry"]
        polys = geom["coordinates"] if geom["type"] == "MultiPolygon" else [geom["coordinates"]]
        for poly in polys:
            ring = poly[0]
            outline.append(np.array([xy(lon, lat) for lon, lat in ring]))
    print(f"outline loaded: {len(outline)} polygons")
except Exception as e:
    print(f"WARNING: could not load the US outline ({e}); drawing nodes and edges only")

cl = pd.read_csv(BASE + r"\output\05_sweep_edges.csv")
states = sorted(cl["src"].unique())
pos = {s: xy(*CENTERS[s]) for s in states}

fig, axes = plt.subplots(1, 3, figsize=(21, 6.5))
for ax, (wid, label) in zip(axes, WINDOWS):
    w = cl[cl["wid"] == wid]
    cert = multipletests(w["pval"].to_numpy(), alpha=0.05, method="fdr_bh")[0]
    edges = list(zip(w["src"].to_numpy()[cert], w["dst"].to_numpy()[cert]))
    print(f"wid {wid} {label}: {len(edges)} certified edges")

    for ring in outline:
        ax.plot(ring[:, 0], ring[:, 1], color="0.55", lw=0.9, zorder=0)

    deg = {s: 0 for s in states}
    for a, b in edges:
        deg[a] += 1
        deg[b] += 1

    alpha = max(0.14, min(0.6, 25 / max(len(edges), 1)))
    for a, b in edges:
        ax.add_patch(FancyArrowPatch(pos[a], pos[b], connectionstyle="arc3,rad=0.15",
                                     arrowstyle="-|>", mutation_scale=8,
                                     lw=0.9, color="tab:blue", alpha=alpha,
                                     shrinkA=5, shrinkB=5, zorder=1))
    for s in states:
        x, y = pos[s]
        ax.scatter([x], [y], s=35 + 14 * deg[s], c="crimson", edgecolors="white",
                   lw=0.7, zorder=2)
        suffix = "*" if s in REPOSITIONED else ""
        ax.text(x, y - 0.75, s + suffix, fontsize=9, ha="center", va="top", zorder=3)

    ax.set_title(f"{label} --- {len(edges)} certified edges", fontsize=15)
    ax.set_aspect("equal")
    ax.axis("off")

fig.text(0.01, 0.01, "* AK and HI repositioned", fontsize=10)
fig.tight_layout()
fig.savefig(BASE + r"\output\viz_networks_usmap.png", dpi=200)
fig.savefig(BASE + r"\output\viz_networks_usmap.pdf")
print("saved output/viz_networks_usmap.png and .pdf")

# GATES: edge counts must print 37 / 65 / 226 (banked certified counts for wids 66/228/234).
