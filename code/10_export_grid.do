* 10_export_grid.do -- CSV exports of the grid rows for the Python hub and hysteresis cells


clear all
* Run from the project root: the repository root, the folder that contains code/.
foreach tag in T96 T60 p4 p6 p12 k50 k10 {
    use data/clean/sweep_edges_`tag'.dta, clear
    export delimited using output/10_sweep_edges_`tag'.csv, replace
    use data/clean/sweep_windows_`tag'.dta, clear
    export delimited using output/10_sweep_windows_`tag'.csv, replace
    display "exported `tag'"
}