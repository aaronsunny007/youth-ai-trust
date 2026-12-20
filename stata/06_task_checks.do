* Independent check of the verification-task contrast (p7, p12). Run after R/11_task_analysis.R; compare with output/r/res_task.csv.
quietly do stata/00_setup.do
global script "task"
putinit

import delimited using "data/task/responses.csv", stringcols(_all) clear
destring withdrawn source_visit, replace force
replace withdrawn = 0 if missing(withdrawn)
gen byte correct = (response == claim_key) & (passage == key_passage) & passage != ""
gen byte inl = arm == "inline"
drop if withdrawn == 1

* reader-level accuracy, Welch contrast in percentage points
preserve
collapse (mean) acc = correct, by(reader_id inl)
ttest acc, by(inl) unequal
local diff = r(mu_2) - r(mu_1)
local half = invttail(r(df_t), 0.025) * r(se)
putres task.acc_list `=100*r(mu_1)'
putres task.acc_inline `=100*r(mu_2)'
putres task.diff_pp `=100*`diff''
putres task.lo_pp `=100*(`diff'-`half')'
putres task.hi_pp `=100*(`diff'+`half')'
restore

* reader-clustered logit and the random-intercept logit (compare conclusions, not digits)
logit correct i.inl, vce(cluster reader_id)
putres task.se_cluster `=_se[1.inl]'
melogit correct i.inl || reader_id:
putres task.or_inline `=exp(_b[1.inl])'
putres task.var_reader `=exp(2*[lns1_1_1]_cons)'
