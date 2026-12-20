* Import, inspect, harmonise and select (p4, p11).
quietly do stata/00_setup.do
global script "cohort"
putinit

readraw "$raw_adult"
foreach k in id module age aiuse factual creative purposedk trust conf weight grade mode {
    confirm variable ${var_`k'}
}
isid ${var_id}
assert !missing(${var_id})
describe, replace clear
export delimited using "$out/inspect_adult_describe.csv", replace
readraw "$raw_adult"
codebook ${var_age} ${var_aiuse} ${var_factual} ${var_creative} ${var_trust} ${var_conf} ${var_grade} ${var_mode} ${var_module}, compact
summarize ${var_weight}, detail

* harmonised fields; raw values stay in the file
gen double id = _n   // numeric id per person; the raw key (ZID_AUTO) is a unique text GUID, checked by isid above
gen double wt = ${var_weight}
gen double pdk = ${var_purposedk}
gen byte trust_h = ${var_trust} if inrange(${var_trust}, 1, 4)
gen byte less = (trust_h == 3) if !missing(trust_h)
gen byte facts = inlist(${var_factual}, ${code_selected}) if !missing(${var_factual})
gen byte creative = inlist(${var_creative}, ${code_selected}) if !missing(${var_creative})
gen byte c2de = inlist(${var_grade}, ${code_grade_c2de}) if inlist(${var_grade}, ${code_grade_c2de}, ${code_grade_abc1})
gen byte mode3 = inlist(${var_mode}, ${code_mode_inperson}) if inlist(${var_mode}, ${code_mode_inperson}, ${code_mode_online})
gen double conf_raw = ${var_conf}

gen byte wok = wt > 0 & !missing(wt)
gen byte in_moda = inlist(${var_module}, ${code_module_a})
gen byte in_elig = in_moda & !missing(trust_h)
gen byte in_1624 = in_elig & inlist(${var_age}, ${code_age_1624})
gen byte in_users = in_1624 & inlist(${var_aiuse}, ${code_aiuse_yes})
gen byte in_w = in_users & wok
* purpose known: both purposes answered and not "Don't know" to A3 (A3J); grade classified (not DK)
gen byte in_pg = in_w & !missing(facts, creative, c2de) & pdk != ${code_selected}
gen byte in_main = in_pg & inrange(trust_h, 1, 3)
gen byte in_2534 = in_elig & inlist(${var_age}, ${code_age_2534}) & wok

assert !missing(mode3) if in_main
isid id if in_main

local prev = _N
putres cohort.all.n `prev'
local names "module_a eligible age1624 ai_users weighted purpose_grade definite"
local flags "in_moda in_elig in_1624 in_users in_w in_pg in_main"
local n : word count `names'
forvalues j = 1/`n' {
    local nm : word `j' of `names'
    local fl : word `j' of `flags'
    quietly count if `fl'
    local cnt = r(N)
    putres cohort.`nm'.n `cnt'
    putres cohort.`nm'.removed `=`prev'-`cnt''
    local prev = `cnt'
}
keep id wt trust_h less facts creative c2de mode3 conf_raw wok in_*
save "data/derived/cohort_stata.dta", replace
