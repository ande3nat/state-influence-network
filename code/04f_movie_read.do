* 04f_movie_read.do -- header: clear all, cd  (this file consumes 04d's outputs only)
clear all
* Run from the project root: the repository root, the folder that contains code/.
use "data/clean/sweep_edges.dta", clear

gen sig_naive = (pval < 0.05)
bysort wid (pval): gen rank = _n
by wid: gen bh_bar = (rank / _N) * 0.05
gen under_bar = (pval <= bh_bar)
by wid: egen cutoff_rank = max(rank * under_bar)
gen sig_bh = (rank <= cutoff_rank)

collapse (sum) n_naive = sig_naive  n_bh = sig_bh ///
         (p50) f_p50 = fstat  (p90) f_p90 = fstat  (p99) f_p99 = fstat, by(wid)

merge 1:1 wid using "data/clean/sweep_windows.dta"
tab _merge
drop _merge
format wend %tm


gen rec = inrange(wend, tm(1990m8), tm(1991m3)) | inrange(wend, tm(2001m4), tm(2001m11)) | ///
          inrange(wend, tm(2008m1), tm(2009m6)) | inrange(wend, tm(2020m3), tm(2020m4))
		  
		  
* --- shading 1: NBER recessions (grey, translucent) ---
quietly summarize n_naive
gen recshade = rec * r(max) * 1.05

* --- shading 2: crisis periods as the connectedness literature dates them (light blue) ---
* NOTE: my operationalization -- market-narrative datings, must be adjusted/cited by you before paper use:
*   dot-com bust 2000m3-2002m10; financial-crisis period 2007m8-2009m6; COVID crash 2020m2-m3
gen lit = inrange(wend, tm(2000m3), tm(2002m10)) | inrange(wend, tm(2007m8), tm(2009m6)) | ///
          inrange(wend, tm(2020m2), tm(2020m3))
gen litshade = lit * r(max) * 1.05

* --- exit-ramp lines: green = ramp START (first rec month +119), purple = ramp END (last +119) ---
* pre-chart recessions included: 1980 ramp 1990m1-1990m6; 1981-82 ramp 1991m7-1992m10
* (2020's ramp starts 2030m2 -- beyond the movie; that recession never exits the current sample)
twoway (area recshade wend, color(gs14%60) base(0))                            ///
	   (area litshade wend, color(ltblue%35) base(0))                          ///
	   (line n_naive  wend, lcolor(navy))                                      ///
	   (line n_bh     wend, lcolor(maroon))                                    ///
	   (line Teff     wend, yaxis(2) lcolor(gs9) lpattern(dash)),              ///
	   ytitle("edges") ytitle("effective T", axis(2))                          ///
	   xlabel(360(60)780, format(%tmCY))                                       ///
	   xline(`=tm(1990m1)' `=tm(1991m7)' `=tm(2000m7)' `=tm(2011m3)' `=tm(2017m12)', ///
	         lpattern(solid) lcolor(dkgreen) lwidth(medthin))                   ///
	   xline(`=tm(1990m6)' `=tm(1992m10)' `=tm(2001m2)' `=tm(2011m10)' `=tm(2019m5)', ///
	         lpattern(solid) lcolor(purple) lwidth(medthin))                    ///
	   ylabel(, axis(2) angle(0)) ylabel(, angle(0))                           ///
	   xtitle("window end month")                                              ///
	   legend(order(3 "naive p<.05" 4 "BH q=.05" 5 "effective T") rows(1) position(6)) ///
	   name(movie_counts, replace)
graph export "output/movie_counts.png", name(movie_counts) replace width(2400)


* --- Differenced Series ---
tsset wid 
gen d_naive = D.n_naive
gen d_bh    = D.n_bh

quietly summarize d_naive
gen dsh_hi = rec * r(max) * 1.05
gen dsh_lo = rec * r(min) * 1.05

twoway (area dsh_hi wend, color(gs14) base(0))                     ///
       (area dsh_lo wend, color(gs14) base(0))                     ///
       (line d_naive wend, lcolor(navy))                           ///
       (line d_bh    wend, lcolor(maroon)),                        ///
       yline(0, lcolor(gs10))                                      ///
       xline(393 493 621 712, lpattern(dot) lcolor(gs6))           ///
       ytitle("edge-count change, month over month")               ///
       xlabel(360(60)780, format(%tmCY))                           ///
       xtitle("window end month")                                  ///
       legend(order(3 "D.naive" 4 "D.BH") rows(1) position(6))     ///
       name(movie_dcounts, replace)
graph export "output/movie_dcounts.png", name(movie_dcounts) replace width(2400)


* --- strength-quantile series -- Linear ---
quietly summarize f_p99
gen fsh_rec = rec * r(max) * 1.05
gen fsh_lit = lit * r(max) * 1.05

twoway (area fsh_rec wend, color(gs14%40) base(0))                 ///
       (area fsh_lit wend, color(ltblue%35) base(0))               ///
       (line f_p99 wend, lcolor(navy))                             ///
       (line f_p90 wend, lcolor(dkorange))                         ///
       (line f_p50 wend, lcolor(maroon)),                          ///
       xlabel(360(60)780, format(%tmCY))                           ///
       xtitle("window end month") ytitle("F-statistic quantile")   ///
       legend(order(3 "p99 (top ~25 pairs)" 4 "p90" 5 "p50 (median)") rows(1) position(6)) ///
       name(movie_fquant, replace)
graph export "output/movie_fquant.png", name(movie_fquant) replace width(2400)


* --- log-scale variant: proportionality test ---
quietly summarize f_p99
gen fshl_rec = cond(rec==1, r(max)*1.1, .)
gen fshl_lit = cond(lit==1, r(max)*1.1, .)

twoway (area fshl_rec wend, color(gs14%40) base(0.5))              ///
       (area fshl_lit wend, color(ltblue%35) base(0.5))            ///
       (line f_p99 wend, lcolor(navy))                             ///
       (line f_p90 wend, lcolor(dkorange))                         ///
       (line f_p50 wend, lcolor(maroon)),                          ///
       yscale(log) ylabel(0.5 1 2 4 8 16, angle(0))                ///
       yline(1, lpattern(dot) lcolor(gs8))                         ///
       xlabel(360(60)780, format(%tmCY))                           ///
       xtitle("window end month") ytitle("F-statistic quantile (log scale)") ///
       legend(order(3 "p99" 4 "p90" 5 "p50 (median)") rows(1) position(6)) ///
       name(movie_fquant_log, replace)
graph export "output/movie_fquant_log.png", name(movie_fquant_log) replace width(2400)


save "data/clean/movie_series.dta", replace


* --- numeric check: tail shape, post-2020 calm vs mid-2000s calm ---
use "data/clean/movie_series.dta", clear
format wend %tm

gen byte era = .
replace era = 1 if inrange(wend, tm(2004m1), tm(2007m12))   // mid-2000s calm baseline
replace era = 2 if inrange(wend, tm(2021m6), tm(2026m6))    // post-2020, GFC gone + footprint quarantined

tabstat f_p50 f_p90 f_p99 n_bh, by(era) statistics(mean min max) format(%9.2f)

list wend f_p50 f_p90 f_p99 n_bh if inlist(wend, tm(2005m6), tm(2006m6), tm(2007m6), ///
     tm(2022m6), tm(2023m6), tm(2024m6)), noobs

