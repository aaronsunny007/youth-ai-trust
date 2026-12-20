* Paired logistic model (p6): two rows per person; vce(cluster id) sums each person's two scores.
quietly do stata/00_setup.do
global script "paired"
putinit

use "data/derived/cohort_stata.dta", clear
keep if in_main
quietly count if facts == 0 & creative == 0
putres paired.neither `r(N)'
quietly count if facts == 1 & creative == 0
putres paired.facts_only `r(N)'
quietly count if facts == 0 & creative == 1
putres paired.creative_only `r(N)'
quietly count if facts == 1 & creative == 1
putres paired.both `r(N)'

expand 2
bysort id: gen byte cr = _n == 2
gen byte selected = cond(cr, creative, facts)
isid id cr
putres paired.rows `=_N'
logit selected i.cr##i.less i.c2de i.mode3 [pw=wt], vce(cluster id)
putcoefs paired
