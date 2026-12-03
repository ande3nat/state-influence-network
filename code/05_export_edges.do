* 05_exprt_edges.do -- handoff of the sweep to Python:
*  ( classical, _robust, _hc3, _resid )

clear all
* Run from the project root: the repository root, the folder that contains code/.
use "data/clean/sweep_edges.dta", clear
describe
export delimited "output/05_sweep_edges.csv", replace



use "data/clean/sweep_edges.dta", clear
export delimited "output/05_sweep_edges.csv", replace

use "data/clean/sweep_edges_robust.dta", clear
export delimited "output/05_sweep_edges_robust.csv", replace



use "data/clean/sweep_edges_hc3.dta", clear
export delimited "output/05_sweep_edges_hc3.csv", replace



use "data/clean/sweep_edges_resid.dta", clear
export delimited "output/05_sweep_edges_resid.csv", replace