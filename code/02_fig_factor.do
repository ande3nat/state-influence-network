* 02_fig_factor.do -- paper figure: PC1 against national growth (fig:factor)
clear all
* Run from the project root: the repository root, the folder that contains code/.
capture log close
log using "code/02_fig_factor.log", replace text

use "data/clean/states_monthly.dta", clear
tsset mdate

pca g_AL - g_WY, components(3)
predict pc1, score
correlate pc1 g_US

* sign convention: flip PC1 if it moves opposite g_US
quietly correlate pc1 g_US
if r(rho) < 0 replace pc1 = -pc1

* comparable scale: standardize each
egen z1 = std(pc1)
egen zus = std(g_US)

* display copies, floored at -6 so 2020m4 (~ -22) doesn't flatten the rest
gen z1p = max(z1, -6)
gen zusp = max(zus, -6)

twoway (tsline zusp, lcolor(gs10)) (tsline z1p, lcolor(black)), ///
    legend(order(2 "First principal component" 1 "National growth (g_US)") rows(1) position(6)) ///
    xtitle("") ytitle("standardized units") ///
    tlabel(1980m1(120)2020m1, format(%tmCY)) ///
    ylabel(-6(2)4) xsize(6.5) ysize(3)

graph export "output/fig_factor.pdf", replace

log close