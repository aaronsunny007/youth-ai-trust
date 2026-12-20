# Set up this machine: install missing R packages, then say what is ready and what is not. Safe to re-run.
# Usage: .\run.ps1 R\env_check.R
need <- c("dplyr", "tidyr", "readr", "haven", "survey", "sandwich", "nnet", "ordinal", "lme4", "psych", "lavaan", "quanteda")
miss <- setdiff(need, rownames(installed.packages()))
if (length(miss)) install.packages(miss, repos = "https://cloud.r-project.org")
still <- setdiff(need, rownames(installed.packages()))
raw <- c("data/raw/adult_2025.sav", "data/raw/youth_2025_26.sav")
m <- read.csv("config/mapping.csv", stringsAsFactors = FALSE)
stata <- nzchar(Sys.which("stata")) || nzchar(Sys.which("StataMP-64")) || nzchar(Sys.which("StataSE-64")) || nzchar(Sys.which("StataBE-64"))
chk <- c("R 4.1 or later"                       = getRversion() >= "4.1.0",
         "R packages installed"                 = !length(still),
         "Ofcom raw files in data/raw"          = all(file.exists(raw)),
         "config/mapping.csv fully VERIFIED"    = !any(m$status == "VERIFY"),
         "Stata found (needed for Phase 1 sign-off only)" = stata,
         "Optional: topicmodels (TOPICS=yes in R/13)" = "topicmodels" %in% rownames(installed.packages()))
print(data.frame(ready = ifelse(chk, "yes", "NO"), row.names = names(chk)))
if (length(still)) message("Could not install: ", paste(still, collapse = ", "))
quit(status = !all(chk[1:4]))
