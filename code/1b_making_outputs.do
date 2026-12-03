**************************************************
* 90_appendix_tables.do -- paper appendix exhibits
* Consumes: data/clean/states_monthly.dta (from 01)
* Produces: dfuller_all.dta; output/dfuller_table.csv,
*           dfuller_table_3panel.csv (Table A1 input)
* Note: out-of-pipeline (90-series) -- not part of the build chain
**************************************************
clear all
* Run from the project root: the repository root, the folder that contains code/.
log using "code/1b_making_outputs.log", replace text
use "data/clean/states_monthly.dta", clear
tsset mdate

capture postclose dfres

* doc of DF results.
// log using "output/dfuller_results.smcl", replace
// dfuller g_MI
// dfuller g_TX
// dfuller g_NV
// log close
// translate "output/dfuller_results.smcl" "output/dfuller_results.pdf", replace




* --- appendix table: dfuller on all 51 growth series --- Modified: now Augmented DF w/ 2 lags (&12 lags).
postfile dfres str2 state zt pval zt12 using "data/clean/dfuller_all.dta", replace
foreach v of varlist g_AL - g_US {
	quietly dfuller `v', lags(2)
	local z2 = r(Zt)
	local p2 = r(p)
	quietly dfuller `v', lags(12)
	post dfres (substr("`v'", 3, .)) (`z2') (`p2') (r(Zt))
}
postclose dfres


* format for checking pvals and min zt
use "data/clean/dfuller_all.dta", clear
sort zt
list, noobs sep(0)
summarize zt
export delimited "output/dfuller_table.csv", replace


* removing p-val col: "MacKinnon approximate p<0.001 for all series"
* shape for paper
use "data/clean/dfuller_all.dta", clear
drop pval zt12
sort state
format zt %6.2f
gen block = ceil(_n/17)                 // which panel: rows 1-17 -> 1, 18-34 -> 2, 35-51 -> 3
bysort block (state): gen row = _n      // position within the panel: 1..17
reshape wide state zt, i(row) j(block)
export delimited "output/dfuller_table_3panel.csv", replace



* --- Table, Word Version ---
putdocx begin
putdocx paragraph
putdocx text ("Table A1. Augmented Dickey-Fuller tests, state coincident-index growth rates"), bold
putdocx table a1 = data(state1 zt1 state2 zt2 state3 zt3), varnames layout(autofitcontents)
putdocx paragraph
putdocx text ("Notes: Monthly growth rates (100 x log difference), balanced panel 1979m5-2026m6; each test uses N = 563 observations. Null hypothesis: unit root (random walk). Augmented Dickey-Fuller with two lagged differences, constant, no trend. Test statistics are Dickey-Fuller Z(t); the 1% critical value is -3.43. MacKinnon approximate p < 0.001 for every series.")
putdocx save "output/dfuller_tableA1.docx", replace



* --- Table LaTeX body ---
file open fh using "output/dfuller_tableA1_body.tex", write replace
forvalues i = 1/17 {
    file write fh (state1[`i']) " & " %6.2f (zt1[`i']) " & "   ///
                  (state2[`i']) " & " %6.2f (zt2[`i']) " & "   ///
                  (state3[`i']) " & " %6.2f (zt3[`i']) " \\" _n
}
file close fh
log close














