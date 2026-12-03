* 09_synth_sweep.do
* Stage 9: the registered pair equation on one synthetic panel, two cameras, chosen windows.
*   camera "cl"    = B-controls (3 lags of g_US in the equation), classical pricing  [04d_sweep]
*   camera "resid" = Route A v2 (residualize on L(0/3).g_US with footprint dummies, then test) [04d4_sweep_resid v2]
* Output: data/synth/sedges_<arm>_<R>.dta (wid src dst camera fstat pval)
* Usage: do code/09_synth_sweep.do <zero|planted> <R> ["<wids>"]   (wids default "66 246")
args ARM R WIDS
if "`WIDS'" == "" local WIDS 66 246
clear all
set more off
* Run from the project root: the repository root, the folder that contains code/.
capture log close ssw
log using code/09_synth_sweep_`ARM'_`R'.log, replace text name(ssw)
use "data/synth/panel_`ARM'_`R'.dta", clear
unab states : AL - WY
tsset mdate

* --- footprint panel (inert on synthetic data; kept so the code is the pipeline's) ---
local fp_start = tm(2020m3)
local fp_end   = tm(2021m1)
local j = 0
local fpdum
forvalues t = `fp_start'/`fp_end' {
    local ++j
    quietly gen dfp`j' = (mdate == `t')
    local fpdum `fpdum' dfp`j'
}
display "footprint months dummied: `j'"
local T = 120

capture postutil clear
postfile edges int wid str2 src str2 dst str5 camera float fstat double pval ///
    using "data/synth/sedges_`ARM'_`R'.dta", replace
timer clear 1
timer on 1

foreach wid of local WIDS {
    local ws = tm(1979m8) + `wid' - 1
    local we = `ws' + `T' - 1

    * --- camera cl: B-controls ---
    foreach s1 of local states {
        foreach s2 of local states {
            if "`s1'" != "`s2'" {
                quietly regress g_`s2' L(1/3).g_`s2' L(1/3).g_`s1' L(1/3).g_US ///
                    `fpdum' if inrange(mdate, `ws', `we')
                quietly test L1.g_`s1' L2.g_`s1' L3.g_`s1'
                post edges (`wid') ("`s1'") ("`s2'") ("cl") (r(F)) (r(p))
            }
        }
    }
    display " ... wid `wid' cl done  `c(current_time)'"

    * --- camera resid: Route A v2 ---
    capture drop r_*
    foreach s of local states {
        quietly regress g_`s' L(0/3).g_US `fpdum' if inrange(mdate, `ws'-3, `we')
        quietly predict double r_`s' if inrange(mdate, `ws'-3, `we'), resid
    }
    foreach s1 of local states {
        foreach s2 of local states {
            if "`s1'" != "`s2'" {
                quietly regress r_`s2' L(1/3).r_`s2' L(1/3).r_`s1' ///
                    `fpdum' if inrange(mdate, `ws', `we')
                quietly test L1.r_`s1' L2.r_`s1' L3.r_`s1'
                post edges (`wid') ("`s1'") ("`s2'") ("resid") (r(F)) (r(p))
            }
        }
    }
    display " ... wid `wid' resid done  `c(current_time)'"
}

timer off 1
postclose edges
display _newline "=== elapsed ==="
timer list 1
use "data/synth/sedges_`ARM'_`R'.dta", clear
count
log close ssw