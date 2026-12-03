use "data/clean/sweep_windows.dta", clear
format wstart wend %tm
list wid wstart wend Teff if inlist(wstart, tm(1985m1), tm(2000m1), tm(2012m1))

foreach w in 66 246 390 {
	use "data/clean/sweep_edges.dta", clear
	keep if wid == `w'
	gen sig_naive = (pval < 0.05)
	sort pval
	gen rank = _n
	gen bh_bar = (rank / _N) * 0.05
	gen under_bar = (pval <= bh_bar)
	egen cutoff_rank = max(rank * under_bar)
	gen sig_bh = (rank <= cutoff_rank)
	quietly count if sig_naive
	display "wid `w': naive " r(N) _continue
	quietly count if sig_bh
	display "  BH " r(N)
}

