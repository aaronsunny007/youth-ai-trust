* Youth survey (p3), analysed alone with the child-level weight.
quietly do stata/00_setup.do
global script "youth"
putinit

readraw "$raw_youth"
foreach k in id age aware fun images factual trust weight {
    confirm variable ${var_y_`k'}
}
isid ${var_y_id}
gen double wt = ${var_y_weight}
gen byte trust_h = ${var_y_trust} if inlist(${var_y_trust}, 1, 2, 3)
* unsure -> 4. The protocol says 97; this SPSS file codes Don't know as 4 (code_y_unsure in mapping.csv)
replace trust_h = 4 if inlist(${var_y_trust}, ${code_y_unsure})
gen byte facts = inlist(${var_y_factual}, ${code_y_selected}) if !missing(${var_y_factual})
gen byte fun = inlist(${var_y_fun}, ${code_y_selected}) if !missing(${var_y_fun})
gen byte images = inlist(${var_y_images}, ${code_y_selected}) if !missing(${var_y_images})
gen byte crea_u = (fun == 1 | images == 1) if !missing(fun) | !missing(images)
keep if !missing(trust_h) & wt > 0 & !missing(wt)
gen byte base = inlist(${var_y_age}, ${code_y_age_1317})
gen byte f1617 = base & inlist(${var_y_age}, ${code_y_age_1617})
gen byte bu = base & inlist(${var_y_aware}, ${code_y_aware_yes})
gen byte t_more = trust_h == 1
gen byte t_same = trust_h == 2
gen byte t_less = trust_h == 3
gen byte t_unsure = trust_h == 4
svyset _n [pw=wt]

quietly count if base
putres youth.base_n `r(N)'
quietly count if f1617
putres youth.n1617 `r(N)'
foreach g in base f1617 {
    local pre = cond("`g'" == "base", "youth", "youth1617")
    quietly svy, subpop(`g'): mean t_more t_same t_less t_unsure
    matrix b = e(b)
    matrix V = e(V)
    local j = 0
    foreach c in more same less unsure {
        local ++j
        putres `pre'.a4.`c'.pct `=100*b[1,`j']'
        putres `pre'.a4.`c'.se `=100*sqrt(V[`j',`j'])'
    }
}
foreach p in facts fun images crea_u {
    gen byte pp_`p' = (`p' == 1)
    quietly svy, subpop(bu): mean pp_`p'
    putres youth.`p'.share `=100*_b[pp_`p']'
    gen byte sel_`p' = bu & `p' == 1
    gen byte uns_`p' = bu & `p' == 0
    foreach s in sel uns {
        local sfx = cond("`s'" == "sel", 1, 0)
        quietly count if `s'_`p'
        local cnt = r(N)
        quietly svy, subpop(`s'_`p'): mean t_less
        putres youth.less.`p'`sfx'.n `cnt'
        putres youth.less.`p'`sfx'.pct `=100*_b[t_less]'
        putres youth.less.`p'`sfx'.se `=100*_se[t_less]'
    }
}
