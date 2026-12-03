* 04d5_bracket.do  (v2)
* Per-window counts on the eight registered windows, five cameras x three thresholds:
*   naive p<0.05 | certified BH q=0.05 | backbone p<0.01
*   cameras: classical, HC1, HC3, resid (sweep_edges*), bootstrap (boot_pairs_w<wid>, B=999).
* Bootstrap threshold rules: p_boot<=0.05 (correction #7), BH on p_boot, p_boot<=0.01.
clear all
* Run from the project root: the repository root, the folder that contains code/.
capture log close bracket
log using code/04d5_bracket.log, replace text name(bracket)

local WIDS  66 141 364 246 258 261 262 402
local WIDSC 66,141,364,246,258,261,262,402
local Q = 0.05

* --- program: from a file with (wid, p) produce one row per wid: n05 nbh n01 tested ---
capture program drop counts3
program define counts3
    args p name
    drop if missing(`p')
    bysort wid (`p'): gen long i = _n
    bysort wid: gen long m = _N
    gen byte ok = (`p' <= 0.05 * i / m)
    gen long ibh = cond(ok, i, 0)
    gen byte lt05 = (`p' <  0.05)
    gen byte le05 = (`p' <= 0.05)
    gen byte lt01 = (`p' <  0.01)
    gen byte le01 = (`p' <= 0.01)
    collapse (sum) lt05 le05 lt01 le01 (max) nbh = ibh (count) tested = i, by(wid)
    rename (lt05 le05 lt01 le01 nbh tested) (lt05_`name' le05_`name' lt01_`name' le01_`name' nbh_`name' tested_`name')
end

* --- four sweep cameras ---
local file_classical sweep_edges
local file_hc1       sweep_edges_robust
local file_hc3       sweep_edges_hc3
local file_resid     sweep_edges_resid
foreach name in classical hc1 hc3 resid {
    use wid pval using data/clean/`file_`name''.dta, clear
    keep if inlist(wid, `WIDSC')
    counts3 pval `name'
    tempfile t`name'
    save `t`name''
}

* --- bootstrap camera (B=999) ---
clear
foreach w of local WIDS {
    append using data/clean/boot_pairs_w`w'.dta, keep(wid p_boot)
}
counts3 p_boot boot

* --- assemble ---
foreach name in classical hc1 hc3 resid {
    merge 1:1 wid using `t`name'', nogenerate
}
gen str5 era = "calm"
replace era = "GFC"   if inlist(wid, 246, 258, 261, 262)
replace era = "COVID" if wid == 402
sort era wid

display _newline "=== NAIVE 5%: sweep cameras p<0.05; bootstrap p_boot<=0.05 (#7) ==="
list wid era lt05_classical lt05_hc1 lt05_hc3 lt05_resid le05_boot, noobs sep(0)
display _newline "=== CERTIFIED: BH q=0.05 within window, each camera ==="
list wid era nbh_classical nbh_hc1 nbh_hc3 nbh_resid nbh_boot, noobs sep(0)
display _newline "=== BACKBONE 1%: sweep cameras p<0.01; bootstrap p_boot<=0.01 ==="
list wid era lt01_classical lt01_hc1 lt01_hc3 lt01_resid le01_boot, noobs sep(0)
display _newline "=== tested (denominators; HC3 partial at wid 402) ==="
list wid tested_*, noobs sep(0)

save data/clean/bracket_8windows.dta, replace
log close bracket
