* 10_synth_harvest.do
* Stage 10, R7 arms a/b/c: era ratios 246/66 per panel and camera; 5th/50th/95th across the 20 panels
* of each arm; the real values and the Stage-9 zero-link band beside them.
* Output: data/synth/synth10_results.dta, code/10_synth_harvest.log
clear all
* Run from the project root: the repository root, the folder that contains code/.
capture log close s10
log using code/10_synth_harvest.log, replace text name(s10)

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
postfile res str7 arm int R str5 camera double r50 double r90 double r99 double rn05 double rnbh long n05_66 long n05_246 long nbh_66 long nbh_246 using data/synth/synth10_results.dta, replace
foreach arm in a a5 a10 d d500 b c {
    forvalues R = 1/20 {
        capture confirm file data/synth/sedges_`arm'_`R'.dta
        if _rc continue
        quietly use data/synth/sedges_`arm'_`R'.dta, clear
        quietly stats3
        foreach cam in cl resid {
            foreach v in f50 f90 f99 n05 nbh {
                quietly summarize `v' if camera == "`cam'" & wid == 66
                local `v'66 = r(mean)
                quietly summarize `v' if camera == "`cam'" & wid == 246
                local `v'246 = r(mean)
            }
            post res ("`arm'") (`R') ("`cam'") (`f50246'/`f5066') (`f90246'/`f9066') (`f99246'/`f9966') (`n05246'/`n0566') (cond(`nbh66' > 0, `nbh246'/`nbh66', .)) (`n0566') (`n05246') (`nbh66') (`nbh246')
        }
    }
}
postclose res
use data/synth/synth10_results.dta, clear

display _newline "real classical: p50 2.02  p90 1.75  p99 1.60 ; naive ratio 2.66 ; cert ratio 19.4 ; counts 66: 409/37, 246: 1088/716"
display "real resid    : p50 1.22  p90 1.21  p99 1.15 ; naive ratio 1.63 ; counts 66: 243/4, 246: 397/12"
display "Stage-9 zero-link bands (5th-95th): cl p50 0.91-1.10, naive 0.76-1.43 ; resid p50 0.95-1.06, naive 0.78-1.21"
foreach arm in a a5 a10 d d500 b c {
    foreach cam in cl resid {
        display _newline "--- arm `arm', camera `cam' : 5th / 50th / 95th across panels ---"
        foreach v in r50 r90 r99 rn05 rnbh {
            quietly summarize `v' if arm == "`arm'" & camera == "`cam'", detail
            display "  `v' : " %6.3f r(p5) "  " %6.3f r(p50) "  " %6.3f r(p95) "   (n = " r(N) ")"
        }
        foreach v in n05_66 n05_246 nbh_66 nbh_246 {
            quietly summarize `v' if arm == "`arm'" & camera == "`cam'", detail
            display "  `v' median " %7.1f r(p50) "  (" %7.1f r(p5) ", " %7.1f r(p95) ")"
        }
    }
}
log close s10
