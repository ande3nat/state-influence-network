*****
* 10_sweep_grid.do -- Stage 10 grid: 04d_sweep.do parameterized.
* Classical camera, B-controls. One axis moved from the locked spec per run.
* Usage: do code/10_sweep_grid.do <T> <P> <fp_end e.g. 2021m1> <tag>
*   locked: T=120 P=3 fp_end=2021m1 (11 dummies)
*   grid  : T96  -> 96 3 2021m1  | T60 -> 60 3 2021m1
*           p4   -> 120 4 2021m2 | p6 -> 120 6 2021m4 | p12 -> 120 12 2021m10
*           k50  -> 120 3 2020m12 (10 dummies) | k10 -> 120 3 2021m5 (15 dummies, R8 contiguous run)
* Outputs: data/clean/sweep_edges_<tag>.dta, sweep_windows_<tag>.dta
*****
args T P FPEND TAG
clear all
set more off
* Run from the project root: the repository root, the folder that contains code/.
capture log close grid
log using code/10_sweep_grid_`TAG'.log, replace text name(grid)
display "grid row `TAG': T = `T', p = `P', footprint 2020m3-`FPEND'"
use "data/clean/states_monthly.dta", clear
unab states : AL - WY
tsset mdate

* --- footprint panel ---
local fp_start = tm(2020m3)
local fp_end   = tm(`FPEND')
local j = 0
local fpdum
forvalues t = `fp_start'/`fp_end' {
    local ++j
    quietly gen dfp`j' = (mdate == `t')
    local fpdum `fpdum' dfp`j'
}
display "footprint months dummied: `j'"

* --- sweep panel ---
local maxwin = 0
quietly summarize mdate if !missing(g_US)
local gfirst = r(min)
quietly summarize mdate
local lastm = r(max)
local w1 = `gfirst' + `P' + 1
local wN = `lastm' - `T' + 1
local nwin = `wN' - `w1' + 1
display "full sweep would be `nwin' windows"
if `maxwin' > 0 {
    local wN = `w1' + `maxwin' - 1
    local nwin = `maxwin'
    display "TIMING RUN: `nwin' windows only"
}

capture postutil clear
postfile edges int wid str2 src str2 dst float fstat double pval ///
    using "data/clean/sweep_edges_`TAG'.dta", replace
postfile wins int wid int wstart int wend int Tw int Tlost int Teff ///
    using "data/clean/sweep_windows_`TAG'.dta", replace

timer clear 1
timer on 1
local wid = 0
forvalues ws = `w1'/`wN' {
    local ++wid
    local we = `ws' + `T' - 1
    quietly count if inrange(mdate, `ws', `we')
    local Tw = r(N)
    quietly count if inrange(mdate, `ws', `we') & inrange(mdate, `fp_start', `fp_end')
    local Tlost = r(N)
    local Teff = `Tw' - `Tlost'
    post wins (`wid') (`ws') (`we') (`Tw') (`Tlost') (`Teff')

    foreach s1 of local states {
        foreach s2 of local states {
            if "`s1'" != "`s2'" {
                quietly regress g_`s2' L(1/`P').g_`s2' L(1/`P').g_`s1' L(1/`P').g_US ///
                    `fpdum' if inrange(mdate, `ws', `we')
                quietly testparm L(1/`P').g_`s1'
                post edges (`wid') ("`s1'") ("`s2'") (r(F)) (r(p))
            }
        }
    }
    if mod(`wid', 25) == 0 display " ... window `wid' of `nwin'  `c(current_time)'"
}
timer off 1
postclose edges
postclose wins
display _newline "=== elapsed ==="
timer list 1
log close grid