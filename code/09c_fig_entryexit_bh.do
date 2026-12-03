* 09c_fig_entryexit_bh.do -- the certified-tier version of the entry/exit figure:
* same construction as 10_harvest_overlap.do's figure block, but plotting the
* certified (BH) entry and exit effects instead of the naive ones.
* Reads the saved decomposition record data/clean/entry_exit.dta.
capture log close eb
log using code/09c_fig_entryexit_bh.log, replace name(eb)

use data/clean/entry_exit.dta, clear
format mentry %tm

gen byte nber = inrange(mentry, tm(1990m7), tm(1991m3)) | inrange(mentry, tm(2001m3), tm(2001m11)) | ///
    inrange(mentry, tm(2007m12), tm(2009m6)) | inrange(mentry, tm(2020m2), tm(2020m4))

* GATES: must print 208 (2009m5 certified entry) and -202 (2019m1 certified exit)
quietly summarize entrybh
display "GATE max certified entry: " r(max) "  (banked 208, at 2009m5)"
quietly summarize exitbh
display "GATE min certified exit:  " r(min) "  (banked -202, at 2019m1)"

local top = r(max)
quietly summarize entrybh
local top = r(max)
quietly summarize exitbh
local bot = r(min)
gen shade = cond(nber, `top', 0)
gen shade2 = cond(nber, `bot', 0)

twoway (area shade mentry, color(gs13)) (area shade2 mentry, color(gs13)) ///
    (line entrybh mentry, lcolor(navy) lwidth(medthick)) ///
    (line exitbh mentry, lcolor(maroon) lwidth(medthick)) ///
    , legend(order(3 "entry effect (certified count)" 4 "exit effect (certified count)") ///
      size(medium) cols(1) ring(0) position(11)) ///
      xtitle("month entering the window", size(medlarge)) ///
      ytitle("change in certified edge count", size(medlarge)) ///
      xlabel(360(60)780, format(%tmCY) labsize(medium)) ylabel(, labsize(medium)) ///
      yline(0, lcolor(gs8)) ///
      title("Exact entry and exit effects, certified tier, T = 120, NBER months shaded", size(medlarge)) ///
      graphregion(color(white))
graph export output/fig_09_entry_exit_bh.pdf, replace

log close eb
