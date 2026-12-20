* Primary model, alternatives, margins (p5, p13). The first block is the protocol's own specification.
quietly do stata/00_setup.do
global script "regression"
putinit

use "data/derived/cohort_stata.dta", clear
keep if in_main
isid id
assert _N == 391
assert wt > 0 & wt < .
assert !missing(mode3)

logit less i.facts i.creative i.c2de i.mode3 [pw=wt], vce(cluster id)
putcoefs primary
local all1 = 1
foreach v in facts creative c2de mode3 {
    if !(_b[1.`v'] - 1.96*_se[1.`v'] < 0 & _b[1.`v'] + 1.96*_se[1.`v'] > 0) local all1 = 0
}
putres primary.all_ci_include_1 `all1'
quietly margins, at(facts=(0 1))
matrix m = r(b)
putres adj.p_facts0 `=100*m[1,1]'
putres adj.p_facts1 `=100*m[1,2]'
putres adj.diff `=100*(m[1,2]-m[1,1])'

svyset id [pw=wt]
svy: logit less i.facts i.creative i.c2de i.mode3
putcoefs svyglm

* weighting and the 20 unsure answers
logit less i.facts i.creative i.c2de i.mode3, vce(cluster id)
putcoefs unweighted
local u = (_b[1.facts] - 1.96*_se[1.facts] < 0 & _b[1.facts] + 1.96*_se[1.facts] > 0)
use "data/derived/cohort_stata.dta", clear
keep if in_pg
logit less i.facts i.creative i.c2de i.mode3 [pw=wt], vce(cluster id)
putcoefs unsure_cmp
local c = (_b[1.facts] - 1.96*_se[1.facts] < 0 & _b[1.facts] + 1.96*_se[1.facts] > 0)
replace less = inlist(trust_h, 3, 4)
logit less i.facts i.creative i.c2de i.mode3 [pw=wt], vce(cluster id)
putcoefs unsure_low
local l = (_b[1.facts] - 1.96*_se[1.facts] < 0 & _b[1.facts] + 1.96*_se[1.facts] > 0)
putres alt.facts_ci_include_1 `=`u'*`c'*`l''

* multinomial: unsure as a fourth category, equal trust as reference
tabulate trust_h facts
svyset id [pw=wt]
svy: mlogit trust_h i.facts i.creative i.c2de i.mode3, baseoutcome(2)
putcoefs mnl

* ordinal: higher = more trust
use "data/derived/cohort_stata.dta", clear
keep if in_main
gen byte ord = 4 - trust_h
svyset id [pw=wt]
svy: ologit ord i.facts i.creative i.c2de i.mode3
putcoefs ord

* secondary: A5 added; one factual-use x social-grade interaction with margins by group
gen double conf = conf_raw if inlist(conf_raw, ${code_conf_valid})
logit less i.facts i.creative i.c2de i.mode3 i.conf [pw=wt], vce(cluster id)
putres conf.n `e(N)'
putcoefs conf
logit less i.facts##i.c2de i.creative i.mode3 [pw=wt], vce(cluster id)
putcoefs int
quietly margins facts#c2de
matrix m = r(b)
matrix V = r(V)
local j = 0
foreach a in 0 1 {
    foreach g in 0 1 {
        local ++j
        putres int.m.f`a'g`g' `=100*m[1,`j']'
        putres int.m_se.f`a'g`g' `=100*sqrt(V[`j',`j'])'
    }
}
quietly count if facts==0 & c2de==0 & less==0
local mc = r(N)
foreach a in 0 1 {
    foreach g in 0 1 {
        foreach y in 0 1 {
            quietly count if facts==`a' & c2de==`g' & less==`y'
            if r(N) < `mc' local mc = r(N)
        }
    }
}
putres int.min_cell `mc'

* when to qualify a result: sparse outcomes, influential weights
quietly summarize wt
putres qualify.max_w_over_mean `=r(max)/r(mean)'
