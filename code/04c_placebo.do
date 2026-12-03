**************************************************
* 04c_placebo.do -- power calibration for the footprint
* All four frames use the SAME window (Frame A, 1985m1-1994m12).
* Frame 1 is the undummied baseline; frames 2-4 dummy 11 months
* at different positions inside the window. Nothing happened in
* any of those months, so any drop from baseline is the pure
* cost of losing 11 rows.
*   plc99: 1993m3-1994m1  = window months 99-109  (POSITION-MATCHED
*                            to where the real footprint sits in Frame C)
*   plc39: 1988m3-1989m1  = window months 39-49
*   plc15: 1986m3-1987m1  = window months 15-25
**************************************************

clear all
* Run from the project root: the repository root, the folder that contains code/.
use "data/clean/states_monthly.dta", clear
unab states : AL - WY
tsset mdate

local wstart = tm(1985m1)
local wend   = tm(1994m12)

local labs    "wA_base wA_plc99 wA_plc39 wA_plc15"
local dstarts "none 1993m3 1988m3 1986m3"
local dends   "none 1994m1 1989m1 1987m1"

forvalues i = 1/4 {

    local wlab : word `i' of `labs'
    local ds   : word `i' of `dstarts'
    local de   : word `i' of `dends'

    * ---- build this frame's dummy set ----
    if "`ds'" == "none" {
        local thisdum ""
        local Tlost = 0
    }
    else {
        local d0 = tm(`ds')
        local d1 = tm(`de')
        local jj = 0
        local thisdum ""
        forvalues t = `d0'/`d1' {
            local ++jj
            capture drop plc`jj'
            quietly gen plc`jj' = (mdate == `t')
            local thisdum `thisdum' plc`jj'
        }
        local Tlost = `jj'
    }
    local Teff = 120 - `Tlost'

    capture postutil clear
    postfile frame str2 src str2 dst fstat pval using "data/clean/edges_`wlab'.dta", replace

    foreach s1 of local states {
        foreach s2 of local states {
            if "`s1'" != "`s2'" {
                quietly regress g_`s2' L(1/3).g_`s2' L(1/3).g_`s1' L(1/3).g_US ///
                    `thisdum' if inrange(mdate, `wstart', `wend')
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

    display _newline "=== `wlab'  (dummies: `ds' - `de') ==="
    display "rows dummied  = `Tlost'"
    display "effective T   = `Teff'"
    display "naive (p<.05) = `nnaive'"
    display "BH  (q=.05)   = `nbh'"
}