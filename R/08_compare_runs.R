# Compare exported summaries only; cleaned results are never passed between languages (p12).
source("R/00_setup.R")
rd <- function(dir) bind_rows(lapply(list.files(dir, "^res_.*\\.csv$", full.names = TRUE), read_csv,
                                     col_types = "cd", na = c("", "NA", "."), progress = FALSE))
a <- rd("output/r") %>% rename(r = value)
b <- rd("output/stata") %>% rename(stata = value)
# different estimators or conventions: compare assumptions and conclusions by hand, not by tolerance
info <- "^(chisq|ord|mnl|qualify|conf\\.coef\\.[0-9]|conf\\.se\\.[0-9])"
cmp <- full_join(a, b, by = "id") %>%
  mutate(abs_diff = abs(r - stata),
         status = case_when(is.na(r) | is.na(stata) ~ "only_one_language",
                            grepl(info, id) ~ "info_only",
                            abs_diff <= 1e-5 ~ "match", TRUE ~ "DIFFER"))
write_csv(cmp, "output/comparison_report.csv")
print(count(cmp, status))
if (any(cmp$status == "DIFFER")) {
  print(filter(cmp, status == "DIFFER"), n = Inf)
  stop("Investigate reference categories, weight handling and variance corrections before release.", call. = FALSE)
}
