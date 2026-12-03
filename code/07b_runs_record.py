# 07b_runs_record.py -- record run for the edge-dynamics run-length numbers:
# recomputes persistence.py cells 2-5 (classical tier) and SAVES what they only
# printed, so every run-length figure in the paper has a saved record.
# Writes output/07b_run_lengths.csv (every run) and output/07b_runs_summary.csv
import pandas as pd
import numpy as np
from statsmodels.stats.multitest import multipletests

BASE = r"."

cl = pd.read_csv(BASE + r"\output\05_sweep_edges.csv")
piv = cl.pivot(index="wid", columns=["src", "dst"], values="pval").sort_index()
Mc = np.zeros(piv.shape, dtype=bool)
for i, w in enumerate(piv.index):
    Mc[i] = multipletests(piv.loc[w].to_numpy(), alpha=0.05, method="fdr_bh")[0]
pairs = ["%s_%s" % p for p in piv.columns]

# ---- every run: pair, start wid, end wid, length (persistence.py cell 3/4 logic) ----
rows = []
for j in range(Mc.shape[1]):
    col = Mc[:, j]; length = 0; start = None
    for i, v in enumerate(col):
        if v:
            if length == 0:
                start = i
            length += 1
        elif length > 0:
            rows.append({"pair": pairs[j], "wid_start": start + 1,
                         "wid_end": start + length, "length": length})
            length = 0
    if length > 0:
        rows.append({"pair": pairs[j], "wid_start": start + 1,
                     "wid_end": start + length, "length": length})
runs = pd.DataFrame(rows)
runs.to_csv(BASE + r"\output\07b_run_lengths.csv", index=False)

# ---- disjoint-evidence pairs (cell 5: first-to-last span, gaps allowed) ----
span155 = 0
for j in range(Mc.shape[1]):
    idx = np.where(Mc[:, j])[0]
    if len(idx) and idx[-1] - idx[0] >= 155:
        span155 += 1

# ---- adjacent-window certified Jaccard (cell 3) ----
jac = np.mean([(Mc[i] & Mc[i + 1]).sum() / max((Mc[i] | Mc[i + 1]).sum(), 1)
               for i in range(Mc.shape[0] - 1)])

L = runs["length"]
summary = pd.DataFrame([{
    "certified_pair_windows": int(Mc.sum()),
    "n_runs": len(runs),
    "median_run": float(L.median()),
    "mean_run": round(float(L.mean()), 1),
    "max_run": int(L.max()),
    "share_runs_le3": round(float((L <= 3).mean()), 3),
    "adjacent_jaccard": round(float(jac), 3),
    "runs_gt_120": int((L > 120).sum()),
    "runs_ge_155": int((L >= 155).sum()),
    "disjoint_pairs_sep155": span155,
}])
summary.to_csv(BASE + r"\output\07b_runs_summary.csv", index=False)
print(summary.T.to_string(header=False))
print("\nruns longer than 120 windows (the echo-wall list):")
print(runs[runs["length"] > 120].sort_values("length", ascending=False).to_string(index=False))

# GATES (must reproduce the banked record exactly):
# certified_pair_windows 117,867; n_runs 7,569; median 4; mean 15.6; max 166;
# share <=3 = 0.455; adjacent_jaccard 0.759; disjoint_pairs_sep155 = 904.
# NEW banked numbers this run creates: runs_gt_120 and runs_ge_155 (previously
# screen-only in persistence.py cell 4).
