* 02_tab_desc_body.do -- body data table: the five least and five most volatile states, plus the US (mean, sd, min, max)
clear all
* Run from the project root: the repository root, the folder that contains code/.
use data/clean/states_monthly.dta, clear
unab states : AL - WY
capture postutil clear
postfile st str2 state double mu sd mn mx using output/desc_rows.dta, replace
local sl `states' US
foreach s of local sl {
    quietly summarize g_`s'
    post st ("`s'") (r(mean)) (r(sd)) (r(min)) (r(max))
}
postclose st
use output/desc_rows.dta, clear
gen byte us = (state == "US")
gsort us sd
gen rank = _n if !us
keep if rank <= 5 | rank >= 46 | us
file open t using output/tab_desc_body.tex, write replace
file write t "\begin{tabular}{llrrrr}" _n
file write t "\toprule" _n
file write t " & state & mean & sd & min & max \\" _n
file write t "\midrule" _n
local prev = ""
forvalues i = 1/`=_N' {
    local grp = cond(us[`i'], "", cond(rank[`i'] <= 5, "least volatile", "most volatile"))
    if "`grp'" == "most volatile" & "`prev'" == "least volatile" file write t "\addlinespace" _n
    if us[`i'] file write t "\midrule" _n
    local lab = cond("`grp'" != "`prev'", "`grp'", "")
    file write t "`lab' & " (state[`i']) " & " %6.2f (mu[`i']) " & " %6.2f (sd[`i']) " & " %7.2f (mn[`i']) " & " %6.2f (mx[`i']) " \\" _n
    local prev = "`grp'"
}
file write t "\bottomrule" _n
file write t "\end{tabular}" _n
file close t
type output/tab_desc_body.tex