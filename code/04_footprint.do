*****
* 04a_footprint.do -- measuring the 2020 contamination footprint
*****
clear all
* Run from the project root: the repository root, the folder that contains code/.
use "data/clean/states_monthly.dta", clear
unab states : AL - WY
tsset mdate

* g_US is a regressor in every pair equation, so it gets scanned too
local series `states' US

* --- pre-committed parameters ---
local calm_start = tm(2012m1)
local calm_end   = tm(2019m12)
local scan_start = tm(2020m1)
local scan_end   = tm(2022m12)

capture postutil clear
postfile fp str2 st double sdcalm ///
    int(first3 last3 n3 first4 last4 n4 first5 last5 n5) ///
    using "data/clean/footprint.dta", replace

foreach s of local series {
    quietly summarize g_`s' if inrange(mdate, `calm_start', `calm_end')
    local sd = r(sd)

    foreach k in 3 4 5 {
        quietly summarize mdate if inrange(mdate, `scan_start', `scan_end') ///
            & !missing(g_`s') & abs(g_`s') > `k'*`sd'
        if r(N) == 0 {
            local f`k' = .
            local l`k' = .
            local n`k' = 0
        }
        else {
            local f`k' = r(min)
            local l`k' = r(max)
            local n`k' = r(N)
        }
    }
    post fp ("`s'") (`sd') (`f3') (`l3') (`n3') ///
                    (`f4') (`l4') (`n4') ///
                    (`f5') (`l5') (`n5')
}
postclose fp

use "data/clean/footprint.dta", clear
format first3 last3 first4 last4 first5 last5 %tm
gsort -last4
list st sdcalm first4 last4 n4 last3 last5, sep(10)

* the footprint end, m*, is the max over series
summarize last3 last4 last5