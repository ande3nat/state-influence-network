* 06b_tab_eraratio.do -- values for tab:eraratio: F percentiles (p50/p90/p99) at the
* calm anchor (wid 66) and the GFC anchor (wid 246), and their 246/66 ratios, on the
* in-equation (classical) and residual specifications
clear all
* Run from the project root: the repository root, the folder that contains code/.
capture log close
log using "code/06b_tab_eraratio.log", replace text

foreach spec in "" "_resid" {
    use "data/clean/sweep_edges`spec'.dta", clear
    keep if inlist(wid, 66, 246)
    collapse (p50) f50 = fstat (p90) f90 = fstat (p99) f99 = fstat, by(wid)
    sort wid
    display as text _newline "=== sweep_edges`spec' ==="
    list wid f50 f90 f99, noobs
    display "ratios 246/66:  p50 = " %5.2f f50[2]/f50[1] ///
        "   p90 = " %5.2f f90[2]/f90[1] "   p99 = " %5.2f f99[2]/f99[1]
}

* GATE: the classical ratios must reproduce {2.02, 1.75, 1.60} and the residual
* ratios {1.22, 1.21, 1.15}; the printed order tells us which percentile each
* banked number belongs to, which fixes the table's column labels.
log close
