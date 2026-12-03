import pandas as pd

def bh_count(pvals, q=0.05):
    p = pvals.sort_values().reset_index(drop=True)    #  reset_index(drop=True) -- indexes by its new order instead of taking old tag with it.
    m = len(p)
    rank = pd.Series(range(1, m + 1))
    bar = rank * q / m
    passes = p <= bar
    if passes.any():
        return int(rank[passes].max())
    else:
        return 0
    
# toy model
toy = pd.Series([0.001, 0.004, 0.016, 0.019, 0.055, 0.13, 0.35, 0.48, 0.71, 0.94])
print(bh_count(toy))      # should be 4

# real model
df = pd.read_csv(r".\output\05_sweep_edges.csv")
print(bh_count(df.loc[df["wid"] == 66, "pval"]))     # should be 37.

# establishment cross-check
from statsmodels.stats.multitest import multipletests
rej, p_adj, _, _ = multipletests(df.loc[df["wid"] == 66, "pval"], alpha=0.05, method="fdr_bh")
print(rej.sum())



    
    
