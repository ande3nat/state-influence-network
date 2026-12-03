* 06a_fig_roles.do -- paper figure fig:roles: certified out-degree of the GFC-decade
* senders (CA OR KY OH TN MD) and certified in-degree of the GFC-decade receivers
* (VA MT NE KS SD OK), group means per member state, all-state mean for reference
clear all
* Run from the project root: the repository root, the folder that contains code/.
capture log close
log using "code/06a_fig_roles.log", replace text

use "data/clean/sweep_edges.dta", clear

* per-edge BH q=0.05 certified flag (same construction as 04f, per edge not per count)
sort wid pval
by wid: gen j = _n
by wid: gen m = _N
gen byte under = (pval <= j*0.05/m)
gen junder = j if under
by wid: egen jstar = max(junder)
replace jstar = 0 if missing(jstar)
gen byte cert = (j <= jstar)
drop j m under junder jstar

* group flags and per-window sums (zero-edge windows stay in as zeros)
gen byte cs = cert * inlist(src, "CA", "OR", "KY", "OH", "TN", "MD")
gen byte cr = cert * inlist(dst, "VA", "MT", "NE", "KS", "SD", "OK")
collapse (sum) total = cert cs cr, by(wid)

* GATE 1: certified totals must print 66 -> 37, 246 -> 716, 390 -> 27
list wid total if inlist(wid, 66, 246, 390), noobs

gen s_mean   = cs / 6
gen r_mean   = cr / 6
gen all_mean = total / 50

* GATE 2: group means at the GFC anchor (eyeball: senders and receivers well above all-state mean)
list wid s_mean r_mean all_mean if wid == 246, noobs

merge 1:1 wid using "data/clean/sweep_windows.dta", keepusing(wend) nogen
format wend %tm

* NBER recession shading, height set from the data
quietly summarize s_mean
local ymax = r(max)
quietly summarize r_mean
local ymax = max(`ymax', r(max))
local ytop = ceil(`ymax'/5)*5
gen rec = 0
foreach b in "1990m7 1991m3" "2001m3 2001m11" "2007m12 2009m6" "2020m2 2020m4" {
    local s : word 1 of `b'
    local e : word 2 of `b'
    replace rec = `ytop' if inrange(wend, tm(`s'), tm(`e'))
}

twoway (area rec wend, color(gs14) base(0)) ///
    (line s_mean wend, lcolor(black) lwidth(medthick)) ///
    (line r_mean wend, lcolor(black) lpattern(dash) lwidth(medthick)) ///
    (line all_mean wend, lcolor(gs8) lpattern(dot) lwidth(medthick)), ///
    ylabel(0(5)`ytop', labsize(medlarge)) xlabel(, labsize(medlarge) format(%tmCY)) ///
    ytitle("certified edges per state", size(medlarge)) xtitle("window end month", size(medlarge)) ///
    legend(order(2 "senders (out-degree)" 3 "receivers (in-degree)" 4 "all states") ///
        position(11) ring(0) cols(1) size(medlarge)) ///
    xsize(6.5) ysize(3.5) scheme(s1mono)

graph export "output/fig_06_roles.pdf", replace
log close
