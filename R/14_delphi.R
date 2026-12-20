# Delphi classification (p10). Needs data/delphi/ratings.csv: participant_id, group, statement_id, round, rating
# (1-5, or UTJ = unable to judge) and optionally data/delphi/ranks.csv: participant_id, statement_id, rank.
source("R/00_setup.R")
groups <- c("young_adult", "parent_carer", "creator", "researcher", "practitioner")
MIN_VALID <- 5; OVERALL <- 0.75; EACH <- 0.60   # project thresholds (p10); advisers review them before round 1

classify <- function(r, g) {   # r: valid 1-5 ratings, g: each rater's primary group
  if (any(table(factor(g, levels = groups)) < MIN_VALID)) return("insufficient coverage")
  hit <- function(set) mean(r %in% set) >= OVERALL && all(tapply(r %in% set, factor(g, levels = groups), mean) >= EACH)
  if (hit(4:5)) "shared priority" else if (hit(1:2)) "shared opposition" else "unresolved"
}
kendall_w <- function(m) {   # raters x items; ties corrected
  m <- t(apply(m, 1, rank)); k <- nrow(m); n <- ncol(m)
  S <- sum((colSums(m) - k * (n + 1) / 2)^2)
  Tt <- sum(apply(m, 1, function(x) { t <- table(x); sum(t^3 - t) }))
  12 * S / (k^2 * (n^3 - n) - k * Tt)
}
# self-checks: the p10 worked example (24/30 overall, 3/6 creators) stays unresolved; identical rankings give W = 1
ex <- unlist(lapply(c(6, 5, 3, 5, 5), function(k) c(rep(5, k), rep(3, 6 - k))))
stopifnot(classify(ex, rep(groups, each = 6)) == "unresolved", abs(kendall_w(rbind(1:4, 1:4, 1:4)) - 1) < 1e-12)

rt <- read_csv("data/delphi/ratings.csv", col_types = cols(.default = "c"), progress = FALSE) %>%
  mutate(r = suppressWarnings(as.numeric(rating)), valid = r %in% 1:5, utj = rating == "UTJ")
stopifnot(all(rt$group %in% groups))
cls <- rt %>% group_by(round, statement_id) %>% group_modify(~ {
  v <- filter(.x, valid)
  tibble(n_valid = nrow(v), n_unable_to_judge = sum(.x$utj), support_pct = 100 * mean(v$r %in% 4:5), oppose_pct = 100 * mean(v$r %in% 1:2),
         !!!setNames(lapply(groups, function(g) sum(v$group == g)), paste0("n_valid_", groups)),
         !!!setNames(lapply(groups, function(g) 100 * mean(v$r[v$group == g] %in% 4:5)), paste0("support_pct_", groups)),
         class = classify(v$r, v$group))
}) %>% ungroup()
write_csv(cls, file.path(OUT, "delphi_classification.csv"))

# attrition and change among returning panellists (the same statement_id only; revised statements carry new IDs)
write_csv(rt %>% distinct(round, participant_id, group) %>% count(round, group), file.path(OUT, "delphi_attrition.csv"))
chg <- inner_join(filter(rt, round == "1", valid), filter(rt, round == "2", valid),
                  by = c("participant_id", "statement_id", "group"), suffix = c("_1", "_2")) %>%
  group_by(statement_id) %>% summarise(returning = n(), changed_share = mean(r_1 != r_2), mean_change = mean(r_2 - r_1))
write_csv(chg, file.path(OUT, "delphi_change.csv"))

# Kendall's W for the separate ranking exercise only; agreement on rank is not endorsement
if (file.exists("data/delphi/ranks.csv")) {
  rk <- read_csv("data/delphi/ranks.csv", col_types = "ccd", progress = FALSE) %>%
    pivot_wider(names_from = statement_id, values_from = rank) %>% select(-participant_id)
  writeLines(sprintf("Kendall W (tie-corrected) = %.4f, raters = %d, items = %d", kendall_w(as.matrix(rk)), nrow(rk), ncol(rk)),
             file.path(OUT, "delphi_kendall_w.txt"))
}
