# Verification task (p7, p6): analysed as assigned. Needs data/task/responses.csv (see instruments/data_dictionary.csv).
source("R/00_setup.R"); library(lme4)
MIN_CLAIMS_RANDOM <- 20   # analyst choice: distinct claims needed for a claim random intercept. Record in docs/research_log.md.
r <- read_csv("data/task/responses.csv", col_types = cols(.default = "c"), progress = FALSE) %>%
  mutate(across(c(source_visit, confidence, trust, withdrawn), as.numeric), withdrawn = coalesce(withdrawn, 0),
         arm = factor(arm, levels = c("list", "inline")),
         correct = as.numeric(!is.na(response) & !is.na(passage) & response == claim_key & passage == key_passage))
# withdrawals are logged apart from unsure answers; a visit without the right answer counts as a visit only
flow <- r %>% group_by(arm) %>% summarise(readers = n_distinct(reader_id), claims = n(),
  withdrawn_readers = n_distinct(reader_id[withdrawn == 1]), unsure = sum(response == "unsure" & withdrawn == 0, na.rm = TRUE),
  visit_only = sum(source_visit == 1 & correct == 0 & withdrawn == 0, na.rm = TRUE), correct = sum(correct[withdrawn == 0]))
write_csv(flow, file.path(OUT, "task_flow.csv"))
r <- filter(r, withdrawn == 0)

# primary: reader-level accuracy (four claims per reader), difference in percentage points, Welch interval
rd <- r %>% group_by(reader_id, arm) %>% summarise(acc = mean(correct), .groups = "drop")
tt <- t.test(acc ~ arm, data = rd)
RES <- c(task.acc_list = 100 * tt$estimate[[1]], task.acc_inline = 100 * tt$estimate[[2]],
         task.diff_pp = 100 * (tt$estimate[[2]] - tt$estimate[[1]]),
         task.lo_pp = -100 * tt$conf.int[[2]], task.hi_pp = -100 * tt$conf.int[[1]])

# multilevel: reader (and claim) random intercepts; story indicators when claims are few
crossed <- n_distinct(r$claim_id) >= MIN_CLAIMS_RANDOM
fx   <- if (crossed) correct ~ arm else correct ~ arm + factor(story_id)
form <- if (crossed) correct ~ arm + (1 | reader_id) + (1 | claim_id) else correct ~ arm + factor(story_id) + (1 | reader_id)
fit  <- glmer(form, data = r, family = binomial)
ok   <- length(fit@optinfo$conv$lme4$messages) == 0 && !isSingular(fit)
vc   <- as.data.frame(VarCorr(fit))
v_r  <- vc$vcov[vc$grp == "reader_id"]; v_c <- if (crossed) vc$vcov[vc$grp == "claim_id"] else 0
icc  <- v_r / (v_r + v_c + pi^2 / 3)            # latent-scale ICC; claim variance joins the denominator when crossed

# model-based accuracy per arm, averaged over the observed covariates and integrated over the random effects
set.seed(SEED); zr <- rnorm(2000, 0, sqrt(v_r + v_c))
mp <- function(a) {
  eta <- predict(fit, newdata = mutate(r, arm = factor(a, levels = levels(r$arm))), re.form = NA)
  mean(plogis(outer(eta, zr, "+")))
}
p_list <- mp("list"); p_inline <- mp("inline")

# precision against a reader-clustered logit with the same fixed effects
gl <- glm(fx, data = r, family = binomial)
se_cl <- sqrt(sandwich::vcovCL(gl, cluster = r$reader_id)["arminline", "arminline"])
se_me <- summary(fit)$coefficients["arminline", "Std. Error"]

RES <- c(RES, task.p_list = 100 * p_list, task.p_inline = 100 * p_inline, task.diff_pp_model = 100 * (p_inline - p_list),
         task.or_inline = exp(fixef(fit)[["arminline"]]), task.var_reader = v_r, task.var_claim = v_c, task.icc = icc,
         task.converged = as.numeric(ok), task.crossed = as.numeric(crossed), task.se_mixed = se_me, task.se_cluster = se_cl,
         task.se_ratio = se_me / se_cl, task.withdrawn_readers = sum(flow$withdrawn_readers))
if (!ok) message("Mixed model did not converge cleanly or is singular: report this and simplify, keeping the original specification in the log.")
put_res("task", RES)
