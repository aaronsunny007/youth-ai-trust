# Turn the reviewed worksheet into instruments/claim_pool.csv (p7: two reviewers verify each key independently, conflicts resolved).
# A row enters the pool as verified = yes only if two different reviewers labelled it, and either they agree with each other and the final key,
# or a conflict note explains the resolution. Anything else is listed and left out. Usage: Rscript R/10a_build_pool.R
source("R/00_setup.R")
w <- read_csv("instruments/claim_worksheet.csv", col_types = cols(.default = "c"), progress = FALSE)
has <- function(...) Reduce(`&`, lapply(list(...), function(x) !is.na(x) & x != ""))
agree <- coalesce(w$r1_key == w$r2_key & w$r1_passage == w$r2_passage, FALSE)
final_ok <- w$final_key %in% c("supported", "contradicted") & has(w$final_passage)
reason <- case_when(
  !has(w$claim_id, w$story_id, w$claim_text) ~ "missing id, story or claim text",
  w$story_id == "WORKED" ~ "worked example, not for the pool",
  duplicated(w$claim_id) ~ "duplicate claim_id",
  !has(w$r1_name, w$r1_key, w$r1_passage, w$r2_name, w$r2_key, w$r2_passage) ~ "needs both reviewers' labels",
  w$r1_name == w$r2_name ~ "reviewers must be two different people",
  !final_ok ~ "final key or passage missing or invalid",
  agree & (w$final_key != w$r1_key | w$final_passage != w$r1_passage) ~ "reviewers agree but final differs",
  !agree & !has(w$resolution_note) ~ "reviewers disagree: record how it was resolved",
  TRUE ~ "")
bad <- reason != ""
if (any(bad)) print(tibble(claim_id = w$claim_id[bad], problem = reason[bad]), n = Inf)
pool <- w[!bad, ] %>% transmute(claim_id, story_id, claim_key = final_key, key_passage = final_passage, verified = "yes")
write_csv(pool, "instruments/claim_pool.csv")
message(nrow(pool), " verified claims: ", sum(pool$claim_key == "supported"), " supported, ", sum(pool$claim_key == "contradicted"), " contradicted.")
