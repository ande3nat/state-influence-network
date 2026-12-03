* 04d5_resid402_check.do
* Is resid > classical specific to wid 402, or to every footprint window?
* (Diagnostic behind correction #8; promoted from code/scratch on 17 Sep 2026.)
clear all
* Run from the project root: the repository root, the folder that contains code/.
capture log close rchk
log using code/04d5_resid402_check.log, replace text name(rchk)

use wid pval using data/clean/sweep_edges.dta, clear
gen byte naive = (pval < 0.05)
collapse (sum) n_classical = naive, by(wid)
tempfile tc
save `tc'

use wid pval using data/clean/sweep_edges_resid.dta, clear
gen byte naive = (pval < 0.05)
collapse (sum) n_resid = naive, by(wid)
merge 1:1 wid using `tc', nogenerate

gen double ratio = n_resid / n_classical
gen byte footprint = (wid >= 369)
gen byte full_fp   = (wid >= 379)

summarize ratio if !footprint
summarize ratio if footprint & !full_fp
summarize ratio if full_fp
list wid n_classical n_resid ratio if inrange(wid, 360, 444), noobs sep(10)

log close rchk
