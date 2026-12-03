* 04f_fig_quantiles.do -- paper figure fig:quantiles: p50/p90/p99 of the
* per-window F distribution, log scale
clear all
* Run from the project root: the repository root, the folder that contains code/.
capture log close
log using "code/04f_fig_quantiles.log", replace text

use "data/clean/sweep_edges.dta", clear
collapse (p50) f50 = fstat (p90) f90 = fstat (p99) f99 = fstat, by(wid)
merge 1:1 wid using "data/clean/sweep_windows.dta", keepusing(wend) nogen
format wend %tm

* GATE: GFC-era lift should read ~1.9-2.0x at all three quantiles vs calm
list wid f50 f90 f99 if inlist(wid, 66, 246), noobs

twoway (line f50 wend, lcolor(black) lwidth(medthick)) ///
    (line f90 wend, lcolor(black) lpattern(dash) lwidth(medthick)) ///
    (line f99 wend, lcolor(black) lpattern(shortdash_dot) lwidth(medthick)), ///
    yscale(log) ylabel(0.5 1 2 5 10 20, labsize(medlarge)) ///
    xlabel(, labsize(medlarge) format(%tmCY)) ///
    ytitle("F statistic", size(medlarge)) xtitle("window end month", size(medlarge)) ///
    legend(order(1 "median" 2 "90th percentile" 3 "99th percentile") position(11) ring(0) size(medlarge)) ///
    xsize(6.5) ysize(3) scheme(s1mono)

graph export "output/fig_04f_quantiles_log.pdf", replace
log close

