* 04d5_boot_partition.do
* Stage 12: split the 436 not-yet-bootstrapped windows across 12 launcher files for 12 Stata instances.
* Each launcher calls 04d5_bootstrap_v2.do (B=99, seed 20260914+wid, one file per window) with its list and a tag P01-P12.


clear all
* Run from the project root: the repository root, the folder that contains code/.
local done 66 141 246 258 261 262 364 402
numlist "1/444"
local allw `r(numlist)'
local todo : list allw - done
local n : word count `todo'
display "windows to run: `n'"
local per = ceil(`n' / 12)
forvalues k = 1/12 {
    local tag = string(`k', "%02.0f")
    local first = (`k' - 1) * `per' + 1
    local last  = min(`k' * `per', `n')
    local wl
    forvalues i = `first'/`last' {
        local w : word `i' of `todo'
        local wl `wl' `w'
    }
    file open f using "code/04d5_boot_part`tag'.do", write replace
    file write f "* launcher `tag': windows `wl'" _n
    file write f `"do code/04d5_bootstrap_v2.do "`wl'" P`tag'"' _n
    file close f
    display "P`tag': `wl'"
}