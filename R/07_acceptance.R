# Acceptance tests (p13): every count and published estimate, for each language's export.
source("R/00_setup.R")
read_dir <- function(dir) bind_rows(lapply(list.files(dir, "^res_.*\\.csv$", full.names = TRUE), read_csv,
                                           col_types = "cd", na = c("", "NA", "."), progress = FALSE))
check <- function(dir, lang) {
  if (!dir.exists(dir) || !length(list.files(dir, "^res_"))) { message("No ", lang, " results in ", dir); return(NULL) }
  res <- read_dir(dir) %>% rename(got = value)
  want <- bind_rows(read_csv("config/expected.csv", col_types = "cddc", progress = FALSE),
                    read_csv("config/youth_published.csv", col_types = "cddc", progress = FALSE))
  out <- want %>% left_join(res, by = "id") %>% mutate(pass = !is.na(got) & abs(got - value) <= tol, language = lang)
  write_csv(out, file.path(dirname(dir), paste0("acceptance_", lang, ".csv")))
  message(lang, ": ", sum(out$pass), "/", nrow(out), " checks pass")
  if (any(!out$pass)) print(filter(out, !pass), n = Inf)
  out
}
r  <- check("output/r", "r")
st <- check("output/stata", "stata")
r2 <- check("output/r2", "r2")   # independent second R implementation (R/alt), a stand-in cross-check only
# --no-stata: Phase 1 closed with R + the independent R implementation (R/alt). A recorded protocol deviation, not the two-language check.
if ("--no-stata" %in% commandArgs(TRUE)) {
  if (is.null(r) || any(!r$pass) || is.null(r2) || any(!r2$pass)) stop("R and R-alt must both pass every check. See output/acceptance_*.csv", call. = FALSE)
  cmp <- read.csv("output/comparison_r_vs_r2.csv")   # written by R/08b_compare_r_alt.R, which stops on any DIFFER
  if (any(cmp$status %in% c("DIFFER", "only_one"))) stop("Run R/08b_compare_r_alt.R and clear every DIFFER first.", call. = FALSE)
  message("Phase 1 criteria met with two independent R implementations (no Stata; deviation recorded in docs/research_log.md).")
  quit(status = 0)
}
# --r-only: interim status while no Stata licence is available. The protocol's two-language criterion stays UNMET.
if ("--r-only" %in% commandArgs(TRUE)) {
  if (is.null(r) || any(!r$pass)) stop("R results fail acceptance. See output/acceptance_r.csv", call. = FALSE)
  if (!is.null(r2) && any(!r2$pass)) stop("R-alt results fail acceptance. See output/acceptance_r2.csv", call. = FALSE)
  message("R passes every check. Phase 1 is NOT complete: the Stata run and R-vs-Stata comparison are still required.")
  quit(status = 0)
}
if (is.null(r) || any(!r$pass) || is.null(st) || any(!st$pass))
  stop("Not ready to progress from Phase 1: both languages must meet every check. See output/acceptance_*.csv", call. = FALSE)
message("Phase 1 criteria met in both languages.")
