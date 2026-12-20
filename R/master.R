# Phases 1-2: reproduce the adult survey and compare the youth survey, from untouched raw files.
# Run from the project root in a fresh session:  Rscript R/master.R
dir.create("output/r", recursive = TRUE, showWarnings = FALSE)
log <- file("output/r/master.log", "wt"); sink(log, split = TRUE); sink(log, type = "message")
on.exit({ sink(type = "message"); sink(); close(log) })
source("R/00_setup.R")
cat("Seed", SEED, "| started", format(Sys.time()), "\n")
if (file.exists("renv.lock")) renv::status()
for (s in c("01_import_inspect", "02_cohort", "03_survey_estimates", "04_regression", "05_paired_model", "06_youth_survey")) {
  cat("\n---", s, "\n"); source(file.path("R", paste0(s, ".R")), echo = FALSE)
}
writeLines(capture.output(sessionInfo()), "output/r/sessionInfo.txt")   # package versions; run renv::snapshot() once to lock them
cat("\nR run complete. Now run stata/master.do, then Rscript R/07_acceptance.R and R/08_compare_runs.R\n")
