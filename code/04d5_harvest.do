* 04d5_harvest.do
* Harvest check for dependent wild bootstrap output (B=99), one block per window.

capture log close harvest
log using code/04d5_harvest.log, replace text name(harvest)

* ---- wid 66 ----
use data/clean/boot_edges_w66.dta, clear
count
summarize p_boot f95
summarize f95, detail
count if p_boot <= 0.05
count if p_boot < 0.05

* ---- wid 246 ----
use data/clean/boot_edges_w246.dta, clear
count
summarize p_boot f95
summarize f95, detail
count if p_boot <= 0.05
count if p_boot < 0.05

* ---- wid 261 ----
use data/clean/boot_edges_w261.dta, clear
count
summarize p_boot f95
summarize f95, detail
count if p_boot <= 0.05
count if p_boot < 0.05

* ---- wid 402 ----
use data/clean/boot_edges_w402.dta, clear
count
summarize p_boot f95
summarize f95, detail
count if p_boot <= 0.05
count if p_boot < 0.05

* ---- wid 258 ----
use data/clean/boot_edges_w258.dta, clear
count
summarize p_boot f95
summarize f95, detail
count if p_boot <= 0.05
count if p_boot < 0.05

* ---- wid 262 ----
use data/clean/boot_edges_w262.dta, clear
count
summarize p_boot f95
summarize f95, detail
count if p_boot <= 0.05
count if p_boot < 0.05

* ---- wid 141 ----
use data/clean/boot_edges_w141.dta, clear
count
summarize p_boot f95
summarize f95, detail
count if p_boot <= 0.05
count if p_boot < 0.05

* ---- wid 364 ----
use data/clean/boot_edges_w364.dta, clear
count
summarize p_boot f95
summarize f95, detail
count if p_boot <= 0.05
count if p_boot < 0.05

log close harvest
