# Independent second implementation (option 2). Base R + haven (file reader) only.
# Deliberately does NOT use survey, sandwich, dplyr, nnet, R/00_setup.R or data/derived/cohort.rds.
# It reads the same raw files and the same shared codebook (config/mapping.csv), as the protocol's p12 allows.
suppressPackageStartupMessages(library(haven))
ALT_OUT <- "output/r2"
dir.create(ALT_OUT, recursive = TRUE, showWarnings = FALSE)

MAP <- read.csv("config/mapping.csv", stringsAsFactors = FALSE)
stopifnot(!any(MAP$status == "VERIFY"))
cf  <- function(k) { v <- MAP$value[MAP$key == k]; stopifnot(length(v) == 1); v }
cfn <- function(k) as.numeric(strsplit(cf(k), ",")[[1]])
rawcol <- function(d, k) as.numeric(unclass(zap_labels(d[[toupper(cf(k))]])))
rawfile <- function(k) { d <- read_sav(cf(k)); names(d) <- toupper(names(d)); d }

# results go to output/r2/res_<name>.csv in the same id,value layout as output/r
save_res <- function(name, res) {
  stopifnot(is.numeric(res), !anyDuplicated(names(res)))
  write.csv(data.frame(id = names(res), value = trimws(formatC(unname(res), digits = 15, format = "g"))),
            file.path(ALT_OUT, paste0("res_", name, ".csv")), row.names = FALSE, quote = TRUE)
}

# ---- weighted logistic regression by Newton-Raphson (own code) ----
logit_fit <- function(X, y, w, tol = 1e-12) {
  b <- rep(0, ncol(X)); b[1] <- qlogis(weighted.mean(y, w))
  for (it in 1:100) {
    p <- plogis(drop(X %*% b))
    g <- crossprod(X, w * (y - p))
    H <- crossprod(X, X * (w * p * (1 - p)))
    step <- solve(H, g); b <- b + drop(step)
    if (max(abs(step)) < tol) break
  }
  stopifnot(it < 100)
  p <- plogis(drop(X %*% b))
  list(b = setNames(b, colnames(X)), p = p, bread = solve(crossprod(X, X * (w * p * (1 - p)))))
}
# cluster-robust variance: persons are the clusters; G/(G-1) small-cluster factor only (no (N-1)/(N-k))
cl_vcov <- function(fit, X, y, w, cluster) {
  s <- X * (w * (y - fit$p))                    # score contribution of each row
  s <- rowsum(s, cluster)                       # sum rows within a person
  G <- nrow(s)
  fit$bread %*% (G / (G - 1) * crossprod(s)) %*% fit$bread
}
# est, se, odds ratio and approximate 95% CI, with the same ids as the first implementation
coef_ids <- function(prefix, b, se) {
  nm <- names(b); b <- unname(b); se <- unname(se)
  setNames(c(b, se, exp(b), exp(b - 1.96 * se), exp(b + 1.96 * se)),
           paste0(prefix, rep(c(".coef.", ".se.", ".or.", ".lo.", ".hi."), each = length(nm)), nm))
}
# logit of y on a formula, with its own cluster-robust SE
run_logit <- function(f, data, wcol = "wt") {
  ok <- complete.cases(model.frame(f, data, na.action = na.pass)); data <- data[ok, ]   # rows with a missing covariate drop out
  X <- model.matrix(f, data); y <- model.response(model.frame(f, data))
  w <- if (is.null(wcol)) rep(1, nrow(data)) else data[[wcol]]
  fit <- logit_fit(X, y, w); V <- cl_vcov(fit, X, y, w, data$id)
  list(fit = fit, V = V, se = setNames(sqrt(diag(V)), colnames(X)))
}
# average predicted probability when the covariates in `set` are fixed; delta-method SE
avg_p <- function(r, f, data, set) {
  for (k in names(set)) data[[k]] <- set[[k]]
  X <- model.matrix(delete.response(terms(f)), data)
  p <- plogis(drop(X %*% r$fit$b)); w <- data$wt
  g <- colSums(w * p * (1 - p) * X) / sum(w)
  c(est = sum(w * p) / sum(w), se = sqrt(drop(t(g) %*% r$V %*% g)))
}

# ---- weighted mean inside a domain, variance from the whole design (independent respondents) ----
# ratio estimator ybar = sum(w f y)/sum(w f); linearised, n/(n-1) factor, n = every row in the design
dom_ratio <- function(y, f, w) {
  f <- as.numeric(f); n <- length(y); W <- sum(w * f); m <- sum(w * f * y) / W
  z <- w * f * (y - m) / W
  c(est = m, se = sqrt(n / (n - 1) * sum(z^2)))
}

# ---- multinomial logit, Newton-Raphson with the exact Hessian; weights act as case counts ----
mlogit_fit <- function(X, cat, w, ncat) {       # cat in 1..ncat, category 1 is the reference
  K <- ncol(X); B <- matrix(0, K, ncat - 1)
  Y <- sapply(2:ncat, function(j) as.numeric(cat == j))
  for (it in 1:200) {
    eta <- cbind(0, X %*% B); P <- exp(eta - apply(eta, 1, max)); P <- P / rowSums(P)
    Pn <- P[, -1, drop = FALSE]
    g <- as.vector(crossprod(X, w * (Y - Pn)))
    H <- matrix(0, K * (ncat - 1), K * (ncat - 1))
    for (j in 1:(ncat - 1)) for (k in 1:(ncat - 1)) {
      wk <- w * Pn[, j] * ((j == k) - Pn[, k])
      H[(j - 1) * K + 1:K, (k - 1) * K + 1:K] <- crossprod(X, X * wk)
    }
    step <- solve(H, g); B <- B + matrix(step, K, ncat - 1)
    if (max(abs(step)) < 1e-12) break
  }
  stopifnot(it < 200)
  list(B = B, V = solve(H))
}

# ---- proportional-odds logit by BFGS plus a numerical sandwich (own code) ----
# P(Y<=k) = plogis(z_k - X b), Y coded 1<2<3; params = c(b, z1, z2)
ol_ll <- function(th, X, y, w) {
  K <- ncol(X); b <- th[1:K]; z <- th[K + 1:2]; eta <- drop(X %*% b)
  c1 <- plogis(z[1] - eta); c2 <- plogis(z[2] - eta)
  pr <- ifelse(y == 1, c1, ifelse(y == 2, c2 - c1, 1 - c2))
  w * log(pmax(pr, 1e-300))
}
ol_grad <- function(th, X, y, w, h = 1e-6) sapply(seq_along(th), function(i) {
  e <- replace(numeric(length(th)), i, h); (ol_ll(th + e, X, y, w) - ol_ll(th - e, X, y, w)) / (2 * h) })
ol_fit <- function(X, y, w) {
  th0 <- c(rep(0, ncol(X)), qlogis(cumsum(tabulate(y, 3) / length(y))[1:2]))
  o <- optim(th0, function(t) -sum(ol_ll(t, X, y, w)), function(t) -colSums(ol_grad(t, X, y, w)),
             method = "BFGS", control = list(reltol = 1e-14, maxit = 1000))
  th <- o$par
  Hs <- sapply(seq_along(th), function(i) {   # Hessian of the total log-likelihood, from the analytic-by-difference gradient
    e <- replace(numeric(length(th)), i, 1e-5)
    (colSums(ol_grad(th + e, X, y, w)) - colSums(ol_grad(th - e, X, y, w))) / 2e-5 })
  Hs <- (Hs + t(Hs)) / 2
  S <- ol_grad(th, X, y, w); G <- nrow(S)
  list(th = th, V = solve(-Hs) %*% (G / (G - 1) * crossprod(S)) %*% solve(-Hs))
}
