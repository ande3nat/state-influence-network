* Figures out how much of the states' movement comes from the overall national effect.
* delivers the number that is the size of the confound. 


clear all
* Run from the project root: the repository root, the folder that contains code/.
* pulls step 1 results.
use "data\clean\states_monthly.dta", clear
tsset mdate


* compact summsry statistics.
* tabstat - makes one tidy table. g_* means use any var whose name starts with g_*
* col(stat) puts the stats in colums, therefore the vars in rows.
tabstat g_*, stat(mean sd min max) col(stat)


* test- prediction check on correlations.
* Does the rust belt (MI, OH, IN) corr more w itself than TX?
* confirming priors deepens trust downstream.
correlate g_MI g_OH g_IN g_TX g_CA g_NV g_NY
* all corrs came in very high- says something is mechanically inflating all corr at once.
* extreme deviations (covid 2020) skewing pearson corr. 
* try excl:
correlate g_MI g_OH g_IN g_TX g_CA g_NV g_NY if !inrange(mdate, tm(2020m3), tm(2020m5))


* storing the correlation of every unordered (no direction) pair of states. 1225 pairs. 
capture postutil clear
postfile results str2 state1 str2 state2 corr_val using "data/clean/pairwise_corrs.dta", replace

local states AL AK AZ AR CA CO CT DE FL GA HI ID IL IN IA KS KY LA ME MD MA MI MN MS MO MT NE NV NH NJ NM NY NC ND OH OK OR PA RI SC SD TN TX UT VT VA WA WV WI WY

* r() are where things get stored until the next run of something.
* r(rho) is where corrs get stored. 
foreach s1 of local states {
	foreach s2 of local states {
		if "`s1'" < "`s2'" {
			quietly correlate g_`s1' g_`s2'
			post results ("`s1'") ("`s2'") (r(rho))
		}
	}
}
postclose results


* preserve/restore- standard way to inspect a side product mid-script.
preserve 
use "data/clean/pairwise_corrs.dta", clear
summarize corr_val, detail
histogram corr_val, name(hist_full, replace)
restore


* even though 2020 skewed the corr high,
* there were some less affected states in the thin tail.
* check which these idosyncratic ones were:
preserve 
use "data/clean/pairwise_corrs.dta", clear
sort corr_val
list state1 state2 corr_val in 1/15
restore 

* all 15 lowest corrs are with WY -> did not move strongly with covid shock.
* (last WY corr on list #65) others: CT, UT

* closer look at WY:
preserve
use "data/clean/pairwise_corrs.dta", clear
gen has_WY = (state1=="WY" | state2=="WY")
tabstat corr_val, by(has_WY) stat(mean min max n)
restore
* WY is first candidate for a peripheral node.
* (may sit near-isolated in the influence map, or drop out entirely in FDR controls)
* "the US state system has a hermit". Categorically decoupled.


 
 
* The principal component - the national heartbeat, measured.
* along wich direction in the 50 dim space is the cloud of points most stretched. (1st PC).
* pc2 and pc3 are next most of the orthogoanl directions.
pca g_AL - g_WY, components(3)
predict pc1 pc2 pc3, score
* check overall states' PC dir against the US one.
correlate pc1 g_US
tsline pc1 g_US, legend(rows(1)) name(pc1_vs_us, replace)


* outliers skew PC1 to the same dir
pca g_AL - g_WY if !inrange(mdate, tm(2020m3), tm(2020m5)), components(3)


* pair corr loop without 2020 shock.
capture postutil clear
postfile ex20 str2 state1 str2 state2 corr_val using "data/clean/pairwise_corrs_ex2020.dta", replace

foreach s1 of local states {
    foreach s2 of local states {
        if "`s1'" < "`s2'" {
            quietly correlate g_`s1' g_`s2' if !inrange(mdate, tm(2020m3), tm(2020m5))
            post ex20 ("`s1'") ("`s2'") (r(rho))
        }
    }
}
postclose ex20



* compares the histograms.
preserve
use "data/clean/pairwise_corrs.dta", clear
histogram corr_val, width(0.05) start(0) xlabel(0(.2)1) name(hist_full, replace)
restore

preserve
use "data/clean/pairwise_corrs_ex2020.dta", clear
summarize corr_val, detail
histogram corr_val, width(0.05) start(0) xlabel(0(.2)1) name(hist_ex2020, replace)
restore



* no-2020 table. how the volatility rank reshuffles.
tabstat g_* if !inrange(mdate, tm(2020m3), tm(2020m5)), stat(mean sd min max) col(stat)


* min-month forensics- the quick version for the states flagged.
list mdate g_TX if g_TX < -5
list mdate g_AK if g_AK < -5
list mdate g_LA if g_LA < -5
list mdate g_MI if g_MI < -10

* dating HI and WV's worst non-2020 months (HI: 9/11? WV: ?)
list mdate g_HI if g_HI < -3 & !inrange(mdate, tm(2020m3), tm(2020m5))
list mdate g_WV if g_WV < -3 & !inrange(mdate, tm(2020m3), tm(2020m5))





* Systematic Version.
* worst month and when (for all) 
capture postutil clear
postfile minmo str2 state minval minmonth using "data/clean/state_minima.dta", replace

foreach s of local states {
    quietly summarize g_`s'
    local mv = r(min)
	* added float bc classic stata precision trap:
	* never test a flaot var for equality vs a computed val w/o wrapping it in float.
    quietly summarize mdate if g_`s' == float(`mv')
    post minmo ("`s'") (`mv') (r(min))
}
postclose minmo

preserve
use "data/clean/state_minima.dta", clear
format minmonth %tm
sort minmonth
list state minmonth minval, sep(0)
restore



* the ex-2020 hermit check- same block just for the new file.
* does WY keep the floor once 2020 is out, or do LA/AK take over?
preserve
use "data/clean/pairwise_corrs_ex2020.dta", clear
gen has_WY = (state1=="WY" | state2=="WY")
tabstat corr_val, by(has_WY) stat(mean min max n)
sort corr_val
list state1 state2 corr_val in 1/15
restore







* exports
capture mkdir output
graph export "output/hist_corr_full.png",   name(hist_full)   replace width(2000)
graph export "output/hist_corr_ex2020.png", name(hist_ex2020) replace width(2000)
graph export "output/pc1_vs_us.png",        name(pc1_vs_us)   replace width(2000)





