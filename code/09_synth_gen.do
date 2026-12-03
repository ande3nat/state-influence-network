* 09_synth_gen.do
* Stage 9: one synthetic panel in the states_monthly layout.
* DGP (rulings R1-R5, amendment #1, 18 Sep 2026):
*   f_t = mu_t + x_t,  mu_t = mu_r in NBER months else mu_c,  x_t = rho_f x_{t-1} + sig_t u_t,
*   sig_t = kappa*sigma_c in NBER months else sigma_c
*   e_st = rho_s e_{s,t-1} + tau_s v_st (independent across states)
*   g_st = lambda_s f_t + e_st ;  planted arm: g_dst += beta * g_src(t-1) on 100 random pairs
*   g_US = mean over states ;  levels = 100*exp(cumsum(g/100))
* Seeds: zero arm 20260918+R ; planted arm 20261918+R
* Usage: do code/09_synth_gen.do <R> <zero|planted>
args R ARM
clear all
* Run from the project root: the repository root, the folder that contains code/.
capture log close gen
log using code/09_synth_gen_`ARM'_`R'.log, replace text name(gen)
if "`ARM'" == "zero" set seed `=20260918 + `R''
else set seed `=20261918 + `R''

* --- frozen inputs ---
use data/synth/calib_factor.dta, clear
foreach v in rho_f mu_c mu_r sigma_c kappa beta v_ratio_real beta_pc {
    local `v' = `v'[1]
}
use data/synth/calib_states.dta, clear
local N = _N
local states
forvalues i = 1/`N' {
    local s = state[`i']
    local states `states' `s'
    local lam_`s' = lambda[`i']
    local rho_`s' = rho_s[`i']
    local tau_`s' = tau_s[`i']
}

* --- calendar and regime ---
clear
set obs 567
gen float mdate = tm(1979m4) + _n - 1
format mdate %tm
tsset mdate
gen byte nber = 0
replace nber = 1 if inrange(mdate, tm(1980m1), tm(1980m7))
replace nber = 1 if inrange(mdate, tm(1981m7), tm(1982m11))
replace nber = 1 if inrange(mdate, tm(1990m7), tm(1991m3))
replace nber = 1 if inrange(mdate, tm(2001m3), tm(2001m11))
replace nber = 1 if inrange(mdate, tm(2007m12), tm(2009m6))
replace nber = 1 if inrange(mdate, tm(2020m2), tm(2020m4))

* --- national factor ---
gen double sig = cond(nber, `kappa' * `sigma_c', `sigma_c')
gen double x = `sigma_c' / sqrt(1 - `rho_f'^2) * rnormal() in 1
replace x = `rho_f' * x[_n-1] + sig * rnormal() in 2/L
gen double f = cond(nber, `mu_r', `mu_c') + x

* --- states ---
foreach s of local states {
    gen double e_`s' = `tau_`s'' / sqrt(1 - `rho_`s''^2) * rnormal() in 1
    replace e_`s' = `rho_`s'' * e_`s'[_n-1] + `tau_`s'' * rnormal() in 2/L
    gen double base_`s' = `lam_`s'' * f + e_`s'
    gen float g_`s' = base_`s'
}

* --- planted links (positive control) ---
if "`ARM'" == "planted" {
    local npl = 0
    local pairs
    while `npl' < 100 {
        local i = runiformint(1, `N')
        local j = runiformint(1, `N')
        local a : word `i' of `states'
        local b : word `j' of `states'
        if "`a'" != "`b'" & !`: list posof "`a'_`b'" in pairs' {
            local pairs `pairs' `a'_`b'
            local ++npl
            quietly replace g_`b' = g_`b' + `beta_pc' * base_`a'[_n-1] in 2/L
        }
    }
    display "planted pairs: `npl'"
    preserve
    clear
    set obs 100
    gen str2 src = ""
    gen str2 dst = ""
    local k = 0
    foreach p of local pairs {
        local ++k
        quietly replace src = substr("`p'", 1, 2) in `k'
        quietly replace dst = substr("`p'", 4, 2) in `k'
    }
    save data/synth/planted_`R'.dta, replace
    restore
}

* --- national aggregate and levels ---
egen float g_US = rowmean(g_*)
foreach s of local states {
    gen double c_ = sum(g_`s' / 100)
    gen double `s' = 100 * exp(c_)
    drop c_
}
gen double c_ = sum(g_US / 100)
gen double US = 100 * exp(c_)
drop c_
* growth undefined in the first month, as in the real file
foreach s of local states {
    replace g_`s' = . in 1
}
replace g_US = . in 1

* --- gates (amendment #2, 18 Sep): mean R2 and var(g_US); PC1 share reported only ---
gen byte fp = inrange(mdate, tm(2020m3), tm(2021m1))
local gvars
foreach s of local states {
    local gvars `gvars' g_`s'
}
quietly pca `gvars' if !fp & !missing(g_US)
matrix Ev = e(Ev)
local pc1share = 100 * Ev[1,1] / `N'
local sumr2 = 0
foreach s of local states {
    quietly regress g_`s' g_US if !fp
    local sumr2 = `sumr2' + e(r2)
}
local meanr2 = `sumr2' / `N'
quietly summarize g_US if !fp & !missing(g_US)
local vus = r(Var)
local ws66  = tm(1979m8) + 66 - 1
local ws246 = tm(1979m8) + 246 - 1
quietly summarize g_US if inrange(mdate, `ws66', `ws66'+119)
local v66 = r(Var)
quietly summarize g_US if inrange(mdate, `ws246', `ws246'+119)
local v246 = r(Var)
display "GATE panel `R' (`ARM'): mean R2 = " %5.3f `meanr2' " (real 0.431; accept 0.381-0.481)   var(g_US) = " %7.5f `vus' " (real 0.03103; accept 0.0233-0.0388)"
display "      reported: PC1 share = " %5.1f `pc1share' "% (real 57.6; not gated)   var ratio 246/66 = " %5.3f `v246'/`v66' " (real " %5.3f `v_ratio_real' ")"

* --- write in the real layout ---
drop nber sig x f e_* base_* fp
order `states' US mdate g_AL-g_WY g_US
compress
describe, short
save data/synth/panel_`ARM'_`R'.dta, replace
log close gen