* 11_early_hit.do -- Tier 2, R4: data-defined GFC early-hit states
* entry month = first month in 2007m6-2008m12 with two consecutive months of g below -1 calm sd (2012-19)
clear all
* Run from the project root: the repository root, the folder that contains code/.
capture log close eh
log using code/11_early_hit.log, replace text name(eh)
use data/clean/states_monthly.dta, clear
unab states : AL - WY
tsset mdate
local calm_start = tm(2012m1)
local calm_end   = tm(2019m12)
local scan_start = tm(2007m6)
local scan_end   = tm(2008m12)
capture postutil clear
postfile eh str2 state double sdcalm int entry using data/clean/early_hit.dta, replace
foreach s of local states {
    quietly summarize g_`s' if inrange(mdate, `calm_start', `calm_end')
    local sd = r(sd)
    quietly gen byte low_ = (g_`s' < -1 * `sd')
    quietly gen byte hit_ = low_ & L.low_
    quietly summarize mdate if inrange(mdate, `scan_start', `scan_end') & hit_
    local e = cond(r(N) == 0, ., r(min) - 1)
    post eh ("`s'") (`sd') (`e')
    drop low_ hit_
}
postclose eh
use data/clean/early_hit.dta, clear
format entry %tm
sort entry state
gen rank = _n if !missing(entry)
list rank state entry sdcalm, noobs sep(5)
count if missing(entry)
display "seed s=3: " state[1] " " state[2] " " state[3]
display "seed s=5: " state[1] " " state[2] " " state[3] " " state[4] " " state[5]
display "seed s=10: " state[1] " " state[2] " " state[3] " " state[4] " " state[5] " " state[6] " " state[7] " " state[8] " " state[9] " " state[10]
save data/clean/early_hit.dta, replace
export delimited using output/11_early_hit.csv, replace
log close eh