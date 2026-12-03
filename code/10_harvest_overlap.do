* 10_harvest_overlap.do -- Stage 12 Block 4: exact entry/exit decomposition of the density series.
* overlap window j = the 119 months shared by locked windows j and j+1.
*   exit_j  = N(overlap j) - N(locked j)      : effect of the month leaving, with the entering month absent
*   entry_j = N(locked j+1) - N(overlap j)    : effect of the month entering, with the leaving month already gone
* Their sum is N(j+1) - N(j) exactly. The step is dated by wend of window j+1 (the entering month).
clear all
* Run from the project root: the repository root, the folder that contains code/.
capture log close ho
log using code/10_harvest_overlap.log, replace text name(ho)

capture program drop counts
program define counts
    args infile outname
    use wid pval using `infile', clear
    bysort wid (pval): gen long i = _n
    bysort wid: gen long m = _N
    gen byte ok = (pval <= 0.05 * i / m)
    gen long ibh = cond(ok, i, 0)
    gen byte n05 = (pval < 0.05)
    collapse (sum) n05 (max) nbh = ibh, by(wid)
    rename n05 `outname'05
    rename nbh `outname'bh
end

counts data/clean/sweep_edges.dta L
tempfile locked
save `locked'
counts data/clean/sweep_edges_ov.dta O
merge 1:1 wid using `locked', nogenerate
merge 1:1 wid using data/clean/sweep_windows.dta, nogenerate keepusing(wend)
tsset wid
* effects for the step from window j to j+1
gen exit05  = O05 - L05
gen entry05 = F.L05 - O05
gen exitbh  = Obh - Lbh
gen entrybh = F.Lbh - Obh
gen dn05    = F.L05 - L05
gen dnbh    = F.Lbh - Lbh
gen int mentry = wend + 1
format mentry %tm
drop if missing(entry05)
assert abs(exit05 + entry05 - dn05) < 1e-6
assert abs(exitbh + entrybh - dnbh) < 1e-6
display "check: exit + entry = delta N in every step (both tiers)"
keep wid wend mentry L05 O05 Lbh Obh exit05 entry05 exitbh entrybh
save data/clean/entry_exit.dta, replace

* --- summaries ---
gen byte nber = inrange(mentry, tm(1990m7), tm(1991m3)) | inrange(mentry, tm(2001m3), tm(2001m11)) | ///
                inrange(mentry, tm(2007m12), tm(2009m6)) | inrange(mentry, tm(2020m2), tm(2020m4))
display _newline "=== entry effect by regime of the entering month ==="
tabstat entry05 entrybh exit05 exitbh, by(nber) statistics(mean sd p50 min max n) format(%8.2f)
display _newline "=== entry effects in the 18 months around each NBER peak (entering month = mentry) ==="
foreach pk in 1990m7 2001m3 2007m12 2020m2 {
    display _newline "peak `pk'"
    list mentry entry05 entrybh exit05 exitbh if inrange(mentry, tm(`pk') - 6, tm(`pk') + 12), noobs sep(0)
}
display _newline "=== ten largest naive entry effects ==="
gsort -entry05
list mentry entry05 entrybh L05 in 1/10, noobs
display _newline "=== ten largest certified entry effects ==="
gsort -entrybh
list mentry entrybh entry05 Lbh in 1/10, noobs
display _newline "=== ten most negative naive exit effects ==="
gsort exit05
list mentry exit05 exitbh in 1/10, noobs
sort wid
* --- figure ---
quietly summarize entry05
local top = r(max)
quietly summarize exit05
local bot = r(min)
gen shade = cond(nber, `top', 0)
gen shade2 = cond(nber, `bot', 0)
twoway (area shade mentry, color(gs13)) (area shade2 mentry, color(gs13)) ///
       (line entry05 mentry, lcolor(navy) lwidth(medthick)) (line exit05 mentry, lcolor(maroon) lwidth(medthick)) ///
       , legend(order(3 "entry effect (naive count)" 4 "exit effect (naive count)") size(medium) cols(1) ring(0) position(11)) ///
       xtitle("month entering the window", size(medlarge)) ytitle("change in naive edge count", size(medlarge)) ///
       xlabel(360(60)780, format(%tmCY) labsize(medium)) ylabel(, labsize(medium)) yline(0, lcolor(gs8)) ///
       title("Exact entry and exit effects, T = 120, NBER months shaded", size(medlarge)) graphregion(color(white))
graph export output/fig_entry_exit.pdf, replace
log close ho