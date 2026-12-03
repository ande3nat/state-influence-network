**************************************************
* 04_movie.do -- Stage 4: rolling-window maps
* REVISED after 04a/04b. Footprint = [shock start, shock end + p],
* shock window read off the 04b decay profile at threshold k:
*   k=25 (central)  -> footprint 2020m3 - 2021m1
*   k=50 (robust)   -> footprint 2020m3 - 2020m12
*   k=10 (stress)   -> footprint 2020m3 - 2022m3
* Spec from 03: p=3, B-controls (3 lags g_US), BH q=0.05 per 2,450.
**************************************************

clear all
* Run from the project root: the repository root, the folder that contains code/.
use "data/clean/states_monthly.dta", clear
unab states : AL - WY
tsset mdate

* ---- FOOTPRINT PANEL: the only 2020-handling knob ----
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

* ---- FRAME PANEL: add frames by extending these three lists ----
local labs   "wA_1985 wB_2000 wC_2012"
local starts "1985m1 2000m1 2012m1"
local ends   "1994m12 2009m12 2021m12"

forvalues i = 1/3 {

    local wlab : word `i' of `labs'
    local ws   : word `i' of `starts'
    local we   : word `i' of `ends'
    local wstart = tm(`ws')
    local wend   = tm(`we')

    quietly count if inrange(mdate, `wstart', `wend')
    local Tw = r(N)
    quietly count if inrange(mdate, `wstart', `wend') & inrange(mdate, `fp_start', `fp_end')
    local Tlost = r(N)
    local Teff = `Tw' - `Tlost'

    capture postutil clear
    postfile frame str2 src str2 dst fstat pval using "data/clean/edges_`wlab'.dta", replace

    foreach s1 of local states {
        foreach s2 of local states {
            if "`s1'" != "`s2'" {
                quietly regress g_`s2' L(1/3).g_`s2' L(1/3).g_`s1' L(1/3).g_US ///
                    `fpdum' if inrange(mdate, `wstart', `wend')
                quietly test L1.g_`s1' L2.g_`s1' L3.g_`s1'
                post frame ("`s1'") ("`s2'") (r(F)) (r(p))
            }
        }
    }
    postclose frame

    preserve
    use "data/clean/edges_`wlab'.dta", clear
    gen sig_naive = (pval < 0.05)
    sort pval
    gen rank = _n
    gen bh_bar = (rank / _N) * 0.05
    gen under_bar = (pval <= bh_bar)
    egen cutoff_rank = max(rank * under_bar)
    gen sig_bh = (rank <= cutoff_rank)
    quietly count if sig_naive
    local nnaive = r(N)
    quietly count if sig_bh
    local nbh = r(N)
    save "data/clean/edges_`wlab'_flagged.dta", replace
    restore

    display _newline "=== `wlab'  (`ws' - `we') ==="
    display "window months  = `Tw'"
    display "footprint rows = `Tlost'"
    display "effective T    = `Teff'"
    display "naive (p<.05)  = `nnaive'"
    display "BH  (q=.05)    = `nbh'"
}

* ---- Frame C diagnostic: are the footprint dummies clean? ----
* Watch the footprint SEs. Blown-up SEs mean a dummy is
* near-collinear with the lag structure, i.e. not quarantined.
regress g_OH L(1/3).g_OH L(1/3).g_MI L(1/3).g_US `fpdum' ///
    if inrange(mdate, tm(2012m1), tm(2021m12))
test L1.g_MI L2.g_MI L3.g_MI










