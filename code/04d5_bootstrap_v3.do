*****
* 04d5_bootstrap_v3.do
* Dependent wild bootstrap (block length 6) of the pair test under the null model,
* ONE window, ALL replicate F statistics saved. One row per pair per replicate:
*   data/clean/boot_reps_w<wid>.dta  (wid src dst rep fobs fboot)
* Purpose: 1%-level calibration of the backbone (f99 vs classical 1% critical value)
* and the matched-object denominator, which 04d5_bootstrap_v2.do (p_boot, f95 only) cannot give.
* Same per-window seed rule as v2 (20260914 + wid); same sign-pattern construction.
* Usage: do code/04d5_bootstrap_v3.do <wid> <B>
*****
args WID B
clear all
set more off
* Run from the project root: the repository root, the folder that contains code/.
capture log close bootlog3
log using "code/04d5_boot_reps_w`WID'.log", replace text name(bootlog3)
use "data/clean/states_monthly.dta", clear
unab states : AL - WY
tsset mdate
local fp_start = tm(2020m3)
local fp_end   = tm(2021m1)
local j = 0
local fpdum
forvalues t = `fp_start'/`fp_end' {
    local ++j
    quietly gen dfp`j' = (mdate == `t')
    local fpdum `fpdum' dfp`j'
}
local BLOCK = 6
timer clear 1
timer on 1
gen double yfake = .
gen double fit = .
gen double res = .
gen int blk = .
set seed `=20260914 + `WID''
local ws = tm(1979m8) + `WID' - 1
local we = `ws' + 119
quietly replace blk = floor((mdate - `ws') / `BLOCK') if inrange(mdate, `ws', `we')
* --- sign patterns: one per replication, shared across pairs ---
forvalues b = 1/`B' {
    quietly gen byte sgn`b' = .
    forvalues k = 0/19 {
        local s = cond(runiform() < 0.5, -1, 1)
        quietly replace sgn`b' = `s' if blk == `k'
    }
}
* --- output: one row per pair per replicate ---
capture postutil clear
postfile reps int wid str2 src str2 dst int rep float fobs float fboot using "data/clean/boot_reps_w`WID'.dta", replace
foreach s1 of local states {
    foreach s2 of local states {
        if "`s1'" != "`s2'" {
            quietly regress g_`s2' L(1/3).g_`s2' L(1/3).g_`s1' L(1/3).g_US `fpdum' if inrange(mdate, `ws', `we')
            quietly test L1.g_`s1' L2.g_`s1' L3.g_`s1'
            local Fobs = r(F)
            quietly regress g_`s2' L(1/3).g_`s2' L(1/3).g_US `fpdum' if inrange(mdate, `ws', `we')
            quietly replace fit = .
            quietly replace res = .
            quietly predict double fit_ if e(sample), xb
            quietly predict double res_ if e(sample), resid
            quietly replace fit = fit_
            quietly replace res = res_
            drop fit_ res_
            forvalues b = 1/`B' {
                quietly replace yfake = fit + sgn`b' * res if inrange(mdate, `ws', `we')
                quietly regress yfake L(1/3).g_`s2' L(1/3).g_`s1' L(1/3).g_US `fpdum' if inrange(mdate, `ws', `we')
                quietly test L1.g_`s1' L2.g_`s1' L3.g_`s1'
                post reps (`WID') ("`s1'") ("`s2'") (`b') (`Fobs') (r(F))
            }
        }
    }
    display " ... wid `WID' source `s1' done  `c(current_time)'"
}
postclose reps
display "=== wid `WID' saved to boot_reps_w`WID'.dta ==="
timer off 1
display _newline "=== elapsed ==="
timer list 1
log close bootlog3
