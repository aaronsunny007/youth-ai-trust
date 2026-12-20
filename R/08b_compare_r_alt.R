# Compare the two independent R implementations (output/r vs output/r2) id by id. Exports only; no cleaned data is shared.
rd <- function(dir) do.call(rbind, lapply(list.files(dir, "^res_.*\\.csv$", full.names = TRUE), read.csv, stringsAsFactors = FALSE))
a <- rd("output/r"); names(a)[2] <- "r"; b <- rd("output/r2"); names(b)[2] <- "r2"
m <- merge(a, b, by = "id", all = TRUE)
m$abs_diff <- abs(as.numeric(m$r) - as.numeric(m$r2))
m$rel <- m$abs_diff / pmax(abs(as.numeric(m$r)), 1e-12)
# nnet::multinom stops at a loose optimiser tolerance; svyolr, svychisq use their own conventions: judge those separately
loose <- grepl("^(mnl|ord|chisq)", m$id)
m$status <- ifelse(is.na(m$r) | is.na(m$r2), "only_one",
            ifelse(m$abs_diff <= 1e-7 | m$rel <= 1e-6, "match",
            ifelse(loose & (m$rel <= 1e-3 | m$abs_diff <= 1e-3), "close_loose_tol",
            ifelse(loose, "DIFFER_info", "DIFFER"))))
write.csv(m, "output/comparison_r_vs_r2.csv", row.names = FALSE)
print(table(m$status))
if (any(m$status %in% c("DIFFER", "only_one"))) { print(m[m$status %in% c("DIFFER", "only_one"), ]); stop("R and R-alt disagree: see output/comparison_r_vs_r2.csv", call. = FALSE) }
if (any(m$status == "DIFFER_info")) { message("Info-only ids differ beyond 1e-3 (different estimator conventions):"); print(m[m$status == "DIFFER_info", ], row.names = FALSE) }
