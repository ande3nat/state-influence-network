* 04d5_reps_harvest.do
* From boot_reps_w<wid>.dta (B=999, all replicate F's): per-pair p_boot, f95, f99;
* compare medians to the classical F(3, df_r) 5% and 1% critical values;
* naive and backbone counts at both prices. Saves data/clean/boot_pairs_w<wid>.dta.
clear all
* Run from the project root: the repository root, the folder that contains code/.
capture log close repsh
log using code/04d5_reps_harvest.log, replace text name(repsh)

local WIDS 66 141 364 246 258 261 262 402
* classical residual df: 117 obs - 10 parameters = 107, minus footprint months inside the window
local dfr_66 107
local dfr_141 107
local dfr_364 107
local dfr_246 107
local dfr_258 107
local dfr_261 107
local dfr_262 107
local dfr_402 96

foreach w of local WIDS {
    display _newline "==================== wid `w' ===================="
    use data/clean/boot_reps_w`w'.dta, clear
    count
    gen byte ge = (fboot >= fobs)
    collapse (mean) pge = ge (p95) f95 = fboot (p99) f99 = fboot (max) B = rep (first) fobs, by(wid src dst)
    gen double p_boot = (pge * B + 1) / (B + 1)
    drop pge
    count
    save data/clean/boot_pairs_w`w'.dta, replace

    local c05 = invFtail(3, `dfr_`w'', 0.05)
    local c01 = invFtail(3, `dfr_`w'', 0.01)
    display "df_r = `dfr_`w''   classical 5% crit = " %6.3f `c05' "   1% crit = " %6.3f `c01'
    summarize p_boot f95 f99
    summarize f95, detail
    summarize f99, detail
    correlate fobs f95 f99
    display "naive:    classical " _continue
    count if fobs >= `c05'
    display "          bootstrap " _continue
    count if p_boot <= 0.05
    display "backbone: classical " _continue
    count if fobs >= `c01'
    display "          bootstrap " _continue
    count if p_boot <= 0.01
}
log close repsh
