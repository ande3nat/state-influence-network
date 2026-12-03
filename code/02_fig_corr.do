* 02_fig_corr.do -- paper figure: pairwise correlation histograms, full vs ex-2020


clear all
* Run from the project root: the repository root, the folder that contains code/.
log using "code/02_fig_corr.log", replace text

use "data/clean/pairwise_corrs.dta", clear
describe
summarize

histogram corr, width(0.05) start(-1) fraction ///
    xlabel(-1(0.5)1) xtitle("pairwise correlation") ///
    title("Full sample") name(h1, replace)

use "data/clean/pairwise_corrs_ex2020.dta", clear
describe
summarize

histogram corr, width(0.05) start(-1) fraction ///
    xlabel(-1(0.5)1) xtitle("pairwise correlation") ///
    title("Excluding 2020m3-2020m5") name(h2, replace)

graph combine h1 h2, ycommon cols(2)
graph export "output/fig_corr_hist.pdf", replace

log close