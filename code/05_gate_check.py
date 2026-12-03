
import pandas as pd
path = r".\output\05_sweep_edges.csv"
df = pd.read_csv(path)
print(len(df))
print(df["wid"].nunique())
print(df.groupby("wid").size().unique())
print((df.loc[df["wid"] == 66, "pval"] < 0.05).sum())
