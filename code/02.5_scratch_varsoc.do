clear all
* Run from the project root: the repository root, the folder that contains code/.
use "data\clean\states_monthly.dta", clear
tsset mdate

* lag-order polling: varsoc on diverse trivariate systems (state, state, national)
varsoc g_MI g_OH g_US, maxlag(12)
varsoc g_TX g_CA g_US, maxlag(12)
varsoc g_NY g_FL g_US, maxlag(12)
varsoc g_IL g_GA g_US, maxlag(12)
varsoc g_WA g_MA g_US, maxlag(12)
varsoc g_WY g_CO g_US, maxlag(12)
varsoc g_HI g_NV g_US, maxlag(12)
varsoc g_AK g_LA g_US, maxlag(12)
varsoc g_PA g_NC g_US, maxlag(12)
varsoc g_MN g_AZ g_US, maxlag(12)



varsoc g_MI g_OH g_US if inrange(mdate, tm(2010m1), tm(2019m12)), maxlag(12)
varsoc g_TX g_CA g_US if inrange(mdate, tm(2010m1), tm(2019m12)), maxlag(12)
varsoc g_HI g_NV g_US if inrange(mdate, tm(2010m1), tm(2019m12)), maxlag(12)