* 10_rethreshold.do
* Stage 10 grid, certification-recipe rows on the classical skeleton (no re-sweep).
* Per window: naive (p<0.05); BH q=0.05 (locked); BH q=0.10; BY q=0.05; Storey pi0-adaptive BH q=0.05 (lambda=0.5, R1).
* Output: data/clean/grid_rethreshold.dta (wid n05 nbh05 nbh10 nby05 pi0 nst05)
clear all
* Run from the project root: the repository root, the folder that contains code/.
capture log close rt
log using code/10_rethreshold.log, replace text name(rt)

use wid pval using data/clean/sweep_edges.dta, clear
bysort wid (pval): gen long i = _n
bysort wid: gen long m = _N
* BY: BH threshold divided by the harmonic number H_m = sum_{j=1}^m 1/j
local m = 2450
local H = 0
forvalues j = 1/`m' {
    local H = `H' + 1/`j'
}
display "H_m for m = `m': " %8.4f `H'
* Storey pi0 with lambda = 0.5: share of p-values above 0.5, divided by 0.5, capped at 1
gen byte above = (pval > 0.5)
bysort wid: egen double pi0 = mean(above)
replace pi0 = min(pi0 / 0.5, 1)
gen byte n05    = (pval < 0.05)
gen byte ok05   = (pval <= 0.05 * i / m)
gen byte ok10   = (pval <= 0.10 * i / m)
gen byte okby   = (pval <= 0.05 * i / (m * `H'))
gen byte okst   = (pval <= 0.05 * i / (m * pi0))
gen long ibh05 = cond(ok05, i, 0)
gen long ibh10 = cond(ok10, i, 0)
gen long iby05 = cond(okby, i, 0)
gen long ist05 = cond(okst, i, 0)
collapse (sum) n05 (max) nbh05 = ibh05 nbh10 = ibh10 nby05 = iby05 nst05 = ist05 (mean) pi0, by(wid)
label var n05   "naive p<0.05"
label var nbh05 "BH q=0.05 (locked)"
label var nbh10 "BH q=0.10"
label var nby05 "BY q=0.05"
label var pi0   "Storey pi0, lambda=0.5"
label var nst05 "Storey-adjusted BH q=0.05"
save data/clean/grid_rethreshold.dta, replace

display _newline "=== anchors (locked: wid 66 = 409/37, wid 246 = 1088/716, wid 390 = 396/27) ==="
list wid n05 nbh05 nbh10 nby05 pi0 nst05 if inlist(wid, 66, 141, 246, 364, 390, 402), noobs sep(0)
display _newline "=== across all 444 windows: median and 5th/95th ==="
foreach v in n05 nbh05 nbh10 nby05 nst05 pi0 {
    quietly summarize `v', detail
    display "  `v' : " %8.2f r(p50) "  (" %8.2f r(p5) ", " %8.2f r(p95) ")"
}
display _newline "=== 2010s window (wid 372, ends 2019m12): pi0 against the Stage-3 estimate 0.6-0.7 ==="
list wid n05 nbh05 nst05 pi0 if wid == 372, noobs
log close rt