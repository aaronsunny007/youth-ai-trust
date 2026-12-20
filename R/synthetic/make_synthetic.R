# SYNTHETIC test data for phases 3-5. Run only inside the synthetic_run sandbox (see run_synthetic.ps1), never in the project root.
# Usage: Rscript R/synthetic/make_synthetic.R pool | data      Invented numbers: nothing here is a finding.
stopifnot("Run this in the synthetic_run sandbox" = file.exists("SYNTHETIC_DATA_NOTICE.txt"))
what <- commandArgs(TRUE)[1]; set.seed(7)
if (what == "pool") {
  w <- read.csv("instruments/claim_worksheet_SAMPLE.csv", stringsAsFactors = FALSE)
  write.csv(data.frame(claim_id = w$claim_id, story_id = w$story_id, claim_key = w$author_key, key_passage = w$author_passage, verified = "yes"),
            "instruments/claim_pool.csv", row.names = FALSE)   # skips the two-reviewer gate: synthetic only
  quit()
}
# ---- task responses, from the real allocation produced by R/10_randomise.R ----
al <- read.csv("data/task/allocation.csv", stringsAsFactors = FALSE); pl <- read.csv("instruments/claim_pool.csv", stringsAsFactors = FALSE)
r <- merge(al, pl[c("claim_id", "claim_key", "key_passage")], by = "claim_id")
rr <- setNames(rnorm(length(unique(r$reader_id)), 0, 0.8), unique(r$reader_id)); cc <- setNames(rnorm(nrow(pl), 0, 0.5), pl$claim_id)
eta <- 0.2 + 0.45 * (r$arm == "inline") + rr[r$reader_id] + cc[r$claim_id]
ok <- rbinom(nrow(r), 1, plogis(eta)) == 1
other <- ifelse(r$claim_key == "supported", "contradicted", "supported")
r$response <- ifelse(ok, r$claim_key, ifelse(runif(nrow(r)) < 0.25, "unsure", other))
r$passage <- ifelse(ok, r$key_passage, ifelse(runif(nrow(r)) < 0.5, "", sample(pl$key_passage, nrow(r), TRUE)))
r$source_visit <- rbinom(nrow(r), 1, ifelse(r$arm == "inline", 0.55, 0.35))
r$confidence <- pmin(5, pmax(1, round(3 + ok + rnorm(nrow(r)))))
r$trust <- sample(1:5, nrow(r), TRUE)
wd <- sample(unique(r$reader_id), round(0.05 * length(unique(r$reader_id))))
r$withdrawn <- as.integer(r$reader_id %in% wd); r$response[r$withdrawn == 1] <- NA; r$passage[r$withdrawn == 1] <- NA
write.csv(r[c("reader_id", "arm", "story_id", "claim_id", "shown_order", "claim_key", "key_passage", "response", "passage",
              "source_visit", "confidence", "trust", "withdrawn")], "data/task/responses.csv", row.names = FALSE, na = "")

# ---- scale: two correlated latent factors, ordinal 1-5, a few "cannot judge" (6) ----
n <- 240; z1 <- rnorm(n); z2 <- 0.5 * z1 + sqrt(0.75) * rnorm(n)
item <- function(z, l) { x <- findInterval(l * z + sqrt(1 - l^2) * rnorm(n), c(-1.2, -0.4, 0.4, 1.2)) + 1; x[runif(n) < 0.03] <- 6; x }
s <- data.frame(reader_id = sprintf("R%04d", 1:n), R1 = item(z1, .8), R2 = item(z1, .7), R3 = item(z1, .75),
                V1 = item(z2, .8), V2 = item(z2, .7), V3 = item(z2, .65))
write.csv(s, "data/task/scale.csv", row.names = FALSE)

# ---- interaction turns: invented utterances from phrase banks ----
bank <- list(
  evidence_request = c("which source says that", "can you give me a citation for this", "where did that come from, show the evidence", "link to the supporting passage please"),
  challenge = c("that is wrong, it does not match the notice", "this is not true", "you made a mistake there", "that contradicts the council page"),
  creator_attribution = c("who made the illustration", "do we need permission to change it", "please keep the credit for the artist", "who created this image"),
  none = c("thanks, tell me more about the pool", "summarise the bus changes", "make it shorter", "what time is the fair"))
filler <- c("please", "now", "again", "quickly", "today", "for the story", "in plain words")
rows <- list(); k <- 0
for (rd in sprintf("R%04d", 1:120)) for (tk in c("factual", "creative")) {
  sid <- paste(rd, tk, sep = "_"); t <- 0; last_ch <- FALSE
  for (u in 1:sample(3:6, 1)) {
    cl <- sample(names(bank), 1, prob = c(.25, .15, .15, .45)); txt <- paste(sample(bank[[cl]], 1), sample(filler, 1))
    t <- t + 1; k <- k + 1
    rows[[k]] <- data.frame(reader_id = rd, session_id = sid, task = tk, turn = t, speaker = "user", text = txt,
                            code = if (runif(1) < 0.7) cl else NA, code_a = NA, code_b = NA, revision_by = NA, revision_matches = NA)
    rv <- cl == "challenge" && runif(1) < 0.6
    t <- t + 1; k <- k + 1
    rows[[k]] <- data.frame(reader_id = rd, session_id = sid, task = tk, turn = t, speaker = "assistant",
                            text = if (rv) "you are right, here is a corrected version" else "here is the answer",
                            code = if (rv) "revision" else "none", code_a = NA, code_b = NA,
                            revision_by = if (rv) "assistant" else NA, revision_matches = if (rv) rbinom(1, 1, .7) else NA)
  }
}
tn <- do.call(rbind, rows)
dbl <- which(tn$speaker == "user" & !is.na(tn$code)); dbl <- sample(dbl, round(0.3 * length(dbl)))
tn$code_a[dbl] <- tn$code[dbl]; tn$code_b[dbl] <- ifelse(runif(length(dbl)) < 0.85, tn$code[dbl], sample(names(bank), length(dbl), TRUE))
write.csv(tn, "data/interaction/turns.csv", row.names = FALSE, na = "")

# ---- Delphi: 6 per group x 6 statements x 2 rounds (round 2: 80% return) ----
groups <- c("young_adult", "parent_carer", "creator", "researcher", "practitioner")
st <- read.csv("instruments/delphi_statements.csv")$statement_id
pp <- data.frame(participant_id = sprintf("P%02d", 1:30), group = rep(groups, each = 6))
rt <- do.call(rbind, lapply(1:2, function(rn) {
  p <- if (rn == 1) pp else pp[sample(30, 24), ]
  g <- merge(p, data.frame(statement_id = st)); g$round <- rn
  g$rating <- as.character(pmin(5, pmax(1, round(4 + rnorm(nrow(g), 0, 1) - 0.6 * (g$group == "creator" & g$statement_id == "D04")))))
  g$rating[runif(nrow(g)) < 0.04] <- "UTJ"; g }))
write.csv(rt[c("participant_id", "group", "statement_id", "round", "rating")], "data/delphi/ratings.csv", row.names = FALSE)
rk <- do.call(rbind, lapply(pp$participant_id, function(i) data.frame(participant_id = i, statement_id = st, rank = sample(6))))
write.csv(rk, "data/delphi/ranks.csv", row.names = FALSE)
cat("synthetic data written\n")
