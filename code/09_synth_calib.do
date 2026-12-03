* 09_synth_calib.do
* Stage 9: estimate and freeze the DGP inputs from the real data (rulings R1-R6, 18 Sep 2026).
* Outputs: data/synth/calib_factor.dta (rho_f sigma_c kappa beta ncp)
*          data/synth/calib_states.dta (state lambda rho_s tau_s)
clear all
* Run from the project root: the repository root, the folder that contains code/.
capture log close calib
log using code/09_synth_calib.log, replace text name(calib)

use data/clean/states_monthly.dta, clear
unab states : AL - WY
tsset mdate

* --- NBER recession months (peak to trough, monthly) ---
gen byte nber = 0
replace nber = 1 if inrange(mdate, tm(1980m1), tm(1980m7))
replace nber = 1 if inrange(mdate, tm(1981m7), tm(1982m11))
replace nber = 1 if inrange(mdate, tm(1990m7), tm(1991m3))
replace nber = 1 if inrange(mdate, tm(2001m3), tm(2001m11))
replace nber = 1 if inrange(mdate, tm(2007m12), tm(2009m6))
replace nber = 1 if inrange(mdate, tm(2020m2), tm(2020m4))
* --- footprint (excluded from every estimate) and the loading sample (R3: 1979-2019) ---
gen byte fp = inrange(mdate, tm(2020m3), tm(2021m1))
gen byte cal = (year(dofm(mdate)) <= 2019)
count if nber & !fp

* --- R1 (amended 18 Sep): factor = regime mean + AR(1); estimated on g_US ex-2020 ---
quietly summarize g_US if !nber & !fp
local mu_c = r(mean)
quietly summarize g_US if nber & !fp
local mu_r = r(mean)
gen double f_dm = g_US - cond(nber, `mu_r', `mu_c')
quietly regress f_dm L.f_dm if !fp
local rho_f = _b[L.f_dm]
quietly predict double u_f if e(sample) & !fp, resid
quietly summarize u_f if !nber
local sigma_c = r(sd)
quietly summarize u_f if nber
local kappa = r(sd) / `sigma_c'
display "mu_c = " %7.4f `mu_c' "   mu_r = " %7.4f `mu_r' "   rho_f = " %6.3f `rho_f' "   sigma_c = " %6.3f `sigma_c' "   kappa = " %6.3f `kappa'

* --- gate reference: real var(g_US) in wid 246 vs wid 66 ---
local ws66  = tm(1979m8) + 66 - 1
local ws246 = tm(1979m8) + 246 - 1
quietly summarize g_US if inrange(mdate, `ws66', `ws66'+119)
local v66 = r(Var)
quietly summarize g_US if inrange(mdate, `ws246', `ws246'+119)
local v246 = r(Var)
display "real var(g_US) ratio 246/66 = " %6.3f `v246'/`v66'

* --- R3, R4: per-state loading, residual AR(1), innovation sd ---
capture postutil clear
postfile cs str2 state double lambda double rho_s double tau_s double var_g using data/synth/calib_states.dta, replace
foreach s of local states {
    quietly regress g_`s' g_US if cal & !fp
    local lam = _b[g_US]
    quietly predict double r_ if e(sample), resid
    quietly regress r_ L.r_ if cal & !fp
    local rs = _b[L.r_]
    quietly predict double v_ if e(sample), resid
    quietly summarize v_
    local ts = r(sd)
    quietly summarize g_`s' if cal & !fp & !nber
    post cs ("`s'") (`lam') (`rs') (`ts') (r(Var))
    drop r_ v_
}
postclose cs

* --- R6: beta giving 50% classical power for one pair at T = 120 ---
* one-pair test: F(3, 107); noncentrality lambda_nc such that power = 0.5 at the 5% critical value
local crit = invFtail(3, 107, 0.05)
local lo = 0
local hi = 30
forvalues i = 1/40 {
    local mid = (`lo' + `hi') / 2
    if nFtail(3, 107, `mid', `crit') < 0.5 local lo = `mid'
    else local hi = `mid'
}
local ncp = (`lo' + `hi') / 2
* beta on lag 1 of the source: ncp ~= 117 * beta^2 * var(g_src) / tau_dst^2, at median state values
use data/synth/calib_states.dta, clear
quietly summarize var_g, detail
local vg = r(p50)
quietly summarize tau_s, detail
local tau = r(p50)
local beta = sqrt(`ncp' * `tau'^2 / (117 * `vg'))
display "ncp (50% power) = " %6.3f `ncp' "   median var(g) = " %8.5f `vg' "   median tau = " %8.5f `tau' "   beta = " %6.4f `beta'
list, noobs sep(0)

* --- freeze ---
clear
set obs 1
gen double rho_f   = `rho_f'
gen double mu_c    = `mu_c'
gen double mu_r    = `mu_r'
gen double sigma_c = `sigma_c'
gen double kappa   = `kappa'
gen double v_ratio_real = `v246' / `v66'
gen double ncp     = `ncp'
gen double beta    = `beta'
* amendment #3 (19 Sep): computed beta gave ~0.3 power and 1-6% BH recovery; planted strength set to 0.50
* amendment #4 (19 Sep): planted strength raised again to 1.00 -- the value frozen on the next line.
* Stage-10 arms a and d override beta_pc to 0.50 in 09_synth_gen_v2.do; see that file's header.
gen double beta_pc = 1.00
list
save data/synth/calib_factor.dta, replace
log close calib



