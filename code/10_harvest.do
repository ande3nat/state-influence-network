* 10_harvest.do
* Stage 10 grid harvest: per-row counts and F percentiles per window; Table-2 statistics with
* anchors matched by end month (R2). Rows: locked, T96, T60, p4, p6, p12, k50, k10.
* Output: data/clean/grid_windows.dta (row wid wend n05 nbh n01 f50 f90 f99 Teff), code/10_harvest.log



clear all
* Run from the project root: the repository root, the folder that contains code/.
capture log close gh
log using code/10_harvest.log, replace text name(gh)

capture program drop rowstats
program define rowstats
    args tag
    if "`tag'" == "locked" {
        use wid src dst fstat pval using data/clean/sweep_edges.dta, clear
        tempfile w
        quietly save `w'
        use data/clean/sweep_windows.dta, clear
    }
    else {
        use wid src dst fstat pval using data/clean/sweep_edges_`tag'.dta, clear
        tempfile w
        quietly save `w'
        use data/clean/sweep_windows_`tag'.dta, clear
    }
    tempfile ledger
    quietly save `ledger'
    use `w', clear
    bysort wid (pval): gen long i = _n
    bysort wid: gen long m = _N
    gen byte ok = (pval <= 0.05 * i / m)
    gen long ibh = cond(ok, i, 0)
    bysort wid: egen long kbh = max(ibh)
    gen byte cert = (i <= kbh)
    gen byte n05 = (pval < 0.05)
    gen byte n01 = (pval < 0.01)
    * the nine Stage-3 arrows
    gen str4 pair = src + dst
    gen byte nine = inlist(pair, "OHNV", "MOKS", "MDMN", "ALAR", "PAOK")
    replace nine = 1 if inlist(pair, "MIAZ", "CTAZ", "ORNC", "TNMS")
    gen byte nine_cert = nine & cert
    collapse (sum) n05 n01 nbh = cert nine_cert (p50) f50 = fstat (p90) f90 = fstat (p99) f99 = fstat, by(wid)
    merge 1:1 wid using `ledger', nogenerate keepusing(wend Teff)
    gen str6 row = "`tag'"
end

clear
tempfile all
local first = 1
foreach tag in locked T96 T60 p4 p6 p12 k50 k10 {
    rowstats `tag'
    if `first' {
        quietly save `all', replace
        local first = 0
    }
    else {
        append using `all'
        quietly save `all', replace
    }
}
use `all', clear
format wend %tm
order row wid wend Teff n05 nbh n01 f50 f90 f99 nine_cert
save data/clean/grid_windows.dta, replace

* ---------- anchors by end month ----------
gen str6 anchor = ""
replace anchor = "calm"  if wend == tm(1994m12)
replace anchor = "GFC"   if wend == tm(2009m12)
replace anchor = "2010s" if wend == tm(2019m12)
replace anchor = "COVID" if wend == tm(2022m12)
display _newline "=== anchors by row (locked: calm 409/37/151, GFC 1088/716/611, 2010s 437/9, COVID 437/34/161) ==="
sort row anchor
list row anchor wid Teff n05 nbh n01 f50 f90 f99 nine_cert if anchor != "", noobs sepby(row)

* ---------- Table-2 statistics ----------
display _newline "=== per row: dividend (nbh/n05) at calm and GFC; era ratios GFC/calm; backbone median; post-2020 vs 2010s ==="
foreach tag in locked T96 T60 p4 p6 p12 k50 k10 {
    quietly summarize n05 if row == "`tag'" & anchor == "calm"
    local n05c = r(mean)
    quietly summarize nbh if row == "`tag'" & anchor == "calm"
    local nbhc = r(mean)
    quietly summarize n05 if row == "`tag'" & anchor == "GFC"
    local n05g = r(mean)
    quietly summarize nbh if row == "`tag'" & anchor == "GFC"
    local nbhg = r(mean)
    quietly summarize f50 if row == "`tag'" & anchor == "calm"
    local f50c = r(mean)
    quietly summarize f50 if row == "`tag'" & anchor == "GFC"
    local f50g = r(mean)
    quietly summarize n01 if row == "`tag'", detail
    local n01med = r(p50)
    quietly summarize n05 if row == "`tag'" & anchor == "2010s"
    local n2010 = r(mean)
    quietly summarize n05 if row == "`tag'" & wend >= tm(2021m1), detail
    local npost = r(p50)
    quietly summarize nine_cert if row == "`tag'" & anchor == "2010s"
    local nine = r(mean)
    display "`tag'" _col(9) "dividend calm " %5.3f `nbhc'/`n05c' "  GFC " %5.3f `nbhg'/`n05g' ///
        "  | lift naive " %5.2f `n05g'/`n05c' "  cert " %6.1f cond(`nbhc' > 0, `nbhg'/`nbhc', .) "  p50F " %5.2f `f50g'/`f50c' ///
        "  | backbone median " %5.0f `n01med' "  | 2010s " %4.0f `n2010' " post-2020 median " %4.0f `npost' "  | nine " %1.0f `nine'
}
display _newline "pass rules: dividend within x2 of locked; lift naive > 1.5, cert > 5; backbone median >= 100 (4x chance); post-2020 inside the row's calm range; nine reported only"
log close gh