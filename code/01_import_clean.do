clear all
* Run from the project root: the repository root, the folder that contains code/.
import excel "data\raw\coincident-revised.xls", firstrow clear

* converts from daily to montly date
gen mdate = mofd(Date)
format mdate %tm
list Date mdate in 1/5
drop Date

* removing first three monthly entries bc 6 states do not have them 
* KS, OK, TX, VA, WA, WI
drop if mdate < tm(1979m4)
drop if mdate >= tm(2026m7)

* tells stata the data are ordered by this var
tsset mdate  

* `v' subs the current var name. 
* L. means the laste per of that.
* g_MN (ex) name that means this growth rate calc applied.
foreach v of varlist AL - WY {
	gen g_`v' = 100 * (ln(`v') - ln(L.`v'))
}


* unit root test on a few.
dfuller g_MI
dfuller g_TX
dfuller g_NV
dfuller g_CA

* test plots to check data.
tsline MI TX NV CA if mdate >= tm(2005m1), legend(rows(1))
tsline g_NV, name(nvgrowth)

* for future use
gen g_US = 100 * (ln(US) - ln(L.US))

save "data/clean/states_monthly.dta", replace

