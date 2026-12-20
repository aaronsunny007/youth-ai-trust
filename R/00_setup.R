# Shared setup, sourced by every numbered script. Run from the project root.
suppressPackageStartupMessages({
  library(dplyr); library(tidyr); library(readr); library(haven)
  library(survey); library(sandwich)
})
SEED <- 20261219L   # recorded in docs/research_log.md
OUT  <- "output/r"
# data/task, interaction and delphi stay empty until data collection
for (p in c(OUT, "data/derived", "data/task", "data/interaction", "data/delphi")) dir.create(p, recursive = TRUE, showWarnings = FALSE)

# ---- mapping: raw field names and codes, gated until the analyst confirms them ----
.map <- NULL
cfg <- function(k) {
  if (is.null(.map)) {
    m <- read_csv("config/mapping.csv", col_types = "ccc", progress = FALSE)
    bad <- m$key[m$status == "VERIFY"]
    if (length(bad))
      stop("Confirm these config/mapping.csv rows against the respondent key and question labels, ",
           "then set status to VERIFIED: ", paste(bad, collapse = ", "), call. = FALSE)
    .map <<- m
  }
  v <- .map$value[.map$key == k]
  stopifnot(length(v) == 1)
  v
}
codes <- function(k) as.numeric(strsplit(cfg(k), ",")[[1]])

read_raw <- function(path) {   # raw files are read-only; names upper-cased in both languages
  d <- switch(tolower(tools::file_ext(path)),
              sav = read_sav(path), dta = read_dta(path),
              csv = read_csv(path, show_col_types = FALSE),
              stop("Unsupported raw file type: ", path))
  names(d) <- toupper(names(d))
  d
}
num <- function(x) as.numeric(zap_labels(x))
avars <- function() sapply(c("id", "module", "age", "aiuse", "factual", "creative", "purposedk", "trust", "conf",
                             "weight", "grade", "mode"), function(k) cfg(paste0("var_", k)))

# ---- results are id,value files so R and Stata exports compare line by line ----
put_res <- function(script, res) {
  stopifnot(is.numeric(res), !is.null(names(res)), !anyDuplicated(names(res)))
  write_csv(tibble(id = names(res), value = trimws(formatC(unname(res), digits = 15, format = "g"))),
            file.path(OUT, paste0("res_", script, ".csv")))
}
coef_res <- function(prefix, b, se) {   # coefficient, SE, odds ratio and approximate 95% CI
  nm <- names(b); b <- unname(b); se <- unname(se)
  setNames(c(b, se, exp(b), exp(b - 1.96 * se), exp(b + 1.96 * se)),
           paste0(prefix, rep(c(".coef.", ".se.", ".or.", ".lo.", ".hi."), each = length(nm)), nm))
}

# average predicted probability with covariates set via ..., delta-method SE from V
avg_prob <- function(fit, V, data, ...) {
  X <- model.matrix(delete.response(terms(fit)), mutate(data, ...))
  p <- plogis(drop(X %*% coef(fit)))
  g <- colSums(data$wt * p * (1 - p) * X) / sum(data$wt)
  c(est = weighted.mean(p, data$wt), se = sqrt(drop(t(g) %*% V %*% g)))
}

# weighted mean of y inside the domain flag, variance from the full design (as Stata subpop)
dom_mean <- function(d, y, flag) {
  d$yy <- d[[y]] * d[[flag]]; d$ff <- as.numeric(d[[flag]])
  r <- svyratio(~yy, ~ff, svydesign(ids = ~1, weights = ~wt, data = d))
  c(est = coef(r)[[1]], se = sqrt(drop(vcov(r))))
}

inspect_raw <- function(raw, vars, weight, file) {   # question labels, legal values, weight distribution
  tab <- setdiff(vars[names(vars) != "id"], weight)   # the respondent key is a text GUID, not tabulated
  writeLines(c(sprintf("rows: %d", nrow(raw)),
    unlist(lapply(tab, function(x) c(paste("==", x), capture.output(print(table(num(raw[[x]]), useNA = "ifany"))),
                                     "labels:", capture.output(print(attr(raw[[x]], "labels")))))),
    "== weight", capture.output(print(summary(num(raw[[weight]]))))), file)
}
