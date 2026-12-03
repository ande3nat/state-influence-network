*****
* 04d2_sweep_robust.do
* T=120, p=3, footprint k=25 (2020m3-2021m1)
* 
* Produces: data/clean/sweep_edges_robust.dta, sweep_windows_robust.dta
* Robust-inference arm (vce(robust)): heteroskedasticity grid arm
*****
clear all 
set more off
* Run from the project root: the repository root, the folder that contains code/.
use "data/clean/states_monthly.dta", clear
unab states : AL - WY
tsset mdate

* --- footprint panel ---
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

* --- sweep panel ---
local T = 120
local maxwin = 0      

*deive the window range from teh data rather than hard-coding.
quietly summarize mdate if !missing(g_US)
local gfirst = r(min)
quietly summarize mdate
local lastm = r(max)
local w1 = `gfirst' +3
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
    using "data/clean/sweep_edges_robust.dta", replace
postfile wins int wid int wstart int wend int Tw int Tlost int Teff ///
    using "data/clean/sweep_windows_robust.dta", replace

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
                quietly regress g_`s2' L(1/3).g_`s2' L(1/3).g_`s1' L(1/3).g_US ///
                    `fpdum' if inrange(mdate, `ws', `we'), vce(robust)
                quietly test L1.g_`s1' L2.g_`s1' L3.g_`s1'
                post edges (`wid') ("`s1'") ("`s2'") (r(F)) (r(p))
            }
        }
    }
	
	
	if mod(`wid', 25) == 0 display " ... window `wid' of `nwin'"
}

timer off 1
postclose edges
postclose wins

display _newline "=== elapsed ==="
timer list 1















