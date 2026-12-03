* 10_synth_batch_d.do -- arm d (era-dependent link count), 20 panels (Stage 10, extension of R7)
forvalues R = 1/20 {
    do code/09_synth_gen_v2.do `R' d
    do code/09_synth_sweep.do d `R'
}
