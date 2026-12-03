clear all
* Run from the project root: the repository root, the folder that contains code/.
use "data/clean/states_monthly.dta", clear
unab states : AL- WY
tsset mdate


*****
* Certified edge lists (Granger F, p per ordered pair)
*      full sample + 2010s window, naive and BH.
* The test equation- 3 own lags/ 3 sources lags / 3 us lags 3030 dummies.
* Decision 1: 2020 handled by month dummy vars. 
*      width of dummied winddow is a robustness-grid dimension.
* Dec 2: Uniform for all pairs lag order p=3. 
*      chosen by precommitment / info-criteria polling.
* Dec 3: National adjustment by in EQ g_US lags,
*      instead of pci-1 residual route is a grid row (no lags)
* FDR - BH at q=0.05 per batch' BY and q=0.10 reserved for the grid.




* makes dummy var that =1 in row with that date.
gen d2020m3 = (mdate == tm(2020m3))
gen d2020m4 = (mdate == tm(2020m4))
gen d2020m5 = (mdate == tm(2020m5))



regress g_OH L(1/3).g_OH L(1/3).g_MI L(1/3).g_US d2020m3 d2020m4 d2020m5
test L1.g_MI L2.g_MI L3.g_MI



* test to see if this agrees w STATA built-in Granger machenery.
* dfk - applos a sm deg of freedom correction.
* small - Gives only F-stats w/o other stuff (chi^2)
var g_OH g_MI g_US, lags(1/3) exog(d2020m3 d2020m4 d2020m5) dfk small
vargranger 


*******
* The Engine, Full sample version: all 2,450 ordered pairs.
*******
capture postutil clear
postfile edges str2 src str2 dst fstat pval using "data/clean/edges_fullsample.dta", replace

foreach s1 of local states {
	foreach s2 of local states {
		if "`s1'" != "`s2'" {
			quietly regress g_`s2' L(1/3).g_`s2' L(1/3).g_`s1' L(1/3).g_US d2020m3 d2020m4 d2020m5
			quietly test L1.g_`s1' L2.g_`s1' L3.g_`s1'
			post edges ("`s1'") ("`s2'") (r(F)) (r(p))
		}
	}
}
postclose edges



* certification: the hand-built pair must be recoverable from insdie the machine
preserve
use "data/clean/edges_fullsample.dta", clear
list if src=="MI" & dst=="OH"

* first looking at the raw material
count if pval < 0.05
summarize pval, detail
histogram pval, width(0.025) start(0) name(hist_pvals, replace)
restore


*****
* FDR Layer- Benjamini-Hochberg
*****
preserve
use "data/clean/edges_fullsample.dta", clear
gen sig_naive = (pval < 0.05)

sort pval
gen rank = _n
gen bh_bar = (rank / _N) * 0.05
gen under_bar = (pval <= bh_bar)
egen cutoff_rank = max(rank * under_bar)
gen sig_bh = (rank <= cutoff_rank)

count if sig_naive
count if sig_bh
save "data/clean/edges_fullsample_flagged.dta", replace
restore



*****
* first single window map.
*****
capture postutil clear
postfile w2010s str2 src str2 dst fstat pval using "data/clean/edges_2010s.dta", replace

foreach s1 of local states {
	foreach s2 of local states {
		if "`s1'" != "`s2'" {
			quietly regress g_`s2' L(1/3).g_`s2' L(1/3).g_`s1' L(1/3).g_US d2020m3 d2020m4 d2020m5 ///
				if inrange(mdate, tm(2010m1), tm(2019m12))
			quietly test L1.g_`s1' L2.g_`s1' L3.g_`s1'
			post w2010s ("`s1'") ("`s2'") (r(F)) (r(p))
			
		}
	}
}
postclose w2010s


preserve
use "data/clean/edges_2010s.dta", clear
gen sig_naive = (pval < 0.05)
sort pval
gen rank = _n
gen bh_bar = (rank / _N) * 0.05
gen under_bar = (pval <= bh_bar)
egen cutoff_rank = max(rank * under_bar)
gen sig_bh = (rank <= cutoff_rank)
count if sig_naive
count if sig_bh
histogram pval, width(0.025) start(0) name(hist_pvals_2010s, replace)
save "data/clean/edges_2010s_flagged.dta", replace

* naming the nine fully certified arrrows
sort pval
list src dst fstat pval in 1/9

restore



*****
* strength ranking- top 15 by F
*****
preserve
use "data/clean/edges_2010s_flagged.dta", clear
gsort -fstat
list src dst fstat pval sig_bh in 1/15
restore


* histogram export
graph export "output/hist_pvals_full.png",  name(hist_pvals)       replace width(2000)
graph export "output/hist_pvals_2010s.png", name(hist_pvals_2010s) replace width(2000)

