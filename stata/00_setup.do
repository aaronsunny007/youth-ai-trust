* Shared setup, run by every numbered do-file. Run from the project root.
version 16
set more off
global out "output/stata"
capture mkdir "output"
capture mkdir "$out"
capture mkdir "data/derived"

* mapping gate: raw names and codes stay unconfirmed until the analyst sets VERIFIED
preserve
import delimited using "config/mapping.csv", varnames(1) stringcols(_all) clear
quietly count if status == "VERIFY"
if r(N) > 0 {
    list key if status == "VERIFY", noobs
    display as error "Confirm these config/mapping.csv rows against the respondent key, then set status to VERIFIED"
    exit 459
}
forvalues i = 1/`=_N' {
    local k = key[`i']
    global `k' = value[`i']
}
restore

* raw files are read-only; names upper-cased in both languages
capture program drop readraw
program define readraw
    args path
    local ext = lower(substr("`path'", strrpos("`path'", ".") + 1, .))
    if "`ext'" == "dta" {
        use "`path'", clear
    }
    else if "`ext'" == "sav" {
        import spss using "`path'", clear
    }
    else {
        import delimited using "`path'", clear
    }
    rename *, upper
end

* results are id,value files so the two languages compare line by line
capture program drop putinit
program define putinit
    file open fhres using "$out/res_${script}.csv", write replace
    file write fhres "id,value" _n
    file close fhres
end
capture program drop putres
program define putres
    args id value
    file open fhres using "$out/res_${script}.csv", write append
    file write fhres "`id',`value'" _n
    file close fhres
end

* coefficient, SE, odds ratio and approximate 95% CI for each term of the last model
capture program drop putcoefs
program define putcoefs
    args pfx
    tempname b V
    matrix `b' = e(b)
    matrix `V' = e(V)
    local nm : colfullnames `b'
    local k = colsof(`b')
    forvalues j = 1/`k' {
        gettoken full nm : nm
        if regexm("`full'", "^(.*):(.*)$") {
            local eq = regexs(1)
            local t = regexs(2)
        }
        else {
            local eq ""
            local t "`full'"
        }
        if strpos("`t'", "b.") | strpos("`t'", "o.") continue
        local t = subinstr("`t'", "1.", "", .)
        local t = subinstr("`t'", "#", ":", .)
        if "`t'" == "_cons" local t "(Intercept)"
        if "`e(cmd)'" == "mlogit" local t "`eq'.`t'"
        local bb = `b'[1,`j']
        local ss = sqrt(`V'[`j',`j'])
        putres `pfx'.coef.`t' `bb'
        putres `pfx'.se.`t' `ss'
        putres `pfx'.or.`t' `=exp(`bb')'
        putres `pfx'.lo.`t' `=exp(`bb'-1.96*`ss')'
        putres `pfx'.hi.`t' `=exp(`bb'+1.96*`ss')'
    }
end
