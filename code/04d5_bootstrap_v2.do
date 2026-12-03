*****
* 04d5_bootstrap_v2.do
* Dependent wild bootstrap (block length 6) of the pair test under the null model,
* on the registered window subset. One output file PER WINDOW:
*   data/clean/boot_edges_w<wid>.dta  (wid src dst fstat p_boot f95)
*   f95 = 95th percentile of the null-model bootstrap F for that pair.
* Sign patterns are drawn once per window and shared across pairs (common random numbers).
* Registered Stage 7, correction #6 (dependent wild after Breusch-Godfrey 8/36).
* v2: per-window seed 20260914+wid; one tempname outside the loops (v1 leaked one
*     matrix per pair, slowing each source); WIDS and run tag passed as arguments;
*     per-source timestamps logged. wid 66 came from 04d5_bootstrap.do.
* Usage: do code/04d5_bootstrap_v2.do "<wids>" <tag>
*****
args WIDS TAG
clear all
set more off
* Run from the project root: the repository root, the folder that contains code/.
capture log close bootlog
log using "code/04d5_boot_run`TAG'.log", replace text name(bootlog)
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
local B = 99
local BLOCK = 6
timer clear 1
timer on 1
gen double yfake = .
gen double fit = .
gen double res = .
gen int blk = .
tempname Fs
foreach w of local WIDS {
    set seed `=20260914 + `w''
    local ws = tm(1979m8) + `w' - 1
    local we = `ws' + 119
    quietly replace blk = floor((mdate - `ws') / `BLOCK') if inrange(mdate, `ws', `we')
    * --- sign patterns for this window: one per replication, shared across pairs ---
    capture drop sgn*
    forvalues b = 1/`B' {
        quietly gen byte sgn`b' = .
        forvalues k = 0/19 {
            local s = cond(runiform() < 0.5, -1, 1)
            quietly replace sgn`b' = `s' if blk == `k'
        }
    }
    * --- this window's own output file ---
    capture postutil clear
    postfile boot int wid str2 src str2 dst float fstat double p_boot float f95 using "data/clean/boot_edges_w`w'.dta", replace
    foreach s1 of local states {
        foreach s2 of local states {
            if "`s1'" != "`s2'" {
                * observed F (full model)
                quietly regress g_`s2' L(1/3).g_`s2' L(1/3).g_`s1' L(1/3).g_US `fpdum' if inrange(mdate, `ws', `we')
                quietly test L1.g_`s1' L2.g_`s1' L3.g_`s1'
                local Fobs = r(F)
                * null model: fitted values and residuals
                quietly regress g_`s2' L(1/3).g_`s2' L(1/3).g_US `fpdum' if inrange(mdate, `ws', `we')
                quietly replace fit = .
                quietly replace res = .
                quietly predict double fit_ if e(sample), xb
                quietly predict double res_ if e(sample), resid
                quietly replace fit = fit_
                quietly replace res = res_
                drop fit_ res_
                * B replications
                local nge = 0
                matrix `Fs' = J(`B', 1, .)
                forvalues b = 1/`B' {
                    quietly replace yfake = fit + sgn`b' * res if inrange(mdate, `ws', `we')
                    quietly regress yfake L(1/3).g_`s2' L(1/3).g_`s1' L(1/3).g_US `fpdum' if inrange(mdate, `ws', `we')
                    quietly test L1.g_`s1' L2.g_`s1' L3.g_`s1'
                    matrix `Fs'[`b', 1] = r(F)
                    if r(F) >= `Fobs' local ++nge
                }
                mata: F = sort(st_matrix("`Fs'"), 1); st_local("f95", strofreal(F[ceil(0.95 * rows(F)), 1]))
                local f95 = `f95'
                post boot (`w') ("`s1'") ("`s2'") (`Fobs') ((`nge' + 1) / (`B' + 1)) (`f95')
            }
        }
        display " ... wid `w' source `s1' done  `c(current_time)'"
    }
    postclose boot
    display "=== wid `w' saved to boot_edges_w`w'.dta ==="
}
timer off 1
display _newline "=== elapsed ==="
timer list 1
log close bootlog
