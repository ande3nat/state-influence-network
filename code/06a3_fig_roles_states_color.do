* 06a3_fig_roles_states_color.do -- per-state roles figure, color: individual state series instead of
* group means. Panel (a) certified out-degree of each GFC-decade sender (CA OR KY OH TN MD);
* panel (b) certified in-degree of each GFC-decade receiver (VA MT NE KS SD OK).
* 06a_fig_roles.do (group means) stays the default; keep whichever reads better.
clear all
* Run from the project root: the repository root, the folder that contains code/.
capture log close
log using "code/06a3_fig_roles_states_color.log", replace text

use "data/clean/sweep_edges.dta", clear

* per-edge BH q=0.05 certified flag (same construction as 06a)
sort wid pval
by wid: gen j = _n
by wid: gen m = _N
gen byte under = (pval <= j*0.05/m)
gen junder = j if under
by wid: egen jstar = max(junder)
replace jstar = 0 if missing(jstar)
gen byte cert = (j <= jstar)
drop j m under junder jstar

* GATE 1: certified totals must print 66 -> 37, 246 -> 716, 390 -> 27
preserve
collapse (sum) cert, by(wid)
list wid cert if inlist(wid, 66, 246, 390), noobs
restore

* ---- senders: out-degree per (window, source state); all 50 states appear as src in
* every window, so the collapse gives a complete panel with true zeros ----
preserve
collapse (sum) outdeg = cert, by(wid src)
keep if inlist(src, "CA", "OR", "KY", "OH", "TN", "MD")

* GATE 2a: per-sender out-degrees at the GFC anchor
list src outdeg if wid == 246, noobs

reshape wide outdeg, i(wid) j(src) string
tempfile snd
save `snd'
restore

* ---- receivers: in-degree per (window, destination state) ----
collapse (sum) indeg = cert, by(wid dst)
keep if inlist(dst, "VA", "MT", "NE", "KS", "SD", "OK")

* GATE 2b: per-receiver in-degrees at the GFC anchor
list dst indeg if wid == 246, noobs

reshape wide indeg, i(wid) j(dst) string
merge 1:1 wid using `snd', nogen
merge 1:1 wid using "data/clean/sweep_windows.dta", keepusing(wend) nogen
format wend %tm

* NBER recession shading, height from the data (shared across panels)
local ymax = 0
foreach v of varlist outdeg* indeg* {
    quietly summarize `v'
    local ymax = max(`ymax', r(max))
}
local ytop = ceil(`ymax'/5)*5
gen rec = 0
foreach b in "1990m7 1991m3" "2001m3 2001m11" "2007m12 2009m6" "2020m2 2020m4" {
    local s : word 1 of `b'
    local e : word 2 of `b'
    replace rec = `ytop' if inrange(wend, tm(`s'), tm(`e'))
}

* panel (a): senders -- three black and three gray patterns so six lines stay tellable
twoway (area rec wend, color(gs14) base(0)) ///
    (line outdegCA wend, lcolor(navy)     lpattern(solid) lwidth(medthick)) ///
    (line outdegOR wend, lcolor(maroon)   lpattern(solid) lwidth(medthick)) ///
    (line outdegKY wend, lcolor(forest_green) lpattern(solid) lwidth(medthick)) ///
    (line outdegOH wend, lcolor(dkorange) lpattern(shortdash) lwidth(medthick)) ///
    (line outdegTN wend, lcolor(purple)   lpattern(shortdash) lwidth(medthick)) ///
    (line outdegMD wend, lcolor(dkgreen)  lpattern(shortdash) lwidth(medthick)), ///
    ylabel(0(10)`ytop', labsize(large)) xlabel(, labsize(large) format(%tmCY)) ///
    ytitle("certified out-edges", size(large)) xtitle("") ///
    title("(a) senders", size(large) position(11) ring(0)) ///
    legend(order(2 "CA" 3 "OR" 4 "KY" 5 "OH" 6 "TN" 7 "MD") ///
        position(11) ring(0) cols(3) size(large) region(lstyle(none))) ///
    name(ga, replace) scheme(s1mono)

* panel (b): receivers
twoway (area rec wend, color(gs14) base(0)) ///
    (line indegVA wend, lcolor(navy)     lpattern(solid) lwidth(medthick)) ///
    (line indegMT wend, lcolor(maroon)   lpattern(solid) lwidth(medthick)) ///
    (line indegNE wend, lcolor(forest_green) lpattern(solid) lwidth(medthick)) ///
    (line indegKS wend, lcolor(dkorange) lpattern(shortdash) lwidth(medthick)) ///
    (line indegSD wend, lcolor(purple)   lpattern(shortdash) lwidth(medthick)) ///
    (line indegOK wend, lcolor(dkgreen)  lpattern(shortdash) lwidth(medthick)), ///
    ylabel(0(10)`ytop', labsize(large)) xlabel(, labsize(large) format(%tmCY)) ///
    ytitle("certified in-edges", size(large)) xtitle("window end month", size(large)) ///
    title("(b) receivers", size(large) position(11) ring(0)) ///
    legend(order(2 "VA" 3 "MT" 4 "NE" 5 "KS" 6 "SD" 7 "OK") ///
        position(11) ring(0) cols(3) size(large) region(lstyle(none))) ///
    name(gb, replace) scheme(s1mono)

graph combine ga gb, cols(1) xsize(6.5) ysize(7) imargin(small) iscale(*1.05) scheme(s1mono)
graph export "output/fig_06_roles_states_color.pdf", replace
log close
