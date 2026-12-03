* 04f_fig_density.do -- paper figure fig:density: naive and certified counts
* per window, wend axis, NBER shading, exit-ramp lines
clear all
* Run from the project root: the repository root, the folder that contains code/.
capture log close
log using "code/04f_fig_density.log", replace text

use "data/clean/sweep_edges.dta", clear

* per-window naive count and BH q=0.05 certified count (m = pairs per window)
gen byte naive5 = (pval < 0.05)
sort wid pval
by wid: gen j = _n
by wid: gen m = _N
gen byte under = (pval <= j*0.05/m)
gen junder = j if under
collapse (sum) naive = naive5 (max) cert = junder, by(wid)
replace cert = 0 if missing(cert)

merge 1:1 wid using "data/clean/sweep_windows.dta", keepusing(wend) nogen
format wend %tm

* GATE: must print 66 -> 409/37, 246 -> 1088/716, 390 -> 396/27
list wid naive cert if inlist(wid, 66, 246, 390), noobs

* NBER recession shading on the wend axis
gen rec = 0
foreach b in "1990m7 1991m3" "2001m3 2001m11" "2007m12 2009m6" "2020m2 2020m4" {
    local s : word 1 of `b'
    local e : word 2 of `b'
    replace rec = 1200 if inrange(wend, tm(`s'), tm(`e'))
}

twoway (area rec wend, color(gs14) base(0)) ///
    (line naive wend, lcolor(black) lwidth(medthick)) ///
    (line cert wend, lcolor(black) lpattern(dash) lwidth(medthick)), ///
    xline(`=tm(1990m1)' `=tm(1991m7)' `=tm(2000m7)' `=tm(2011m3)' `=tm(2017m12)', lpattern(shortdash) lcolor(gs8)) ///
    xline(`=tm(1990m6)' `=tm(1992m10)' `=tm(2001m2)' `=tm(2011m10)' `=tm(2019m5)', lpattern(dot) lcolor(gs8)) ///
    ylabel(0(200)1200, labsize(medlarge)) xlabel(, labsize(medlarge) format(%tmCY)) ///
    ytitle("edges", size(medlarge)) xtitle("window end month", size(medlarge)) ///
    legend(order(2 "naive" 3 "certified") position(11) ring(0) size(medlarge)) ///
    xsize(6.5) ysize(3) scheme(s1mono)

graph export "output/fig_04f_density_levels.pdf", replace
log close