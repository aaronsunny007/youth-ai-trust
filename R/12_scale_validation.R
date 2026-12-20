# Measurement of perceived reliability (R1-R3) and verification confidence (V1-V3) (p8).
# Needs data/task/scale.csv: reader_id, R1..R3, V1..V3 coded 1-5, 6 = cannot judge. Run after comprehension testing.
source("R/00_setup.R"); library(psych); library(lavaan)
NBOOT <- 200   # analyst choice for the omega interval; raise for the final report
items <- c("R1", "R2", "R3", "V1", "V2", "V3")
s <- read_csv("data/task/scale.csv", col_types = cols(reader_id = "c", .default = "d"), progress = FALSE)

# item distributions first: ceiling/floor clustering and "cannot judge" (missing context) are reported before any model
dist <- bind_rows(lapply(items, function(i) tibble(item = i, n = sum(!is.na(s[[i]])),
  cannot_judge = sum(s[[i]] == 6, na.rm = TRUE), pct_1 = mean(s[[i]][s[[i]] %in% 1:5] == 1),
  pct_5 = mean(s[[i]][s[[i]] %in% 1:5] == 5), mean = mean(s[[i]][s[[i]] %in% 1:5]))))
write_csv(dist, file.path(OUT, "scale_item_distributions.csv"))
s[items] <- lapply(s[items], function(x) replace(x, !x %in% 1:5, NA))

set.seed(SEED)
dev <- sample(nrow(s), floor(nrow(s) / 2)); dv <- as.data.frame(s[dev, items]); ho <- as.data.frame(s[-dev, items])   # development / holdout

# EFA on polychoric correlations, parallel analysis, oblique rotation (development sample)
pa  <- fa.parallel(dv, cor = "poly", fa = "fa", plot = FALSE)
efa <- fa(dv, nfactors = max(2, pa$nfact), cor = "poly", rotate = "oblimin", fm = "minres")
capture.output(print(pa$nfact), print(efa$loadings, cutoff = 0), print(efa$Phi), file = file.path(OUT, "scale_efa.txt"))

# CFA with ordered indicators in the holdout: one factor versus two correlated factors
m1 <- "g =~ R1 + R2 + R3 + V1 + V2 + V3"
m2 <- "rel =~ R1 + R2 + R3\n ver =~ V1 + V2 + V3"
c1 <- cfa(m1, data = ho, ordered = items); c2 <- cfa(m2, data = ho, ordered = items)
fm <- c("chisq.scaled", "df.scaled", "pvalue.scaled", "cfi.scaled", "tli.scaled", "rmsea.scaled", "srmr")
fits <- rbind(one_factor = fitMeasures(c1, fm), two_factor = fitMeasures(c2, fm))
write.csv(fits, file.path(OUT, "scale_cfa_fit.csv"))
omega <- function(fit) {   # per factor: (sum l)^2 / ((sum l)^2 + sum(1 - l^2)), standardised loadings
  l <- standardizedSolution(fit) %>% filter(op == "=~")
  tapply(l$est.std, l$lhs, function(x) sum(x)^2 / (sum(x)^2 + sum(1 - x^2)))
}
# resample first: lavaan evaluates a data expression lazily, which made every draw identical
boot_omega <- function() { bs <- ho[sample(nrow(ho), replace = TRUE), ]; omega(cfa(m2, data = bs, ordered = items)) }
bt <- replicate(NBOOT, tryCatch(boot_omega(),
                                error = function(e) c(rel = NA, ver = NA), warning = function(w) c(rel = NA, ver = NA)))
om <- tibble(factor = names(omega(c2)), omega = as.numeric(omega(c2)),
             lo = apply(bt, 1, quantile, 0.025, na.rm = TRUE), hi = apply(bt, 1, quantile, 0.975, na.rm = TRUE),
             boot_ok = rowSums(!is.na(bt)))
capture.output(print(standardizedSolution(c2)), print(lavTestLRT(c1, c2)), print(om),
               print(resid(c2, type = "cor")$cov), file = file.path(OUT, "scale_cfa_detail.txt"))
write_csv(om, file.path(OUT, "scale_omega.csv"))
message("SEM is not run here: reviewers decide from item distributions, fit, loadings, cross-loadings and omega ",
        "whether a structural model is defensible. Reliability alone cannot validate the interpretation.")
