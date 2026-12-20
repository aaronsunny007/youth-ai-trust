# Primary model and alternative specifications (p5, p13).
source("R/00_setup.R")
d <- readRDS("data/derived/cohort.rds")
main <- filter(d, in_main)
stopifnot(!anyDuplicated(main$id), all(is.finite(main$wt) & main$wt > 0), !anyNA(main$mode3))
f <- less ~ facts + creative + c2de + mode3
rob <- function(fit, data) sandwich::vcovCL(fit, cluster = data$id, type = "HC0", cadjust = TRUE)
inc1 <- function(res, pre, nm) as.numeric(all(res[paste0(pre, ".lo.", nm)] < 1 & res[paste0(pre, ".hi.", nm)] > 1))

# primary: weighted quasibinomial logit, respondent-level robust SE, weights fixed
fit <- glm(f, data = main, weights = wt, family = quasibinomial())
V <- rob(fit, main)
RES <- coef_res("primary", coef(fit), sqrt(diag(V)))
RES["primary.all_ci_include_1"] <- inc1(RES, "primary", c("facts", "creative", "c2de", "mode3"))
m1 <- avg_prob(fit, V, main, facts = 1); m0 <- avg_prob(fit, V, main, facts = 0)
RES <- c(RES, adj.p_facts1 = 100 * m1[["est"]], adj.p_facts0 = 100 * m0[["est"]],
         adj.diff = 100 * (m1[["est"]] - m0[["est"]]))
sg <- svyglm(f, design = svydesign(ids = ~id, weights = ~wt, data = main), family = quasibinomial())
RES <- c(RES, coef_res("svyglm", coef(sg), sqrt(diag(vcov(sg)))))

# weighting and the 20 unsure answers
unw <- glm(f, data = main, family = binomial())
RES <- c(RES, coef_res("unweighted", coef(unw), sqrt(diag(rob(unw, main)))))
alt <- function(prefix, data) {
  a <- glm(f, data = data, weights = wt, family = quasibinomial())
  coef_res(prefix, coef(a), sqrt(diag(rob(a, data))))
}
pg <- filter(d, in_pg)
RES <- c(RES, alt("unsure_cmp", mutate(pg, less = as.numeric(trust_h == 3))),     # unsure with equal/more
              alt("unsure_low", mutate(pg, less = as.numeric(trust_h %in% 3:4)))) # unsure with lower trust
RES["alt.facts_ci_include_1"] <- prod(sapply(c("unweighted", "unsure_cmp", "unsure_low"), inc1, res = RES, nm = "facts"))

# ordinal (less < equal < more), with exploratory proportional-odds check and category probabilities
main$ord <- factor(main$trust_h, levels = c(3, 2, 1), labels = c("less", "equal", "more"), ordered = TRUE)
ol <- svyolr(ord ~ facts + creative + c2de + mode3, design = svydesign(ids = ~id, weights = ~wt, data = main))
sl <- c("facts", "creative", "c2de", "mode3")
b <- ol$coefficients[sl]; z <- unname(ol$zeta)
RES <- c(RES, coef_res("ord", b, sqrt(diag(vcov(ol)))[seq_along(sl)]),   # slopes come first in vcov
         setNames(z, paste0("ord.coef.cut", seq_along(z))))
for (a in 0:1) {
  eta <- drop(as.matrix(mutate(main, facts = a)[sl]) %*% b)
  p1 <- plogis(z[1] - eta); p12 <- plogis(z[2] - eta)
  RES[paste0("ord.p", c("_less", "_equal", "_more"), "_facts", a)] <-
    100 * c(weighted.mean(p1, main$wt), weighted.mean(p12 - p1, main$wt), weighted.mean(1 - p12, main$wt))
}
capture.output(print(ordinal::nominal_test(ordinal::clm(ord ~ facts + creative + c2de + mode3, data = main))),
               file = file.path(OUT, "ordinal_proportional_odds_check.txt"))

# multinomial: unsure kept as a fourth category, equal trust as reference
pgm <- mutate(pg, tr = factor(trust_h, levels = c(2, 3, 1, 4), labels = c("equal", "less", "more", "unsure")))
write_csv(as.data.frame(table(trust = pgm$tr, facts = pgm$facts)), file.path(OUT, "trust_distribution_by_facts.csv"))
if (min(table(pgm$tr, pgm$facts)) < 5)
  message("Sparse cells in the multinomial model: report the distribution and limit fitted comparisons.")
mn <- nnet::multinom(tr ~ facts + creative + c2de + mode3, data = pgm, weights = wt, trace = FALSE)
cm <- coef(mn); sm <- summary(mn)$standard.errors
for (r in rownames(cm))
  RES <- c(RES, setNames(cm[r, ], paste0("mnl.coef.", r, ".", colnames(cm))),
                setNames(sm[r, ], paste0("mnl.se.", r, ".", colnames(cm))))

# secondary: A5 confidence added; one factual-use x social-grade interaction with margins by group
mc <- main %>% mutate(conf = factor(if_else(conf_raw %in% codes("code_conf_valid"), conf_raw, NA_real_))) %>%
  filter(!is.na(conf))
fc <- glm(update(f, . ~ . + conf), data = mc, weights = wt, family = quasibinomial())
RES <- c(RES, coef_res("conf", coef(fc), sqrt(diag(rob(fc, mc)))), conf.n = nrow(mc))
fi <- glm(less ~ facts * c2de + creative + mode3, data = main, weights = wt, family = quasibinomial())
Vi <- rob(fi, main)
RES <- c(RES, coef_res("int", coef(fi), sqrt(diag(Vi))))
for (a in 0:1) for (g in 0:1) {
  m <- avg_prob(fi, Vi, main, facts = a, c2de = g)
  RES[paste0("int.m.f", a, "g", g)] <- 100 * m[["est"]]; RES[paste0("int.m_se.f", a, "g", g)] <- 100 * m[["se"]]
}
RES["int.min_cell"] <- min(table(main$facts, main$c2de, main$less))

# when to qualify a result: sparse outcomes, influential weights, complete separation
RES["qualify.min_less_cell"]    <- min(table(main$facts, main$less))
RES["qualify.kish_neff"]        <- sum(main$wt)^2 / sum(main$wt^2)
RES["qualify.max_w_over_mean"]  <- max(main$wt) / mean(main$wt)
RES["qualify.separation"]       <- as.numeric(any(fitted(fit) < 1e-8 | fitted(fit) > 1 - 1e-8))
put_res("regression", RES)
