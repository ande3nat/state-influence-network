* 10_synth_batch_delta.do -- arm a at delta = 5 and 10, 20 panels each (Stage 10, extension of R7 arm a)
foreach d in 5 10 {
    forvalues R = 1/20 {
        do code/09_synth_gen_v2.do `R' a `d'
        do code/09_synth_sweep.do a`d' `R'
    }
}
