* 09_synth_harvest.do
* Stage 9 harvest: era ratios 246/66 per panel and camera; bands across panels; real values overlaid;
* planted-pair recovery. Outputs data/synth/synth_gates.dta, synth_results.dta, synth_planted.dta.
* Gate (amendment #2) applies to the zero-link arm; the planted arm is the gated base plus links and is exempt.
clear all
* Run from the project root: the repository root, the folder that contains code/.
capture log close sh
log using code/09_synth_harvest.log, replace text name(sh)

local RZERO = 51
local RPL   = 5

* ---------- gates, recomputed from the panel files ----------
capture postutil clear
postfile gates str7 arm int R double meanr2 double vus byte pass using data/synth/synth_gates.dta, replace
foreach arm in zero planted {
    local RMAX = cond("`arm'" == "zero", `RZERO', `RPL')
    forvalues R = 1/`RMAX' {
        capture confirm file data/synth/panel_`arm'_`R'.dta
        if _rc continue
        quietly use data/synth/panel_`arm'_`R'.dta, clear
        unab states : AL - WY
        quietly gen byte fp = inrange(mdate, tm(2020m3), tm(2021m1))
        local sumr2 = 0
        foreach s of local states {
            quietly regress g_`s' g_US if !fp
            local sumr2 = `sumr2' + e(r2)
        }
        quietly summarize g_US if !fp & !missing(g_US)
        local vus = r(Var)
        local mr2 = `sumr2' / 50
        local pass = inrange(`mr2', 0.381, 0.481) & inrange(`vus', 0.0233, 0.0388)
        if "`arm'" == "planted" local pass = 1
        post gates ("`arm'") (`R') (`mr2') (`vus') (`pass')
    }
}
postclose gates
use data/synth/synth_gates.dta, clear
display _newline "=== gates (planted arm exempt; its values reported) ==="
tabulate arm pass
list if !pass | arm == "planted", noobs

* ---------- per-panel, per-camera statistics ----------
capture program drop stats3
program define stats3
    bysort camera wid (pval): gen long i = _n
    bysort camera wid: gen long m = _N
    gen byte ok = (pval <= 0.05 * i / m)
    gen long ibh = cond(ok, i, 0)
    gen byte n05 = (pval < 0.05)
    gen byte n01 = (pval < 0.01)
    collapse (p50) f50 = fstat (p90) f90 = fstat (p99) f99 = fstat (sum) n05 n01 (max) nbh = ibh, by(camera wid)
end

capture postutil clear
postfile res str7 arm int R str5 camera double r50 double r90 double r99 double rn05 long n05_66 long n05_246 long nbh_66 long nbh_246 long n01_66 long n01_246 using data/synth/synth_results.dta, replace
foreach arm in zero planted {
    local RMAX = cond("`arm'" == "zero", `RZERO', `RPL')
    forvalues R = 1/`RMAX' {
        capture confirm file data/synth/sedges_`arm'_`R'.dta
        if _rc continue
        quietly use data/synth/sedges_`arm'_`R'.dta, clear
        quietly stats3
        foreach cam in cl resid {
            foreach v in f50 f90 f99 n05 n01 nbh {
                quietly summarize `v' if camera == "`cam'" & wid == 66
                local `v'66 = r(mean)
                quietly summarize `v' if camera == "`cam'" & wid == 246
                local `v'246 = r(mean)
            }
            post res ("`arm'") (`R') ("`cam'") (`f50246'/`f5066') (`f90246'/`f9066') (`f99246'/`f9966') (`n05246'/`n0566') (`n0566') (`n05246') (`nbh66') (`nbh246') (`n0166') (`n01246')
        }
    }
}
postclose res

* ---------- bands across passing zero-link panels, real values beside ----------
use data/synth/synth_results.dta, clear
merge m:1 arm R using data/synth/synth_gates.dta, nogenerate keepusing(pass)
keep if pass
display _newline "=== zero-link panels: era ratios 246/66; 5th / 50th / 95th percentiles across panels ==="
display "real classical (Stage 5): p50 2.02  p90 1.75  p99 1.60 ; naive-count ratio 1088/409 = 2.66"
display "real resid     (Stage 5): p50 1.22  p90 1.21  p99 1.15 ; naive-count ratio  397/243 = 1.63"
foreach cam in cl resid {
    display _newline "--- camera `cam' ---"
    foreach v in r50 r90 r99 rn05 {
        quietly summarize `v' if arm == "zero" & camera == "`cam'", detail
        display "  `v' : " %6.3f r(p5) "  " %6.3f r(p50) "  " %6.3f r(p95) "   (n = " r(N) ")"
    }
    display "  counts, median across panels (5th, 95th):"
    foreach v in n05_66 n05_246 nbh_66 nbh_246 n01_66 n01_246 {
        quietly summarize `v' if arm == "zero" & camera == "`cam'", detail
        display "    `v' : " %7.1f r(p50) "  (" %7.1f r(p5) ", " %7.1f r(p95) ")"
    }
}
display _newline "real counts, naive / BH / backbone:  classical 66: 409 / 37 / 151 ; 246: 1088 / 716 / 611"
display "                                     resid     66: 243 /  4 /  80 ; 246:  397 /  12 / 137"

* ---------- planted panels: recovery of the 100 planted pairs ----------
capture postutil clear
postfile pl int R str5 camera int wid double share_nbh double share_n05 long false_nbh using data/synth/synth_planted.dta, replace
forvalues R = 1/`RPL' {
    quietly use data/synth/sedges_planted_`R'.dta, clear
    quietly bysort camera wid (pval): gen long i = _n
    quietly bysort camera wid: gen long m = _N
    quietly gen byte ok = (pval <= 0.05 * i / m)
    quietly gen long ibh = cond(ok, i, 0)
    quietly bysort camera wid: egen long kbh = max(ibh)
    quietly gen byte cert = (i <= kbh)
    quietly gen byte n05 = (pval < 0.05)
    quietly merge m:1 src dst using data/synth/planted_`R'.dta, keep(master match)
    quietly gen byte planted = (_merge == 3)
    foreach cam in cl resid {
        foreach w in 66 246 {
            quietly summarize cert if camera == "`cam'" & wid == `w' & planted
            local sc = r(mean)
            quietly summarize n05 if camera == "`cam'" & wid == `w' & planted
            local sn = r(mean)
            quietly count if camera == "`cam'" & wid == `w' & !planted & cert
            post pl (`R') ("`cam'") (`w') (`sc') (`sn') (r(N))
        }
    }
}
postclose pl
use data/synth/synth_planted.dta, clear
display _newline "=== planted panels: share of the 100 planted pairs certified (BH) / naive; false certified among the 2,350 others ==="
list, noobs sep(4)
display "power gate: share_nbh >= 0.80 in wid 66, camera cl"
log close sh
