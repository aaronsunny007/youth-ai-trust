* Independent look at the measurement model (p8, p12). Different estimators from R/12 (Pearson EFA, ordinal gsem):
* compare assumptions and substantive conclusions by hand, not digit by digit.
quietly do stata/00_setup.do
import delimited using "data/task/scale.csv", clear
foreach v in r1 r2 r3 v1 v2 v3 {
    replace `v' = . if !inrange(`v', 1, 5)
}
factor r1 r2 r3 v1 v2 v3, ml factors(2)
rotate, oblimin
gsem (Rel -> r1 r2 r3, ologit) (Ver -> v1 v2 v3, ologit), latent(Rel Ver) cov(Rel*Ver)
estat ic
