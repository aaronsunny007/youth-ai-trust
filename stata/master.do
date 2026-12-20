* Phases 1-2 in Stata, from the same untouched raw files and mapping.csv. Run from the project root:
*   stata -b do stata/master.do      (or run it from the Stata window with the working directory set to the project root)
capture mkdir "output"
capture mkdir "output/stata"
capture log close _all
log using "output/stata/master.log", replace text
display "Stata " c(stata_version) " | " c(current_date) " " c(current_time)
foreach s in 01_import_cohort 02_survey_estimates 03_regression 04_paired 05_youth {
    display _n "--- `s'"
    do "stata/`s'.do"
}
display _n "Stata run complete. Now run R/07_acceptance.R and R/08_compare_runs.R"
log close
