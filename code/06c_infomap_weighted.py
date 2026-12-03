# 06c_infomap_weighted.py -- record run for the Sec 6.1 algorithm-choice sentence:
# module counts on the complete weighted field at the four anchors, Infomap at
# log(1+F) / raw F / F^2 weights vs Leiden (pipeline standard: best of 15 seeds).
# Re-runs w66_communities.py cells 3-4 as a saved record.
# Writes output/06c_infomap_weighted.csv
import pandas as pd
import numpy as np
import igraph as ig
import leidenalg as la
from infomap import Infomap

PATH = r".\output\05_sweep_edges.csv"
OUT  = r".\output\06c_infomap_weighted.csv"
ANCHORS = [66, 246, 366, 402]   # calm, GFC, 2010s, COVID-handled

df = pd.read_csv(PATH)
rows = []
for wid in ANCHORS:
    w = df[df["wid"] == wid].copy()
    assert len(w) == 2450, f"wid {wid}: expected 2450 pairs, got {len(w)}"
    states = sorted(w["src"].unique())
    assert len(states) == 50
    idx = {s: i for i, s in enumerate(states)}

    # Infomap at the three weightings (w66_communities.py cells 3-4, seed 42)
    for label, wts in [("log1pF", np.log1p(w["fstat"])),
                       ("rawF",   w["fstat"]),
                       ("F2",     w["fstat"] ** 2)]:
        im = Infomap("--directed --seed 42 --silent")
        for s, d, wt in zip(w["src"], w["dst"], wts):
            im.add_link(idx[s], idx[d], wt)
        im.run()
        rows.append({"wid": wid, "weights": label,
                     "algorithm": "infomap", "n_modules": im.num_top_modules})

    # Leiden on log(1+F), best of 15 seeds by quality (pipeline standard, 05_build_graphs.py)
    edges = list(zip(w["src"], w["dst"], np.log1p(w["fstat"])))
    g = ig.Graph.TupleList(edges, directed=True, weights=True)
    best = None
    for s in range(1, 16):
        p = la.find_partition(g, la.ModularityVertexPartition, weights="weight", seed=s)
        if best is None or p.quality() > best.quality():
            best = p
    rows.append({"wid": wid, "weights": "log1pF",
                 "algorithm": "leiden", "n_modules": len(best)})

out = pd.DataFrame(rows)
print(out.to_string(index=False))
out.to_csv(OUT, index=False)
print(f"\nsaved {OUT}")

# GATES:
# 1. leiden at wid 402 must print n_modules = 3 (matches the era-portrait record).
# 2. The Sec 6.1 sentence is scoped by what prints here: if infomap/log1pF is 1 at
#    every anchor, "returns the trivial partition on the weighted field" stands as is;
#    if raw F or F^2 breaks 1 anywhere, the sentence gets scoped to the log(1+F)
#    weighting, and if log1pF itself breaks 1 at some anchor, scoped to those windows.
