# Allocate readers equally to the two formats, draw four claims each, rotate story order (p7).
# Usage: N_READERS=200 Rscript R/10_randomise.R   (the seed is fixed and stored with the allocation)
source("R/00_setup.R")
n <- as.integer(Sys.getenv("N_READERS", NA))
stopifnot("Set N_READERS to an even number" = !is.na(n) && n %% 2 == 0)
pool <- read_csv("instruments/claim_pool.csv", col_types = "ccccc", progress = FALSE)
stopifnot("Claim pool needs answer keys verified by two reviewers (verified = yes)" = nrow(pool) >= 4 && all(pool$verified == "yes"),
          sum(pool$claim_key == "supported") >= 2, sum(pool$claim_key == "contradicted") >= 2)
set.seed(SEED)
alloc <- tibble(reader_id = sprintf("R%04d", seq_len(n)), arm = sample(rep(c("inline", "list"), n / 2)))
draw <- function() sample(c(sample(pool$claim_id[pool$claim_key == "supported"], 2),
                            sample(pool$claim_id[pool$claim_key == "contradicted"], 2)))   # 2 + 2, order shuffled independently
plan <- alloc %>% rowwise() %>% mutate(claim_id = list(draw())) %>% ungroup() %>%
  unnest(claim_id) %>% group_by(reader_id) %>% mutate(shown_order = row_number()) %>% ungroup() %>%
  left_join(select(pool, claim_id, story_id), by = "claim_id")
stopifnot(table(alloc$arm)[["inline"]] == n / 2)
write_csv(plan, "data/task/allocation.csv")
writeLines(c(paste("seed:", SEED), paste("readers:", n), paste("written:", Sys.time())), "data/task/allocation_seed.txt")
