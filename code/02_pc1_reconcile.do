* 02_pc1_reconcile.do -- which basis gives 63.8% (Stage 2) and which gives 57.6% (Stage 9)?
* Sixteen bases (correlation/covariance x 50 states/51 series x four samples), then two narrower 2020 exclusions.
clear all
* Run from the project root: the repository root, the folder that contains code/.
capture log close pr
log using code/02_pc1_reconcile.log, replace text name(pr)
use data/clean/states_monthly.dta, clear
unab states : AL - WY
local g50
foreach s of local states {
    local g50 `g50' g_`s'
}
gen byte fp = inrange(mdate, tm(2020m3), tm(2021m1))
gen byte y2020 = (year(dofm(mdate)) == 2020)
foreach basis in "correlation" "covariance" {
    foreach vars in "50 states" "51 series" {
        local vl = cond("`vars'" == "50 states", "`g50'", "`g50' g_US")
        foreach samp in "all" "ex-footprint" "ex-2020" "1979-2019" {
            local cond = cond("`samp'" == "all", "1", cond("`samp'" == "ex-footprint", "!fp", cond("`samp'" == "ex-2020", "!y2020", "year(dofm(mdate)) <= 2019")))
            local opt = cond("`basis'" == "covariance", "covariance", "")
            quietly pca `vl' if `cond' & !missing(g_US), `opt'
            matrix Ev = e(Ev)
            display "`basis'  `vars'  `samp'  : PC1 share = " %5.1f 100 * Ev[1,1] / e(trace) "%   (obs " e(N) ")"
        }
    }
}
* --- narrower 2020 exclusions, correlation basis, 50 states ---
quietly pca `g50' if mdate != tm(2020m4) & !missing(g_US)
matrix Ev = e(Ev)
display "correlation  50 states  ex 2020m4 only : PC1 share = " %5.1f 100 * Ev[1,1] / e(trace) "%   (obs " e(N) ")"
quietly pca `g50' if !inrange(mdate, tm(2020m3), tm(2020m6)) & !missing(g_US)
matrix Ev = e(Ev)
display "correlation  50 states  ex 2020m3-m6   : PC1 share = " %5.1f 100 * Ev[1,1] / e(trace) "%   (obs " e(N) ")"
quietly pca `g50' if !inrange(mdate, tm(2020m3), tm(2020m5)) & !missing(g_US)
matrix Ev = e(Ev)
display "correlation  50 states  ex 2020m3-m5   : PC1 share = " %5.1f 100 * Ev[1,1] / e(trace) "%   (obs " e(N) ")"
log close pr
