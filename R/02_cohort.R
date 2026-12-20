# Harmonised fields (raw values kept) and the p4 selection sequence.
source("R/00_setup.R")
raw <- read_raw(cfg("raw_adult")); v <- avars()
sel <- codes("code_selected")
chosen <- function(x) if_else(is.na(x), NA_real_, as.numeric(x %in% sel))   # unanswered stays NA

d <- tibble(
  id = seq_len(nrow(raw)),   # numeric id per person; the raw key (ZID_AUTO) is a unique text GUID checked in 01
  wt = num(raw[[v[["weight"]]]]), pdk = num(raw[[v[["purposedk"]]]]),
  module = num(raw[[v[["module"]]]]), age = num(raw[[v[["age"]]]]), aiuse = num(raw[[v[["aiuse"]]]]),
  trust_raw = num(raw[[v[["trust"]]]]), conf_raw = num(raw[[v[["conf"]]]]),
  fact_raw = num(raw[[v[["factual"]]]]), crea_raw = num(raw[[v[["creative"]]]]),
  grade_raw = num(raw[[v[["grade"]]]]), mode_raw = num(raw[[v[["mode"]]]])
) %>% mutate(
  trust_h  = if_else(trust_raw %in% 1:4, trust_raw, NA_real_),   # 1 more, 2 same, 3 less, 4 unsure
  less     = as.numeric(trust_h == 3),
  facts    = chosen(fact_raw),
  creative = chosen(crea_raw),
  c2de  = case_when(grade_raw %in% codes("code_grade_c2de") ~ 1, grade_raw %in% codes("code_grade_abc1") ~ 0),
  mode3 = case_when(mode_raw %in% codes("code_mode_inperson") ~ 1, mode_raw %in% codes("code_mode_online") ~ 0),
  wok      = !is.na(wt) & wt > 0,
  in_moda  = module %in% codes("code_module_a"),
  in_elig  = in_moda & !is.na(trust_h),
  in_1624  = in_elig & age %in% codes("code_age_1624"),
  in_users = in_1624 & aiuse %in% codes("code_aiuse_yes"),
  in_w     = in_users & wok,
  # purpose known: both purposes answered and the respondent did not answer "Don't know" to A3 (A3J); grade classified (not DK)
  in_pg    = in_w & !is.na(facts) & !is.na(creative) & !(pdk %in% sel) & !is.na(c2de),
  in_main  = in_pg & trust_h %in% 1:3,
  in_2534  = in_elig & age %in% codes("code_age_2534") & wok)

stopifnot(!anyNA(d$mode3[d$in_main]), !anyDuplicated(d$id[d$in_main]))
steps <- list(all = rep(TRUE, nrow(d)), module_a = d$in_moda, eligible = d$in_elig, age1624 = d$in_1624,
              ai_users = d$in_users, weighted = d$in_w, purpose_grade = d$in_pg, definite = d$in_main)
n <- vapply(steps, sum, numeric(1))
RES <- c(setNames(n, paste0("cohort.", names(n), ".n")),
         setNames(-diff(n), paste0("cohort.", names(n)[-1], ".removed")))
print(RES)
saveRDS(d, "data/derived/cohort.rds")   # participant-level: never part of the public release
put_res("cohort", RES)
