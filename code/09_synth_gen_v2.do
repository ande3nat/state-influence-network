* 09_synth_gen_v2.do
* Stage 9 generator extended for the Stage-10 era-dependent arms (R7). v1 arms unchanged.
* Arms: zero | planted | a (crisis-strengthened links: beta_t = beta_pc*(1 + DELTA*nber), DELTA = 2)
*       | b (staggered loadings: g_s = lambda_s * f_{t-k_s} + e_s, k_s in {0,1,2}, seeded permutation 17/17/16)
*       | c (regional factor: 4 Census regions, AR(1) with rho_f, calm sd RSD*sigma_c = 0.5*sigma_c, crisis multiplier RKAP = 3)
*       | d (era-dependent link COUNT: 100 links at beta_pc in every month + NEXTRA = 200 distinct links at beta_pc in NBER months only)
* Base DGP (rulings R1-R5, amendments #1-#2):
*   f_t = mu_t + x_t,  mu_t = mu_r in NBER months else mu_c,  x_t = rho_f x_{t-1} + sig_t u_t
*   e_st = rho_s e_{s,t-1} + tau_s v_st ;  g_st = lambda_s f_t + e_st ;  g_US = mean over states
* Gates (zero-link base): mean R2 in 0.381-0.481; var(g_US) in 0.0233-0.0388; PC1 reported. Arms report, not gated.
* Seeds: zero 20260918+R ; planted 20261918+R ; a 20262918+1000*delta+R ; b 20263918+R ; c 20264918+R ; d 20265918+R
* Usage: do code/09_synth_gen_v2.do <R> <zero|planted|a|b|c|d> [DELTA for arm a (default 2) | NEXTRA for arm d (default 200); files then tagged a<DELTA> / d<NEXTRA>]
args R ARM DELTA_ARG
clear all
* Run from the project root: the repository root, the folder that contains code/.
capture log close gen
log using code/09_synth_gen_`ARM'`DELTA_ARG'_`R'.log, replace text name(gen)
local DELTA = 2
if "`DELTA_ARG'" != "" local DELTA = `DELTA_ARG'
local RSD   = 0.5
local RKAP  = 3
if "`ARM'" == "zero"    set seed `=20260918 + `R''
if "`ARM'" == "planted" set seed `=20261918 + `R''
if "`ARM'" == "a"       set seed `=20262918 + 1000 * `DELTA' + `R''
if "`ARM'" == "b"       set seed `=20263918 + `R''
if "`ARM'" == "c"       set seed `=20264918 + `R''
if "`ARM'" == "d"       set seed `=20265918 + cond("`DELTA_ARG'" == "", 0, 10 * real("`DELTA_ARG'")) + `R''
local NEXTRA = 200
if "`ARM'" == "d" & "`DELTA_ARG'" != "" local NEXTRA = `DELTA_ARG'

* --- frozen inputs ---
use data/synth/calib_factor.dta, clear
foreach v in rho_f mu_c mu_r sigma_c kappa beta v_ratio_real beta_pc {
    local `v' = `v'[1]
}
* arms a and d use the amendment-#3 strength 0.50 regardless of the frozen beta_pc value
if "`ARM'" == "a" | "`ARM'" == "d" local beta_pc = 0.50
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

* --- arm b: loading delays k_s, seeded random permutation, 17 / 17 / 16 ---
foreach s of local states {
    local k_`s' = 0
}
if "`ARM'" == "b" {
    preserve
    clear
    set obs `N'
    gen double u = runiform()
    gen long ord = _n
    sort u
    gen byte k = cond(_n <= 17, 0, cond(_n <= 34, 1, 2))
    sort ord
    forvalues i = 1/`N' {
        local s : word `i' of `states'
        local k_`s' = k[`i']
    }
    restore
    display "arm b delays (k_s):"
    foreach s of local states {
        display "  `s' `k_`s''" _continue
    }
    display ""
}

* --- arm c: regional factors (Census regions) ---
local reg_NE CT ME MA NH RI VT NJ NY PA
local reg_MW IL IN MI OH WI IA KS MN MO NE ND SD
local reg_SO DE FL GA MD NC SC VA WV AL KY MS TN AR LA OK TX
local reg_WE AZ CO ID MT NV NM UT WY AK CA HI OR WA
foreach s of local states {
    local region_`s' NONE
}
foreach reg in NE MW SO WE {
    foreach s of local reg_`reg' {
        local region_`s' `reg'
    }
    if "`ARM'" == "c" {
        quietly gen double rsig_`reg' = cond(nber, `RKAP' * `RSD' * `sigma_c', `RSD' * `sigma_c')
        quietly gen double rf_`reg' = `RSD' * `sigma_c' / sqrt(1 - `rho_f'^2) * rnormal() in 1
        quietly replace rf_`reg' = `rho_f' * rf_`reg'[_n-1] + rsig_`reg' * rnormal() in 2/L
    }
}
foreach s of local states {
    if "`region_`s''" == "NONE" display "WARNING: `s' has no region"
}

* --- states ---
foreach s of local states {
    quietly gen double e_`s' = `tau_`s'' / sqrt(1 - `rho_`s''^2) * rnormal() in 1
    quietly replace e_`s' = `rho_`s'' * e_`s'[_n-1] + `tau_`s'' * rnormal() in 2/L
    quietly gen double base_`s' = `lam_`s'' * f + e_`s'
    if "`ARM'" == "b" & `k_`s'' > 0 {
        quietly replace base_`s' = `lam_`s'' * f[_n - `k_`s''] + e_`s' if _n > `k_`s''
    }
    if "`ARM'" == "c" {
        quietly replace base_`s' = base_`s' + rf_`region_`s''
    }
    quietly gen float g_`s' = base_`s'
}

* --- planted links: planted/d (constant beta_pc), a (beta_pc * (1 + DELTA*nber)); d adds NEXTRA NBER-only links ---
if "`ARM'" == "planted" | "`ARM'" == "a" | "`ARM'" == "d" {
    local npl = 0
    local pairs
    while `npl' < 100 {
        local i = runiformint(1, `N')
        local j = runiformint(1, `N')
        local aa : word `i' of `states'
        local bb : word `j' of `states'
        if "`aa'" != "`bb'" & !`: list posof "`aa'_`bb'" in pairs' {
            local pairs `pairs' `aa'_`bb'
            local ++npl
            if "`ARM'" != "a" quietly replace g_`bb' = g_`bb' + `beta_pc' * base_`aa'[_n-1] in 2/L
            else quietly replace g_`bb' = g_`bb' + `beta_pc' * (1 + `DELTA' * nber) * base_`aa'[_n-1] in 2/L
        }
    }
    if "`ARM'" == "d" {
        local nx = 0
        while `nx' < `NEXTRA' {
            local i = runiformint(1, `N')
            local j = runiformint(1, `N')
            local aa : word `i' of `states'
            local bb : word `j' of `states'
            if "`aa'" != "`bb'" & !`: list posof "`aa'_`bb'" in pairs' {
                local pairs `pairs' `aa'_`bb'
                local ++nx
                quietly replace g_`bb' = g_`bb' + `beta_pc' * nber * base_`aa'[_n-1] in 2/L
            }
        }
        display "arm d: `nx' NBER-only links added"
    }
    display "planted pairs: `npl'  (arm `ARM', beta_pc = `beta_pc')"
    preserve
    clear
    set obs `=cond("`ARM'" == "d", 100 + `NEXTRA', 100)'
    gen str2 src = ""
    gen str2 dst = ""
    local k = 0
    foreach p of local pairs {
        local ++k
        quietly replace src = substr("`p'", 1, 2) in `k'
        quietly replace dst = substr("`p'", 4, 2) in `k'
    }
    save data/synth/planted_`ARM'`DELTA_ARG'_`R'.dta, replace
    restore
}

* --- national aggregate and levels ---
egen float g_US = rowmean(g_*)
foreach s of local states {
    quietly gen double c_ = sum(g_`s' / 100)
    quietly gen double `s' = 100 * exp(c_)
    drop c_
}
gen double c_ = sum(g_US / 100)
gen double US = 100 * exp(c_)
drop c_
foreach s of local states {
    quietly replace g_`s' = . in 1
}
quietly replace g_US = . in 1

* --- gates (reported for every arm; binding for zero only) ---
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
display "GATE panel `R' (`ARM'): mean R2 = " %5.3f `meanr2' " (real 0.431; zero-arm accept 0.381-0.481)   var(g_US) = " %7.5f `vus' " (real 0.03103; zero-arm accept 0.0233-0.0388)"
display "      reported: PC1 share = " %5.1f `pc1share' "% (real 57.6)   var ratio 246/66 = " %5.3f `v246'/`v66' " (real " %5.3f `v_ratio_real' ")"

* --- write in the real layout ---
capture drop rsig_* rf_*
drop nber sig x f e_* base_* fp
order `states' US mdate g_AL-g_WY g_US
compress
describe, short
save data/synth/panel_`ARM'`DELTA_ARG'_`R'.dta, replace
log close gen
