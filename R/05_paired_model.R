# Paired logistic model (p6): two rows per person; person-level clusters sum each person's two scores.
source("R/00_setup.R")
main <- filter(readRDS("data/derived/cohort.rds"), in_main)
long <- bind_rows(mutate(main, cr = 0, selected = facts), mutate(main, cr = 1, selected = creative))
stopifnot(nrow(long) == 2 * nrow(main), all(table(long$id) == 2))   # two records per person
fit <- glm(selected ~ cr * less + c2de + mode3, data = long, weights = wt, family = quasibinomial())
V <- sandwich::vcovCL(fit, cluster = long$id, type = "HC0", cadjust = TRUE)
RES <- c(coef_res("paired", coef(fit), sqrt(diag(V))),
         paired.rows = nrow(long),
         paired.neither = sum(main$facts == 0 & main$creative == 0),
         paired.facts_only = sum(main$facts == 1 & main$creative == 0),
         paired.creative_only = sum(main$facts == 0 & main$creative == 1),
         paired.both = sum(main$facts == 1 & main$creative == 1))
put_res("paired", RES)
