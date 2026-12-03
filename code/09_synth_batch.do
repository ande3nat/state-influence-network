* 09_synth_batch.do
* Stage 9: generate and sweep 50 zero-link panels (R7) and 5 planted panels (positive control).
forvalues R = 1/50 {
    do code/09_synth_gen.do `R' zero
    do code/09_synth_sweep.do zero `R'
}
forvalues R = 1/5 {
    do code/09_synth_gen.do `R' planted
    do code/09_synth_sweep.do planted `R'
}