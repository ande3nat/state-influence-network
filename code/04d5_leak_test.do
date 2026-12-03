* 04d5_leak_test.do
* Does creating a new tempname matrix per pair slow later iterations?


clear all
capture log close leak
log using code/04d5_leak_test.log, replace text name(leak)
timer clear
forvalues r = 1/4 {
    timer on `r'
    forvalues i = 1/1000 {
        tempname M
        matrix `M' = J(99, 1, .)
        forvalues b = 1/99 {
            matrix `M'[`b', 1] = `b'
        }
    }
    timer off `r'
}
timer list
log close leak