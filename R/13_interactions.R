# Human-LLM interaction coding and sequence analysis (p9). Needs redacted data/interaction/turns.csv:
# reader_id, session_id, task (factual|creative), turn, speaker (user|assistant), text, code (adjudicated reviewer code),
# code_a, code_b (double-coded sample), revision_by, revision_matches. See instruments/data_dictionary.csv.
source("R/00_setup.R"); library(quanteda); library(nnet)
TEST_SHARE <- 0.3; DUP_SIM <- 0.9   # analyst choices (reader-level test split; near-duplicate flag). Record in docs/research_log.md.
tn <- read_csv("data/interaction/turns.csv", col_types = cols(.default = "c"), progress = FALSE) %>%
  mutate(turn = as.integer(turn), text = coalesce(text, ""))
classes <- c("evidence_request", "challenge", "revision", "creator_attribution", "none")

# starter dictionary for user turns: a baseline for reviewers to refine, then freeze after agreement is reported
dict <- c(evidence_request = "\\b(source|sources|citation|cite|evidence|proof|supporting passage|which document|link to)\\b|where (did|does|is) (that|this|it)",
          challenge = "\\b(wrong|incorrect|not true|false|contradict\\w*|doesn't match|does not match|mistake)\\b",
          creator_attribution = "\\b(who (made|created|wrote|drew|designed)|permission|credit|licen[cs]e\\w*|attribut\\w*|copyright)\\b")
auto <- function(x) { h <- sapply(dict, grepl, x = tolower(x), perl = TRUE); if (!length(dim(h))) h <- matrix(h, nrow = length(x), byrow = FALSE); r <- rep("none", length(x))
  for (j in rev(seq_along(dict))) r[h[, j]] <- names(dict)[j]; r }   # first dictionary entry wins
tn <- tn %>% mutate(auto_code = if_else(speaker == "user", auto(text), "none"), final = coalesce(code, auto_code))

# agreement by code on the double-coded sample (percent agreement and kappa, one code against the rest)
dc <- filter(tn, !is.na(code_a), !is.na(code_b))
kap <- function(a, b) { pe <- mean(a) * mean(b) + (1 - mean(a)) * (1 - mean(b)); (mean(a == b) - pe) / (1 - pe) }
agree <- bind_rows(lapply(classes, function(k) tibble(code = k, n = nrow(dc), pct_agree = mean((dc$code_a == k) == (dc$code_b == k)),
                                                       kappa = kap(dc$code_a == k, dc$code_b == k))))
write_csv(agree, file.path(OUT, "interaction_agreement.csv"))

# dictionary versus supervised classifier on held-out readers; vocabulary learned from training readers only
metrics <- function(truth, pred) {
  cl <- setdiff(unique(truth), "none")
  m <- bind_rows(lapply(cl, function(k) { tp <- sum(truth == k & pred == k); p <- tp / sum(pred == k); r <- tp / sum(truth == k); p <- replace(p, is.nan(p), 0); r <- replace(r, is.nan(r), 0)
    tibble(code = k, precision = p, recall = r, f1 = ifelse(p + r == 0, 0, 2 * p * r / (p + r))) }))
  bind_rows(m, tibble(code = "macro", precision = mean(m$precision), recall = mean(m$recall), f1 = mean(m$f1)))
}
set.seed(SEED)
lab <- filter(tn, speaker == "user", !is.na(code))
test_readers <- sample(unique(lab$reader_id), max(1, round(TEST_SHARE * n_distinct(lab$reader_id))))
trn <- filter(lab, !reader_id %in% test_readers); tst <- filter(lab, reader_id %in% test_readers)
mk <- function(x) tokens(corpus(x), remove_punct = TRUE) %>% tokens_tolower() %>% dfm()
dtr <- dfm_trim(mk(trn$text), min_termfreq = 3); dtr <- dtr[, names(topfeatures(dtr, 300))]
Xtr <- as.matrix(dtr); Xte <- as.matrix(dfm_match(mk(tst$text), featnames(dtr)))
colnames(Xtr) <- colnames(Xte) <- paste0("w", seq_len(ncol(Xtr)))   # safe column names for the formula interface
res_dict <- metrics(tst$code, tst$auto_code) %>% mutate(method = "dictionary")
res_clf <- tryCatch({
  mn <- multinom(y ~ ., data = data.frame(y = factor(trn$code), Xtr), decay = 0.1, MaxNWts = 1e6, trace = FALSE)
  metrics(tst$code, as.character(predict(mn, newdata = data.frame(Xte)))) %>% mutate(method = "classifier")
}, error = function(e) { message("Classifier skipped: ", conditionMessage(e)); NULL })
write_csv(bind_rows(res_dict, res_clf), file.path(OUT, "interaction_classifier_metrics.csv"))
write_csv(filter(tst, auto_code != code) %>% select(reader_id, session_id, turn, text, code, auto_code),
          file.path(OUT, "interaction_dictionary_errors.csv"))

# share of eligible sessions with an evidence request, clustered by reader
sess <- tn %>% group_by(reader_id, session_id, task) %>%
  summarise(eligible = any(speaker == "user" & nzchar(text)), ev = any(final == "evidence_request"), .groups = "drop") %>% filter(eligible)
rate <- bind_rows(lapply(c("factual", "creative"), function(tk) { x <- filter(sess, task == tk)
  m <- svymean(~ev, svydesign(ids = ~reader_id, weights = ~1, data = mutate(x, ev = as.numeric(ev))))
  tibble(task = tk, sessions = nrow(x), share = coef(m)[[1]], lo = coef(m)[[1]] - 1.96 * SE(m)[[1]], hi = coef(m)[[1]] + 1.96 * SE(m)[[1]]) }))
write_csv(rate, file.path(OUT, "interaction_evidence_request_rate.csv"))

# challenge -> revision: only challenges with an observable next response; truncated sessions counted apart
ch <- filter(tn, final == "challenge")
ch$observable <- mapply(function(s, t) any(tn$session_id == s & tn$turn > t), ch$session_id, ch$turn)
ch$revised <- mapply(function(s, t) any(tn$session_id == s & tn$turn %in% (t + 1):(t + 2) & tn$final == "revision"), ch$session_id, ch$turn)
trans <- tibble(challenges = nrow(ch), observable = sum(ch$observable), truncated = sum(!ch$observable),
                revised = sum(ch$revised & ch$observable), revision_share = sum(ch$revised & ch$observable) / sum(ch$observable))
write_csv(trans, file.path(OUT, "interaction_challenge_revision.csv"))

# near-duplicate flags: cosine similarity of tf-idf vectors, then lexical overlap reported separately for reviewers to rate meaning
# sparse tf-idf compared in row chunks: memory is (chunk x turns), never turns x turns
dd <- mk(tn$text); X <- as(dfm_tfidf(dd), "CsparseMatrix")
X <- Matrix::Diagonal(x = 1 / pmax(sqrt(Matrix::rowSums(X^2)), 1e-12)) %*% X
idx <- matrix(0L, 0, 2); cs <- numeric(0)
for (a in seq(1, nrow(X), by = 500)) {
  b <- min(a + 499, nrow(X)); S <- as.matrix(X[a:b, , drop = FALSE] %*% Matrix::t(X))
  h <- which(S >= DUP_SIM, arr.ind = TRUE); v <- S[h]; h[, 1] <- h[, 1] + a - 1L
  up <- h[, 1] < h[, 2]; idx <- rbind(idx, h[up, , drop = FALSE]); cs <- c(cs, v[up])   # each pair once
}
tk <- as.list(tokens(corpus(tn$text), remove_punct = TRUE) %>% tokens_tolower())
dups <- tibble(i = idx[, 1], j = idx[, 2], cosine = cs,
               lexical_overlap = mapply(function(a, b) length(intersect(tk[[a]], tk[[b]])) / length(union(tk[[a]], tk[[b]])), idx[, 1], idx[, 2]),
               same_claim_reviewer1 = NA, same_claim_reviewer2 = NA)
write_csv(dups, file.path(OUT, "near_duplicates_for_review.csv"))

# topic models only when the corpus supports stable themes (reviewers decide); compare seeds and review representative passages
if (Sys.getenv("TOPICS") == "yes") {
  dt <- convert(dfm_trim(dd, min_termfreq = 3), to = "topicmodels")
  for (k in c(3, 5, 8)) for (sd in SEED + 0:2)
    write.csv(topicmodels::terms(topicmodels::LDA(dt, k = k, control = list(seed = sd)), 8), file.path(OUT, sprintf("topics_k%d_seed%d.csv", k, sd)))
}
