# Weighted estimates (p4): unsure answers stay in the denominator; counts are unweighted.
source("R/00_setup.R")
d <- readRDS("data/derived/cohort.rds") %>% filter(in_elig, wok) %>%
  mutate(t_more = as.numeric(trust_h == 1), t_same = as.numeric(trust_h == 2),
         t_less = as.numeric(trust_h == 3), t_unsure = as.numeric(trust_h == 4),
         g_facts1 = in_w & facts %in% 1, g_facts0 = in_w & facts %in% 0,
         g_creative1 = in_w & creative %in% 1, g_creative0 = in_w & creative %in% 0)

RES <- c(young.n_w = sum(d$in_1624))
for (k in c("more", "same", "less", "unsure")) {
  m <- dom_mean(d, paste0("t_", k), "in_1624")
  RES <- c(RES, setNames(c(100 * m[["est"]], 100 * m[["se"]]), paste0("young.", k, c(".pct", ".se"))))
}
RES["age2534.less.pct"] <- 100 * dom_mean(d, "t_less", "in_2534")[["est"]]

# p4 CIs reproduce with a t quantile on (analysis sample - 1) df, not 1.96 (checked on all four subgroups)
q975 <- qt(0.975, sum(d$in_main) - 1)
pct <- list()
for (g in c("facts1", "facts0", "creative1", "creative0")) {
  m <- dom_mean(d, "t_less", paste0("g_", g)); p <- 100 * m[["est"]]; s <- 100 * m[["se"]]
  pct[[g]] <- p
  RES <- c(RES, setNames(c(sum(d[[paste0("g_", g)]]), p, s, p - q975 * s, p + q975 * s),
                         paste0("sub.", g, c(".n", ".pct", ".se", ".lo", ".hi"))))
}
RES["sub.diff_facts"] <- pct$facts0 - pct$facts1   # descriptive only

# design-adjusted chi-square of purpose by trust category; weighted cell % with unweighted counts
users <- d %>% filter(in_w) %>% mutate(tc = factor(trust_h))
dom <- svydesign(ids = ~1, weights = ~wt, data = d %>% mutate(tc = factor(trust_h), fa = factor(facts), cr = factor(creative))) %>%
  subset(in_w)
cells <- list()
for (p in c("facts", "creative")) {
  ch <- svychisq(as.formula(paste0("~", if (p == "facts") "fa" else "cr", " + tc")), dom)
  u <- filter(users, !is.na(.data[[p]]))
  n <- table(u[[p]], u$trust_h)
  w <- tapply(u$wt, list(u[[p]], u$trust_h), sum); w[is.na(w)] <- 0; w <- 100 * w / rowSums(w)
  RES <- c(RES, setNames(c(ch$p.value, ch$statistic, min(suppressWarnings(chisq.test(n)$expected))),
                         paste0("chisq.", p, c(".p", ".F", ".min_expected"))))
  cells[[p]] <- full_join(as.data.frame(n, responseName = "n"), as.data.frame(as.table(w), responseName = "weighted_pct"),
                          by = c("Var1", "Var2")) %>% mutate(purpose = p)
}
write_csv(bind_rows(cells) %>% rename(selected = Var1, trust_h = Var2), file.path(OUT, "survey_cells.csv"))
if (any(RES[c("chisq.facts.min_expected", "chisq.creative.min_expected")] < 5))
  message("Sparse expected counts (<5, a conventional flag): interpret the chi-square test with caution.")
put_res("survey", RES)
