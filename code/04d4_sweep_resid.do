*****
* Alternate Sweep- Residual- removing g_Us before regressing.
* Route A: per-window residualization on L(0/3).g_US; replaces in-equation B-controls; fit window [ws-3, we]
* T=120, p=3, footprint k=25 (2020m3-2021m1)
* v2 (17 Sep 2026): footprint dummies added to the projection step (correction #8); v1 omitted them.
* Produces: data/clean/sweep_edges_resid.dta, sweep_windows_resid.dta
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

*derive the window range from teh data rather than hard-coding.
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
	using "data/clean/sweep_edges_resid.dta", replace
postfile wins int wid int wstart int wend int Tw int Tlost int Teff ///
	using "data/clean/sweep_windows_resid.dta", replace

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
	
	* --- route A surgery: per-window distributed-lag residuals ---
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















