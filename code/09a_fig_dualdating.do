* 09a_fig_dualdating.do -- paper figure fig:dualdating: the naive and certified
* density series with TWO datings overlaid -- NBER recessions (gray) and the
* literature/market crisis bands (light blue) -- so the reader can see which
* dating the density series actually tracks (the mid-2007 stretch is the test:
* the market dating starts 2007m8, the map stays quiet until 2008).
* Counts recomputed from the sweep rows, same construction as 04f_fig_density.do.
* NOTE: the literature/market band dates below are carried over from
* 04f_movie_read.do (dot-com 2000m3-2002m10; financial crisis 2007m8-2009m6)
* and still need their citations fixed before print. The COVID lit band
* (2020m2-2020m3) is DROPPED by ruling: it sits inside NBER's 2020m2-2020m4
* and adds nothing.
capture log close dd
log using code/09a_fig_dualdating.log, replace name(dd)

use wid pval using data/clean/sweep_edges.dta, clear
bysort wid (pval): gen long i = _n
bysort wid: gen long m = _N
gen byte ok = (pval <= 0.05 * i / m)
gen long ibh = cond(ok, i, 0)
gen byte n05 = (pval < 0.05)
collapse (sum) n05 (max) nbh = ibh, by(wid)
merge 1:1 wid using data/clean/sweep_windows.dta, nogenerate keepusing(wend)
format wend %tm

* GATES: must print 409/37, 1088/716, 396/27
foreach w in 66 246 390 {
    quietly summarize n05 if wid == `w'
    local a = r(mean)
    quietly summarize nbh if wid == `w'
    display "GATE wid `w': naive `a'  certified " r(mean)
}

* NBER months (04f_fig_density convention) and the literature/market bands
gen byte rec = inrange(wend, tm(1990m7), tm(1991m3)) | inrange(wend, tm(2001m3), tm(2001m11)) | ///
    inrange(wend, tm(2007m12), tm(2009m6)) | inrange(wend, tm(2020m2), tm(2020m4))
gen byte lit = inrange(wend, tm(2000m3), tm(2002m10)) | inrange(wend, tm(2007m8), tm(2009m6))

quietly summarize n05
local top = r(max)
gen shade_lit = cond(lit, `top', 0)
gen shade_rec = cond(rec, `top', 0)

twoway (area shade_lit wend, color(ltblue%45)) ///
       (area shade_rec wend, color(gs12%70)) ///
       (line n05 wend, lcolor(navy) lwidth(medthick)) ///
       (line nbh wend, lcolor(maroon) lwidth(medthick)) ///
    , legend(order(3 "naive count" 4 "certified count" 2 "NBER recession" 1 "literature/market crisis dating") ///
      size(medium) cols(2) ring(0) position(11)) ///
      xtitle("window end month", size(medlarge)) ytitle("edge count", size(medlarge)) ///
      xlabel(, format(%tmCY) labsize(medium)) ylabel(, labsize(medium)) ///
      graphregion(color(white))
graph export output/fig_09_dualdating.pdf, replace

log close dd
* GATES: 66 -> 409/37; 246 -> 1088/716; 390 -> 396/27 (banked anchors).
* [CHECK before print: literature/market band dates need citations and Nate's
* confirmation -- 04f_movie_read.do carries an in-line warning on these dates.]
