**************************************************
* 04b_decay.do -- month-by-month shock magnitude profile
* No threshold is committed to here. This just prints
* the actual magnitudes so k can be read off the curve.
**************************************************

clear all
* Run from the project root: the repository root, the folder that contains code/.
use "data/clean/states_monthly.dta", clear
unab states : AL - WY
tsset mdate

local series `states' US

local calm_start = tm(2012m1)
local calm_end   = tm(2019m12)

* standardize each series by its own 2012-19 sd
foreach s of local series {
    quietly summarize g_`s' if inrange(mdate, `calm_start', `calm_end')
    scalar sdcalm = r(sd)
    quietly gen z_`s' = abs(g_`s') / sdcalm
}

egen zmax = rowmax(z_*)
egen zmed = rowmedian(z_*)

foreach k in 5 10 25 50 {
    quietly gen n_gt`k' = 0
    foreach s of local series {
        quietly replace n_gt`k' = n_gt`k' + 1 if z_`s' > `k' & !missing(z_`s')
    }
}

display _newline "=== |g| in units of each series' 2012-19 sd ==="
list mdate zmax zmed n_gt50 n_gt25 n_gt10 n_gt5 ///
    if inrange(mdate, tm(2019m10), tm(2022m12)), sep(12) noobs

display _newline "=== same statistics over the calm reference period ==="
summarize zmax zmed if inrange(mdate, `calm_start', `calm_end')