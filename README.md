# The Structure and Dynamics of a Directed Influence Network of the US State Economies

Code and run records for a research project that builds directed influence networks
among the 50 US state economies and then audits them. Each network is built from
pairwise Granger-causality tests on the Philadelphia Fed state coincident indexes
(one regression per ordered pair of states, 2,450 pairs per network), estimated on a
rolling ten-year window that advances one month at a time: 444 networks, 1979 to 2026.
The audit applies multiple-testing control (Benjamini-Hochberg), bootstrap-calibrated
critical values (a dependent wild bootstrap), calibrated synthetic panels, and a family
of null-model comparisons to separate the structures that can be defended from the
ones the standard construction manufactures by chance.

The paper this code supports is a sole-authored ECON 495 course paper (UNLV, Fall 2026).
The paper text is not in this repository while the course and journal reviews are in
progress; it will be added afterward.

## Repository organization

```
state-influence-network/
  code/        all pipeline scripts: Stata .do files and Python .py files, in one
               folder because the scripts call each other as `do code/<name>.do`
  logs/        one unedited Stata run record per pipeline script, plus the harvest
               logs that summarize the large batch runs (see "Logs" below)
  figures/     the figures produced by the pipeline, as used in the paper
  environment.yml   conda environment for the Python scripts (Python 3.12)
  LICENSE      MIT
```

Not in the repository:

- **Data.** The raw input is the Philadelphia Fed's state coincident index file,
  which anyone can download (see "Data" below). It is not redistributed here.
- **Intermediate datasets** (`data/`, `output/`): everything there is regenerated
  by running the pipeline.
- **Per-instance batch logs.** The bootstrap ran as 12 parallel Stata instances and
  the synthetic-panel experiments as hundreds of generation/sweep runs. Their ~410
  per-instance logs are summarized by the harvest logs that are included
  (`04d5_harvest.log`, `09_synth_harvest.log`, `10_harvest.log`, `10_synth_harvest.log`).

## The pipeline

Scripts are numbered in run order. The number prefix is the stage; letters within a
stage are sub-steps. `fig_` scripts draw figures, `tab_` scripts write LaTeX tables,
`batch` scripts launch multi-instance runs, and `harvest` scripts collect batch
output into one record.

**01-02 - data and descriptives**

- `01_import_clean.do` - import the coincident indexes, convert to monthly growth
  rates, unit-root checks, save the clean panel
- `1b_making_outputs.do` - creates the `data/clean` and `output` folders and
  initial exports
- `02_descriptives.do`, `02_tab_desc.do`, `02_fig_corr.do` - descriptive statistics,
  table and correlation figure
- `02_fig_factor.do`, `02_pc1_reconcile.do` - the national factor and the PC1
  reconciliation check
- `02.5_scratch_varsoc.do` - the lag-order record: information-criterion polling
  (varsoc) behind the pre-committed choice of three lags
- `02x_deliverables.do`, `02xx_add_deliverables.do` - early deliverable exports

**03-04 - the engine and the rolling movie**

- `03_granger_engine.do` - the pair equation: each state's growth on its own three
  lags, the source state's three lags, the national index's three lags, and eleven
  COVID dummies; the F-test on the source lags decides each edge
- `04_movie.do`, `04_footprint.do` - the 444 rolling windows and the COVID-dummy
  footprint
- `04b_decay.do`, `04b_fig_decay.do` - edge persistence/decay
- `04c_placebo.do` - placebo check on the dummy placement
- `04d_sweep.do` - the main sweep: every pair, every window, classical thresholds
- `04d2_sweep_robust.do`, `04d3_sweep_hc3.do`, `04d4_sweep_resid.do` - the same sweep
  under HC1, HC3, and the residual-based specification
- `04d5_*` - the dependent wild bootstrap: `04d5_bootstrap*.do` (the resampler, and
  its v2/v3 batch variants), `04d5_boot_partition.do` + `04d5_boot_part01..12.do`
  (the 12-instance launch), `04d5_boot_merge.do` (assembly), `04d5_bracket.do`,
  `04d5_harvest.do`, `04d5_reps_harvest.do` (B=999 on eight windows),
  `04d5_leak_test.do`, `04d5_resid402_check.do` (checks)
- `04e_sweep_certify.do` - the certified (Benjamini-Hochberg) tier
- `04f_fig_density.do`, `04f_fig_quantiles.do`, `04f_movie_read.do` - density series
  figures and movie readers

**05-08 - networks, structure, cascades**

- `05_export_edges.do` - edge lists out of Stata
- `05_build_graphs.py`, `05_bh_check.py`, `05_gate_check.py` - graph construction and
  cross-checks of the BH and gate logic
- `06a*_fig_roles*` - sender/receiver roles figures (Stata and Python versions)
- `06b_tab_eraratio.do` - era-ratio table
- `06c_infomap_weighted.py`, `06e_ari_switch.py` - Infomap communities and
  partition-stability (adjusted Rand) checks
- `07a_fig_decay.py`, `07b_runs_record.py` - persistence figures and run-length records
- `08a_fig_cascade.py`, `08b_fig_rphi.py` - cascade experiments and the R(phi) figure

**09 - dating audit and synthetic panels**

- `09a_fig_dualdating.do`, `09b_fig_tgrid.py`, `09c_fig_entryexit_bh.do` - the
  entry/exit decomposition of the density series and its timing audit
- `09_synth_gen.do`, `09_synth_gen_v2.do` - synthetic panel generators (the
  calibrated no-link panels, planted-link panels, and the era-dependent arms)
- `09_synth_calib.do` - the calibration gates
- `09_synth_batch.do`, `09_synth_sweep.do`, `09_synth_harvest.do` - batch launch,
  per-panel sweeps, and the harvest

**10-11 - the robustness grid**

- `10_sweep_grid.do`, `10_grid_batchA/B.do`, `10_sweep_overlap.do` - the grid: window
  lengths, lag orders, dummy counts
- `10_rethreshold.do`, `10_export_grid.do`, `10_harvest.do`, `10_harvest_overlap.do` -
  rethresholding and grid harvests
- `10_synth_batch*.do`, `10_synth_harvest.do` - the era-dependent synthetic arms
- `10a_fig_fcrit.do`, `10b_fig_bands.py`, `10c_fig_power.py` - bootstrap critical-value
  figures
- `11_early_hit.do` - the early-hit check on the density series

**Map figures**

- `viz_network_usmap.py`, `viz_network_windows.py`, `viz_blocs_vs_hubs.py`,
  `viz_blocs_hubs_separate.py` - the US-map network drawings used in the paper and talk

## Data

The input is the Philadelphia Fed state coincident indexes (monthly, all 50 states
plus the US index, built under one uniform model):
https://www.philadelphiafed.org/surveys-and-data/regional-economic-analysis/state-coincident-indexes

Download the historical file (`coincident-revised.xls`) and place it at
`data/raw/coincident-revised.xls` under the repository root. The analysis in the
paper uses the vintage covering January 1979 through June 2026; a later vintage will
reproduce the pipeline but revise recent values.

## Reproducing

1. Clone the repository and `cd` into its root. Every script assumes the working
   directory is the repository root (the folder that contains `code/`).
2. Put the data file in place (see "Data") and run `code/1b_making_outputs.do` to
   create the folder skeleton.
3. Stata: run the `.do` files in numeric order. The two long runs are the bootstrap
   (`04d5_boot_part01..12.do` were launched as 12 parallel Stata instances; roughly
   two days of machine time) and the synthetic batches (`09_synth_batch.do`,
   `10_synth_batch*.do`).
4. Python: `conda env create -f environment.yml`, then `conda activate statenet`,
   then run the `.py` scripts from the repository root at the points their numbering
   indicates. Note: the Python scripts build paths with Windows separators; the
   pipeline was developed and run on Windows.

## Logs

`logs/` holds the unedited Stata run records: one log per pipeline script plus the
harvest logs, the eight `04d5_boot_reps_w*.log` records (the B=999 bootstrap
windows), and the per-row grid logs (`10_sweep_grid_T60.log` etc.). They are kept
verbatim as the record of the runs reported in the paper, so the file paths inside
them show the machine the pipeline ran on. Rerunning a script writes a fresh log
into `code/`, which git ignores; the curated copies here are the reference.

## License and citation

MIT License (see LICENSE). If you use this code, please cite:

Nathan Anderson, "The Structure and Dynamics of a Directed Influence Network of the
US State Economies," ECON 495, University of Nevada, Las Vegas, 2026.

AI assistance: Anthropic's Claude and OpenAI's ChatGPT were used to assist in this
research, including assistance writing the Stata and Python code. All data work,
analysis decisions, and claims are the author's own, and every reported number was
checked against the saved logs and data files produced by the analysis code.
