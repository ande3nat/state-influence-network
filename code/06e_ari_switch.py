# 06e_ari_switch.py -- record run for the ARI headline switch: recompute every
# partition-agreement quantity in adjusted Rand, with NMI computed alongside as the
# gate (the NMI values must reproduce the banked record, proving the ARI numbers
# describe the same partitions before they replace anything).
# Writes output/06e_stability_{field}.csv, 06e_adjacent_{field}.csv, 06e_spec_matrix.csv
import pandas as pd
import numpy as np
import igraph as ig
import leidenalg as la
from itertools import combinations

BASE   = r"."
FIELDS = ["classical", "robust", "hc3", "resid"]
EDGES  = {
    "classical": BASE + r"\output\05_sweep_edges.csv",
    "robust":    BASE + r"\output\05_sweep_edges_robust.csv",
    "hc3":       BASE + r"\output\05_sweep_edges_hc3.csv",
    "resid":     BASE + r"\output\05_sweep_edges_resid.csv",
}
SEEDS = list(range(1, 16))

def pairwise(parts_memberships, method):
    vals = [ig.compare_communities(a, b, method=method)
            for a, b in combinations(parts_memberships, 2)]
    return float(np.mean(vals))

# ---- Part 1: stability, re-run with the same seeds, scored in ARI and NMI ----
for field in FIELDS:
    df = pd.read_csv(EDGES[field])
    bad = sorted(df.loc[df.fstat.isna(), "wid"].unique())
    df = df[~df.wid.isin(bad)]
    rows = []
    for wid, wdat in df.groupby("wid"):
        wdat = wdat.copy()
        wdat["wt"] = np.log1p(wdat["fstat"])
        g = ig.Graph.TupleList(zip(wdat["src"], wdat["dst"], wdat["wt"]),
                               directed=True, weights=True)
        assert g.vcount() == 50
        parts = [la.find_partition(g, la.ModularityVertexPartition,
                                   weights="weight", seed=s).membership for s in SEEDS]
        rows.append({"wid": wid,
                     "stab_ari": pairwise(parts, "adjusted_rand"),
                     "stab_nmi": pairwise(parts, "nmi")})
    out = pd.DataFrame(rows)
    stored = pd.read_csv(BASE + rf"\output\05_windows_{field}.csv")[["wid", "stability"]]
    out = out.merge(stored, on="wid", how="left")
    out["nmi_gap"] = (out.stab_nmi - out.stability).abs()
    out.to_csv(BASE + rf"\output\06e_stability_{field}.csv", index=False)
    print(f"[stability {field}] windows {len(out)}, "
          f"GATE max |NMI - stored stability| = {out.nmi_gap.max():.6f} (must be ~0)")
    for w in (66, 246):
        r = out[out.wid == w]
        if len(r):
            r = r.iloc[0]
            print(f"   wid {w}: stab_ARI {r.stab_ari:.3f}  stab_NMI {r.stab_nmi:.3f}  stored {r.stability:.3f}")

# ---- Part 2: adjacent-window agreement from stored memberships, ARI and NMI ----
memb = {}
for field in FIELDS:
    m = pd.read_csv(BASE + rf"\output\05_communities_{field}.csv")
    memb[field] = {wid: grp.sort_values("state")["comm"].tolist()
                   for wid, grp in m.groupby("wid")}
    wids = sorted(memb[field])
    rows = []
    for a, b in zip(wids, wids[1:]):
        if b == a + 1:
            rows.append({"wid": a,
                         "adj_ari": ig.compare_communities(memb[field][a], memb[field][b], method="adjusted_rand"),
                         "adj_nmi": ig.compare_communities(memb[field][a], memb[field][b], method="nmi")})
    pd.DataFrame(rows).to_csv(BASE + rf"\output\06e_adjacent_{field}.csv", index=False)
    print(f"[adjacent {field}] {len(rows)} consecutive pairs written")

# ---- Part 3: specification-agreement matrix, ARI and NMI, two window bases ----
triple = sorted(set(memb["classical"]) & set(memb["robust"]) & set(memb["hc3"]))
print(f"\n[spec matrix] triple-shared windows (classical/robust/hc3): {len(triple)}  (record: 368)")
rows = []
for fa, fb in combinations(FIELDS, 2):
    shared = sorted(set(memb[fa]) & set(memb[fb]))
    for basis, wset in (("pair-shared", shared), ("triple-shared", [w for w in triple if w in shared])):
        ar = np.mean([ig.compare_communities(memb[fa][w], memb[fb][w], method="adjusted_rand") for w in wset])
        nm = np.mean([ig.compare_communities(memb[fa][w], memb[fb][w], method="nmi") for w in wset])
        rows.append({"pair": f"{fa}-{fb}", "basis": basis, "n_windows": len(wset),
                     "mean_ari": round(float(ar), 3), "mean_nmi": round(float(nm), 3)})
out = pd.DataFrame(rows)
out.to_csv(BASE + r"\output\06e_spec_matrix.csv", index=False)
print(out.to_string(index=False))

# GATES:
# 1. Every stability block must print max |NMI - stored| ~ 0: the re-run reproduces
#    the record exactly, so the ARI columns describe the recorded partitions.
# 2. Spec-matrix NMI, triple-shared basis, must reproduce the banked values:
#    classical-robust 0.513, classical-hc3 0.489, robust-hc3 0.725;
#    resid rows should land near 0.229 / 0.216 / 0.221 (basis for the banked resid
#    values was not recorded -- whichever basis matches is the one they were on).
# 3. Verdict-neutrality check: eyeball that the ARI spec ordering matches the NMI
#    ordering (HC pair highest, resid pairs lowest); any flip is disclosed, not hidden.
