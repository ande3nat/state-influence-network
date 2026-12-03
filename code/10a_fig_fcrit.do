* 10a_fig_fcrit.do -- paper figures fig:f95 and fig:f99: the distribution of
* pair-level bootstrap critical values in each of the eight reference windows
* (B = 999 records, data/clean/boot_pairs_w<wid>.dta), as box plots by window,
* with the classical F(3, 107) critical value drawn as a horizontal line.
* The classical table has ONE critical value per window; the bootstrap gives each
* pair its own -- the boxes show where those sit relative to the classical line.
capture log close fc
log using code/10a_fig_fcrit.log, replace name(fc)

local WIDS 66 141 364 246 258 261 262 402

clear
tempfile all
save `all', emptyok
foreach w of local WIDS {
    use wid src dst f95 f99 using data/clean/boot_pairs_w`w'.dta, clear
    append using `all'
    save `all', replace
}
use `all', clear

* window labels by end month, ordered calm -> GFC -> COVID
gen order = .
replace order = 1 if wid == 66
replace order = 2 if wid == 141
replace order = 3 if wid == 364
replace order = 4 if wid == 246
replace order = 5 if wid == 258
replace order = 6 if wid == 261
replace order = 7 if wid == 262
replace order = 8 if wid == 402
label define wlab 1 "1994m12" 2 "2001m3" 3 "2019m10" 4 "2009m12" ///
    5 "2010m12" 6 "2011m3" 7 "2011m4" 8 "2022m12"
label values order wlab

* GATES: per-window medians (banked: f95 calm 2.62-2.68, crisis 2.89-2.99;
* f99 calm 3.64-3.79, GFC 4.06-4.15; classical crits 2.70 / 3.97 at df 107)
display "classical 5% crit, df 107: " %6.3f invFtail(3, 107, 0.05)
display "classical 1% crit, df 107: " %6.3f invFtail(3, 107, 0.01)
table order, statistic(median f95) statistic(median f99) nformat(%6.3f)

local c05 = invFtail(3, 107, 0.05)
local c01 = invFtail(3, 107, 0.01)

graph box f95, over(order, label(labsize(medium))) ///
    yline(`c05', lcolor(crimson) lwidth(medthick)) ///
    ytitle("pair-level bootstrap 5% critical value", size(medlarge)) ///
    ylabel(, labsize(medium)) note("") ///
    graphregion(color(white))
graph export output/fig_10_f95.pdf, replace

graph box f99, over(order, label(labsize(medium))) ///
    yline(`c01', lcolor(crimson) lwidth(medthick)) ///
    ytitle("pair-level bootstrap 1% critical value", size(medlarge)) ///
    ylabel(, labsize(medium)) note("") ///
    graphregion(color(white))
graph export output/fig_10_f99.pdf, replace

log close fc
* NOTE: the red line is the df=107 classical critical value; the 2022m12 window's
* classical df is 96 (crits 2.70 -> 2.71 and 3.97 -> 4.00 approx) -- difference
* invisible at figure scale, stated in the caption note.
