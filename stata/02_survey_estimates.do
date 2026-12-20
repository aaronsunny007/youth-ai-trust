* Weighted estimates (p4): svyset, subpop, unsure answers kept in the denominator.
quietly do stata/00_setup.do
global script "survey"
putinit

use "data/derived/cohort_stata.dta", clear
keep if in_elig & wok
svyset _n [pw=wt]
gen byte t_more = trust_h == 1
gen byte t_same = trust_h == 2
gen byte t_less = trust_h == 3
gen byte t_unsure = trust_h == 4

quietly count if in_1624
putres young.n_w `r(N)'
quietly svy, subpop(in_1624): mean t_more t_same t_less t_unsure
matrix b = e(b)
matrix V = e(V)
local j = 0
foreach c in more same less unsure {
    local ++j
    putres young.`c'.pct `=100*b[1,`j']'
    putres young.`c'.se `=100*sqrt(V[`j',`j'])'
}
quietly svy, subpop(in_2534): mean t_less
putres age2534.less.pct `=100*_b[t_less]'

gen byte g_facts1 = in_w & facts == 1
gen byte g_facts0 = in_w & facts == 0
gen byte g_creative1 = in_w & creative == 1
gen byte g_creative0 = in_w & creative == 0
* p4 CIs reproduce with a t quantile on (analysis sample - 1) df, not 1.96 (checked on all four subgroups)
quietly count if in_main
local q975 = invttail(r(N) - 1, 0.025)
foreach g in facts1 facts0 creative1 creative0 {
    quietly count if g_`g'
    local cnt = r(N)
    quietly svy, subpop(g_`g'): mean t_less
    local p_`g' = 100*_b[t_less]
    local s = 100*_se[t_less]
    putres sub.`g'.n `cnt'
    putres sub.`g'.pct `p_`g''
    putres sub.`g'.se `s'
    putres sub.`g'.lo `=`p_`g''-`q975'*`s''
    putres sub.`g'.hi `=`p_`g''+`q975'*`s''
}
putres sub.diff_facts `=`p_facts0'-`p_facts1''

* design-adjusted chi-square of purpose by trust category (weighted cell % via svy: tabulate, row)
foreach p in facts creative {
    quietly svy, subpop(in_w): tabulate `p' trust_h
    capture assert !missing(e(p_Pear), e(F_Pear))
    if _rc display as error "svy: tabulate did not store e(p_Pear)/e(F_Pear): run ereturn list and fix the names in this file"
    putres chisq.`p'.p `=e(p_Pear)'
    putres chisq.`p'.F `=e(F_Pear)'
}
