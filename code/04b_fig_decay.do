* 04b_fig_decay.do -- paper figure fig:footprint: the 2020 decay profile


clear all
* Run from the project root: the repository root, the folder that contains code/.
capture log close
log using "code/04b_fig_decay.log", replace text

use "data/clean/states_monthly.dta", clear
tsset mdate

* per-series |z| against the calm 2012m1-2019m12 mean and sd
local zlist ""
foreach v of varlist g_AL - g_US {
    quietly summarize `v' if inrange(mdate, tm(2012m1), tm(2019m12))
    gen z_`v' = abs((`v' - r(mean)) / r(sd))
    local zlist "`zlist' z_`v'"
}

egen zmax = rowmax(`zlist')
egen zmed = rowmedian(`zlist')

keep if inrange(mdate, tm(2019m10), tm(2022m12))
list mdate zmax zmed if zmax >= 25, noobs

twoway (line zmax mdate, lcolor(black)) ///
       (line zmed mdate, lcolor(gs10)), ///
    yscale(log) ylabel(2 5 10 25 50 100 400, angle(0)) ///
    yline(25, lpattern(dash)) ///
    xline(`=tm(2020m3)' `=tm(2021m1)', lpattern(dot)) ///
    legend(order(1 "max |z|" 2 "median |z|") rows(1) position(6)) ///
    xtitle("") ytitle("|z| against calm-period scale") ///
    xsize(6.5) ysize(3)

graph export "output/fig_04b_decay_profile.pdf", replace
log close