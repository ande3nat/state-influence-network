* 04d5_boot_merge.do
* Stage 12: assemble the 444 per-window B=99 bootstrap files; check completeness; save one skeleton.
*produces: output/boot_edges_all.csv
clear all
* Run from the project root: the repository root, the folder that contains code/.
capture log close bm
log using code/04d5_boot_merge.log, replace text name(bm)
clear
forvalues w = 1/444 {
    capture confirm file data/clean/boot_edges_w`w'.dta
    if _rc {
        display "MISSING wid `w'"
        continue
    }
    append using data/clean/boot_edges_w`w'.dta
}
count
bysort wid: gen long n = _N
quietly summarize n
display "windows present: " r(N) / 2450 "   rows per window min/max: " r(min) " / " r(max)
drop n
gen double ratio95 = fstat / f95
label var ratio95 "F_obs / own 5% bootstrap cutoff"
gen byte p05 = (p_boot <= 0.05)
label var p05 "registered 5% bootstrap certification (correction #7, inclusive)"
save data/clean/boot_edges_all.dta, replace
export delimited using "output/boot_edges_all.csv", replace

* certify the eight windows already harvested in Stage 7 (unchanged files) and the per-window medians
preserve
gen byte i05 = (p_boot <= 0.05)
gen byte i14 = (ratio95 >= 1.4)
gen byte i2  = (ratio95 >= 2)
collapse (p50) f95_med = f95 (sum) n05 = i05 n14 = i14 n2 = i2, by(wid)
list if inlist(wid, 66, 141, 246, 258, 261, 262, 364, 402), noobs
display "Stage-7 harvest: wid 66 372 / 246 908 / 402 274 at p_boot<=0.05"
summarize f95_med n05 n14 n2, detail
save data/clean/boot_windows_all.dta, replace
restore
log close bm