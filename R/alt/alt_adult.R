# Independent re-derivation of the adult results (cohort, estimates, regressions, paired model).
source("R/alt/alt_lib.R")
raw <- rawfile("raw_adult"); N0 <- nrow(raw)
col <- function(k) rawcol(raw, k)
sel <- cfn("code_selected")
yes <- function(x) ifelse(is.na(x), NA, as.numeric(x %in% sel))   # unanswered stays NA

trust <- col("var_trust"); trust[!(trust %in% 1:4)] <- NA            # 1 more, 2 same, 3 less, 4 unsure
age <- col("var_age"); wt <- col("var_weight"); pdk <- col("var_purposedk")
facts <- yes(col("var_factual")); creative <- yes(col("var_creative"))
grade <- col("var_grade"); mode <- col("var_mode")
c2de <- ifelse(grade %in% cfn("code_grade_c2de"), 1, ifelse(grade %in% cfn("code_grade_abc1"), 0, NA))
mode3 <- ifelse(mode %in% cfn("code_mode_inperson"), 1, ifelse(mode %in% cfn("code_mode_online"), 0, NA))

ok <- function(x) !is.na(x) & x                                     # NA counts as FALSE in every selection step
wok    <- ok(wt > 0)
in_a   <- ok(col("var_module") %in% cfn("code_module_a"))
elig   <- in_a & !is.na(trust)
y1624  <- elig & ok(age %in% cfn("code_age_1624"))
users  <- y1624 & ok(col("var_aiuse") %in% cfn("code_aiuse_yes"))
in_w   <- users & wok
in_pg  <- in_w & !is.na(facts) & !is.na(creative) & !ok(pdk %in% sel) & !is.na(c2de)
in_main <- in_pg & trust %in% 1:3
in_2534 <- elig & ok(age %in% cfn("code_age_2534")) & wok

A <- data.frame(id = seq_len(N0), wt, trust, less = as.numeric(trust == 3), facts, creative, c2de, mode3,
                conf = col("var_conf"))
stopifnot(!anyNA(A$mode3[in_main]))

# ---- cohort sequence ----
steps <- list(all = rep(TRUE, N0), module_a = in_a, eligible = elig, age1624 = y1624, ai_users = users,
              weighted = in_w, purpose_grade = in_pg, definite = in_main)
n <- sapply(steps, sum)
RES <- c(setNames(n, paste0("cohort.", names(n), ".n")), setNames(-diff(n), paste0("cohort.", names(n)[-1], ".removed")))
save_res("cohort", RES)

# ---- weighted survey estimates, design = every eligible respondent with a weight ----
D <- elig & wok; d <- A[D, ]
f1624 <- y1624[D]; fw <- in_w[D]; f2534 <- in_2534[D]; fmain <- in_main[D]
RES <- c(young.n_w = sum(f1624))
for (k in 1:4) {
  m <- dom_ratio(as.numeric(d$trust == k), f1624, d$wt)
  RES <- c(RES, setNames(100 * c(m[["est"]], m[["se"]]), paste0("young.", c("more", "same", "less", "unsure")[k], c(".pct", ".se"))))
}
RES["age2534.less.pct"] <- 100 * dom_ratio(as.numeric(d$trust == 3), f2534, d$wt)[["est"]]
q975 <- qt(0.975, sum(fmain) - 1)    # published CIs reproduce with t on (analysis n - 1) df
pc <- c()
for (g in c("facts1", "facts0", "creative1", "creative0")) {
  v <- if (grepl("facts", g)) d$facts else d$creative; val <- as.numeric(sub("^[a-z]+", "", g))
  flag <- fw & (!is.na(v) & v == val)
  m <- dom_ratio(as.numeric(d$trust == 3), flag, d$wt); p <- 100 * m[["est"]]; s <- 100 * m[["se"]]; pc[g] <- p
  RES <- c(RES, setNames(c(sum(flag), p, s, p - q975 * s, p + q975 * s), paste0("sub.", g, c(".n", ".pct", ".se", ".lo", ".hi"))))
}
RES["sub.diff_facts"] <- pc[["facts0"]] - pc[["facts1"]]

# Rao-Scott F test of purpose x trust inside the weighted AI-user domain, from the published formulas
# n_design: every respondent in the design (not only the domain), as for the domain means above
# nu: denominator df = respondents in the domain - 1 (including those missing this purpose item)
rao_scott <- function(r, c, w, n_design, nu) {
  N <- length(r); rl <- sort(unique(r)); cl <- sort(unique(c)); nr <- length(rl); nc <- length(cl)
  cell <- match(r, rl) + (match(c, cl) - 1) * nr
  Z <- outer(cell, 1:(nr * nc), "==") * 1
  p <- colSums(Z * w) / sum(w)
  lin <- (Z - rep(p, each = N)) * (w / sum(w)); V <- n_design / (n_design - 1) * crossprod(lin)
  g <- expand.grid(i = 1:nr, j = 1:nc)
  X1 <- cbind(1, outer(g$i, 2:nr, "==") * 1, outer(g$j, 2:nc, "==") * 1)
  X12 <- outer(g$i, 2:nr, "==")[, rep(1:(nr - 1), nc - 1)] * outer(g$j, 2:nc, "==")[, rep(1:(nc - 1), each = nr - 1)]
  Cm <- qr.resid(qr(X1), X12)
  iD <- diag(ifelse(p == 0, 0, 1 / p))
  Delta <- solve(t(Cm) %*% (iD / N) %*% Cm, t(Cm) %*% iD %*% V %*% iD %*% Cm)
  Pm <- matrix(p, nr); E <- outer(rowSums(Pm), colSums(Pm)); pear <- N * sum((Pm - E)^2 / E)
  d0 <- sum(diag(Delta))^2 / sum(diag(Delta %*% Delta)); Fst <- pear / sum(diag(Delta))
  c(p = pf(Fst, d0, d0 * nu, lower.tail = FALSE), F = Fst)
}
U <- A[in_w, ]
for (pp in c("facts", "creative")) {
  u <- U[!is.na(U[[pp]]), ]
  rs <- rao_scott(u[[pp]], u$trust, u$wt, nrow(d), nrow(U) - 1)
  tb <- table(u[[pp]], u$trust); ex <- outer(rowSums(tb), colSums(tb)) / sum(tb)
  RES <- c(RES, setNames(c(rs[["p"]], rs[["F"]], min(ex)), paste0("chisq.", pp, c(".p", ".F", ".min_expected"))))
}
save_res("survey", RES)

# ---- regression family (each respondent is a cluster) ----
M <- A[in_main, ]; stopifnot(nrow(M) == 391, !anyDuplicated(M$id), all(M$wt > 0))
f <- less ~ facts + creative + c2de + mode3
inc1 <- function(R, pre, nm) as.numeric(all(R[paste0(pre, ".lo.", nm)] < 1 & R[paste0(pre, ".hi.", nm)] > 1))
pr <- run_logit(f, M)
RES <- coef_ids("primary", pr$fit$b, pr$se)
RES["primary.all_ci_include_1"] <- inc1(RES, "primary", c("facts", "creative", "c2de", "mode3"))
m1 <- avg_p(pr, f, M, list(facts = 1)); m0 <- avg_p(pr, f, M, list(facts = 0))
RES <- c(RES, adj.p_facts1 = 100 * m1[["est"]], adj.p_facts0 = 100 * m0[["est"]], adj.diff = 100 * (m1[["est"]] - m0[["est"]]))
RES <- c(RES, coef_ids("svyglm", pr$fit$b, pr$se))    # one respondent per cluster: same estimator as the primary model
un <- run_logit(f, M, wcol = NULL)
RES <- c(RES, coef_ids("unweighted", un$fit$b, un$se))
P <- A[in_pg, ]
a1 <- run_logit(f, transform(P, less = as.numeric(trust == 3)));        RES <- c(RES, coef_ids("unsure_cmp", a1$fit$b, a1$se))
a2 <- run_logit(f, transform(P, less = as.numeric(trust %in% 3:4)));    RES <- c(RES, coef_ids("unsure_low", a2$fit$b, a2$se))
RES["alt.facts_ci_include_1"] <- inc1(RES, "unweighted", "facts") * inc1(RES, "unsure_cmp", "facts") * inc1(RES, "unsure_low", "facts")

# ordinal: less < equal < more
sl <- c("facts", "creative", "c2de", "mode3")
Xo <- as.matrix(M[sl]); yo <- 4 - M$trust
of <- ol_fit(Xo, yo, M$wt); bo <- of$th[1:4]; zo <- of$th[5:6]; so <- sqrt(diag(of$V))
RES <- c(RES, coef_ids("ord", setNames(bo, sl), so[1:4]), setNames(zo, paste0("ord.coef.cut", 1:2)))
for (a in 0:1) {
  Xa <- Xo; Xa[, "facts"] <- a; eta <- drop(Xa %*% bo); p1 <- plogis(zo[1] - eta); p12 <- plogis(zo[2] - eta)
  RES[paste0("ord.p", c("_less", "_equal", "_more"), "_facts", a)] <-
    100 * c(weighted.mean(p1, M$wt), weighted.mean(p12 - p1, M$wt), weighted.mean(1 - p12, M$wt))
}

# multinomial: equal trust is the reference; the 20 unsure answers form a fourth category
Pm <- P[complete.cases(P[sl]), ]    # rows missing mode3 drop out of the model
cat4 <- unname(c(`2` = 1, `3` = 2, `1` = 3, `4` = 4)[as.character(Pm$trust)])
Xm <- model.matrix(~ facts + creative + c2de + mode3, Pm)
mf <- mlogit_fit(Xm, cat4, Pm$wt, 4); K <- ncol(Xm); se_m <- matrix(sqrt(diag(mf$V)), K)
for (j in 1:3) {
  rn <- c("less", "more", "unsure")[j]
  RES <- c(RES, setNames(mf$B[, j], paste0("mnl.coef.", rn, ".", colnames(Xm))),
                setNames(se_m[, j], paste0("mnl.se.", rn, ".", colnames(Xm))))
}

# secondary: A5 confidence added, and the factual x social-grade interaction
MC <- M[M$conf %in% cfn("code_conf_valid"), ]; MC$conf <- factor(MC$conf)
rc <- run_logit(update(f, . ~ . + conf), MC)
RES <- c(RES, coef_ids("conf", rc$fit$b, rc$se), conf.n = nrow(MC))
fi <- less ~ facts * c2de + creative + mode3
ri <- run_logit(fi, M)
RES <- c(RES, coef_ids("int", ri$fit$b, ri$se))
for (a in 0:1) for (g in 0:1) {
  m <- avg_p(ri, fi, M, list(facts = a, c2de = g))
  RES[paste0("int.m.f", a, "g", g)] <- 100 * m[["est"]]; RES[paste0("int.m_se.f", a, "g", g)] <- 100 * m[["se"]]
}
RES["int.min_cell"] <- min(table(M$facts, M$c2de, M$less))
RES["qualify.min_less_cell"]   <- min(table(M$facts, M$less))
RES["qualify.kish_neff"]       <- sum(M$wt)^2 / sum(M$wt^2)
RES["qualify.max_w_over_mean"] <- max(M$wt) / mean(M$wt)
RES["qualify.separation"]      <- as.numeric(any(pr$fit$p < 1e-8 | pr$fit$p > 1 - 1e-8))
save_res("regression", RES)

# ---- paired model: two rows per person, person-level clusters ----
L <- rbind(transform(M, cr = 0, selected = facts), transform(M, cr = 1, selected = creative))
stopifnot(nrow(L) == 2 * nrow(M), all(table(L$id) == 2))
rp <- run_logit(selected ~ cr * less + c2de + mode3, L)
RES <- c(coef_ids("paired", rp$fit$b, rp$se), paired.rows = nrow(L),
         paired.neither = sum(M$facts == 0 & M$creative == 0), paired.facts_only = sum(M$facts == 1 & M$creative == 0),
         paired.creative_only = sum(M$facts == 0 & M$creative == 1), paired.both = sum(M$facts == 1 & M$creative == 1))
save_res("paired", RES)
cat("alt adult: done,", length(RES), "paired ids; cohort", paste(n, collapse = " -> "), "\n")
