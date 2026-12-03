* 10_synth_batch_d500.do -- arm d with NEXTRA = 500 recession-only links, 20 panels (Stage 10, extension of R7)
forvalues R = 1/20 {
    do code/09_synth_gen_v2.do `R' d 500
    do code/09_synth_sweep.do d500 `R'
}
