
*** Deliverables - Descritives and Corr

clear all
* Run from the project root: the repository root, the folder that contains code/.
use "data/clean/states_monthly.dta", clear
tsset mdate


* --- 1. Summary Statistics ---
capture postclose ss
postfile ss str2 state mean sd min max using "data/clean/summary_stats.dta", replace
foreach v of varlist g_AL - g_US {
	quietly summarize `v'
	post ss (substr("`v'", 3, .)) (r(mean)) (r(sd)) (r(min)) (r(max))
}
postclose ss
use "data/clean/summary_stats.dta", clear
format mean sd min max %6.2f
sort sd
export delimited "output/02_summary_stats.csv", replace
keep if _n <= 5 | _n > _N - 5       // 5 calmest and 5 most volatile


* --- 2. Small Correlation Matrix & corr w/ the Nation ---
preserve
use "data/clean/states_monthly.dta", clear
quietly corr g_MI g_OH g_TX g_NV g_US
matrix C = r(C)

* time-series descriptive figure
tsline g_NV, name(nvg, replace) ytitle("NV monthly growth, %")
graph export "output/02_nv_growth.png", name(nvg) replace width(1600)

capture postclose cus
postfile cus str2 state rho using "data/clean/corr_with_us.dta", replace
foreach v of varlist g_AL - g_WY {
	quietly corr `v' g_US
	post cus (substr("`v'", 3, .)) (r(rho))
}
postclose cus
restore



* ---- assemble ----
putdocx begin
putdocx paragraph, style(Title)
putdocx text ("Who Leads, Who Follows? -- Status Report")
putdocx paragraph
putdocx text ("Progress so far: the dataset (a panel of all 50 states plus the US, monthly 1979-2026) is imported, cleaned, and converted to growth rates, and the descriptive layer is done. Highlights, using the course's current toolkit:")
putdocx paragraph
putdocx text ("1. Summary statistics. Monthly growth rates are small and stable: most states average about 0.2-0.3% per month with standard deviations under 1. The five calmest and five most volatile states (by sd; full table in 02_summary_stats.csv):")
putdocx table t1 = data(state mean sd min max), varnames
putdocx paragraph
putdocx text ("The min column flags the dataset's one dramatic feature: April 2020, when several states fell by double digits in a single month -- an outlier issue the project will need to treat carefully.")
putdocx paragraph
putdocx text ("2. Time-series description. Nevada's growth rate as an example: forty-five years confined to roughly a +/-2% band, then the 2020 spike:")
putdocx image "output/02_nv_growth.png", width(5.5)
putdocx paragraph
putdocx text ("3. Correlation. States move together strongly -- an example correlation matrix (growth rates):")
putdocx table t2 = matrix(C), rownames colnames nformat(%5.2f)
putdocx paragraph
putdocx text ("And every state's correlation with the national index varies widely (five least and five most nation-tracking states below; full list in 02_corr_with_us.csv). This shared national movement is exactly why the project's pairwise tests must control for the national cycle.")
preserve
use "data/clean/corr_with_us.dta", clear
sort rho
format rho %5.2f
export delimited "output/02_corr_with_us.csv", replace
keep if _n <= 5 | _n > _N - 5
putdocx table t3 = data(state rho), varnames
restore
putdocx save "output/02_status_report.docx", replace