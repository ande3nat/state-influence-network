**************************************************
* 02b_status_report.do -- professor-facing status document
* Consumes: data/clean/states_monthly.dta (from 01)
* Produces: output/02_scree.png, output/02_corr_with_us_pca.csv,
*           output/02b_status_report.docx
**************************************************
clear all
* Run from the project root: the repository root, the folder that contains code/.
use "data/clean/states_monthly.dta", clear
tsset mdate

* ---- Stage 2 exhibits ----
* PC1 share, full sample vs excluding the 2020-21 footprint
quietly pca g_AL - g_US
local share_all = round(100 * el(e(Ev),1,1) / 51, 0.1)
predict pc1, score
quietly corr pc1 g_US
local r_pc1us = round(r(rho), 0.01)
screeplot, name(scree, replace)
graph export "output/02_scree.png", name(scree) replace width(1600)

quietly pca g_AL - g_US if !inrange(mdate, tm(2020m3), tm(2021m1))
local share_ex = round(100 * el(e(Ev),1,1) / 51, 0.1)

* correlation of each state with the national index
capture postclose cus
postfile cus str2 state rho using "data/clean/02_corr_with_us_pca.dta", replace
foreach v of varlist g_AL - g_WY {
    quietly corr `v' g_US
    post cus (substr("`v'", 3, .)) (r(rho))
}
postclose cus

use "data/clean/02_corr_with_us_pca.dta", clear
sort rho
format rho %5.2f
export delimited "output/02_corr_with_us_pca.csv", replace
keep if _n <= 5 | _n > _N - 5      // bottom 5 and top 5 for the doc's table

* ---- assemble the Word document ----
putdocx begin
putdocx paragraph, style(Title)
putdocx text ("Who Leads, Who Follows? -- Status Report")
putdocx paragraph
putdocx text ("Stage 2 (descriptive layer), completed. Key facts established:")
putdocx paragraph
putdocx text ("1. The 50 states substantially move as one: the first principal component of the state growth rates accounts for `share_all'% of total variance in the full sample -- but only `share_ex'% when the extreme pandemic months (2020m3-2021m1) are excluded. The pandemic months manufacture apparent co-movement, which motivates the project's explicit treatment of them.")
putdocx paragraph
putdocx text ("2. That first component is essentially the national business cycle: its correlation with the published national index's growth rate is `r_pc1us'. Any pairwise state relationship must therefore be tested net of the national cycle -- the central specification issue of the project.")
putdocx paragraph
putdocx text ("3. States differ widely in how tightly they track the nation (table: five least and five most nation-correlated states; full list in 02_corr_with_us.csv).")
putdocx table t1 = data(state rho), varnames
putdocx paragraph
putdocx image "output/02_scree.png", width(5.5)
putdocx paragraph
putdocx text ("Scree plot: variance share by principal component -- one dominant national factor, then a rapid fall-off.")
putdocx save "output/02b_status_report.docx", replace