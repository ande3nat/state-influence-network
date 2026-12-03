
# %% cell 1: configuration

import pandas as pd
import numpy as np
import igraph as ig
import leidenalg as la
from itertools import combinations


BASE   = r"."
FIELD  = "resid"
INPUTS = {
    "classical": BASE + r"\output\05_sweep_edges.csv",
    "robust":    BASE + r"\output\05_sweep_edges_robust.csv",
    "hc3":       BASE + r"\output\05_sweep_edges_hc3.csv",
    "resid":     BASE + r"\output\05_sweep_edges_resid.csv",
    }
SEEDS     = list(range(1, 16))
OUT_MEMB  = BASE + rf"\output\05_communities_{FIELD}.csv"
OUT_WIND  = BASE + rf"\output\05_windows_{FIELD}.csv"



# %% cell 2: load and handoff sddertions

df = pd.read_csv(INPUTS[FIELD])
bad = sorted(df.loc[df.fstat.isna(), "wid"].unique())
print(f"windows with missing F (dropped whole): {len(bad)}")
df = df[~df.wid.isin(bad)]
assert len(df) % 2_450 == 0
assert df["wid"].nunique() == 444 - len(bad)
states = sorted(df["src"].unique())
assert len(states) == 50
print(f"field {FIELD}: handoff OK")


# %% cell 3: one window's communities + stability

def window_communities(wdat, seeds):
    wdat = wdat.copy()
    wdat["wt"] = np.log1p(wdat["fstat"])
    edges = list(zip(wdat["src"], wdat["dst"], wdat["wt"]))
    g = ig.Graph.TupleList(edges, directed=True, weights=True)
    assert g.vcount() == 50
    
    parts = [la.find_partition(g, la.ModularityVertexPartition, weights="weight", seed=s) for s in seeds]
    
    best = max(parts, key=lambda p: p.quality())
    nmis = [ig.compare_communities(a.membership, b.membership, method="nmi")
            for a, b in combinations(parts, 2)]
    membership = {g.vs[i]["name"]: best.membership[i] for i in range(g.vcount())}
    return membership, len(best), best.quality(), float(np.mean(nmis))



# %% cell 4: the sweep over all windows

memb_rows, wind_rows = [], []
for wid, wdat in df.groupby("wid"):
    membership, ncomm, q, stab = window_communities(wdat, SEEDS)
    for st, c in membership.items():
        memb_rows.append({"wid": wid, "state": st, "comm": c})
    wind_rows.append({"wid": wid, "n_comm": ncomm, "quality": q, "stability": stab})
    if wid % 50 == 0:
        print(f"  ...window {wid} of 444")
        
        

# %% cell 5: save and gate

memb = pd.DataFrame(memb_rows)
wind = pd.DataFrame(wind_rows)
memb.to_csv(OUT_MEMB, index=False)
wind.to_csv(OUT_WIND, index=False)

print(len(memb), "membership rows")
w66  = wind[wind.wid == 66].iloc[0]
w246 = wind[wind.wid == 246].iloc[0]
print("wid 66 :", w66.n_comm, round(w66.quality, 4), round(w66.stability, 3))
print("wid 246 :", w246.n_comm, round(w246.quality, 4), round(w246.stability, 3))
sand = memb[(memb.wid == 246) & (memb.state.isin(["AZ", "CA", "FL", "NV"]))]["comm"].nunique()
print("246 sand together:", sand == 1)
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    
    

