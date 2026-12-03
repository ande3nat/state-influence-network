* 10_synth_batch.do
* Stage 10, R7: three era-dependent synthetic arms, 20 panels each, Stage-9 sweep on wids 66 and 246.
foreach arm in a b c {
    forvalues R = 1/20 {
        do code/09_synth_gen_v2.do `R' `arm'
        do code/09_synth_sweep.do `arm' `R'
    }
}
