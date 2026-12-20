# Independent re-derivation of the youth survey results (never merged with adult records).
source("R/alt/alt_lib.R")
raw <- rawfile("raw_youth"); col <- function(k) rawcol(raw, k)
sel <- cfn("code_y_selected"); yes <- function(x) ifelse(is.na(x), NA, as.numeric(x %in% sel))
tr <- col("var_y_trust")
trust <- ifelse(tr %in% 1:3, tr, ifelse(tr %in% cfn("code_y_unsure"), 4, NA))   # this file codes Don't know as 4
age <- col("var_y_age"); wt <- col("var_y_weight")
fun <- yes(col("var_y_fun")); img <- yes(col("var_y_images"))
Y <- data.frame(trust, wt, facts = yes(col("var_y_factual")), fun, images = img,
                crea_u = ifelse(is.na(fun) & is.na(img), NA, pmax(fun, img, na.rm = TRUE)))   # fun OR images/songs
base <- age %in% cfn("code_y_age_1317"); a1617 <- age %in% cfn("code_y_age_1617"); user <- col("var_y_aware") %in% cfn("code_y_aware_yes")
keep <- !is.na(Y$trust) & !is.na(Y$wt) & Y$wt > 0     # A4 routing: only respondents asked A4 are in the design
Y <- Y[keep, ]; flag <- list(base = base[keep], f1617 = (base & a1617)[keep], bu = (base & user)[keep])

RES <- c(youth.base_n = sum(flag$base), youth.n1617 = sum(flag$f1617))
for (k in 1:4) for (g in c("base", "f1617")) {
  m <- dom_ratio(as.numeric(Y$trust == k), flag[[g]], Y$wt)
  RES <- c(RES, setNames(100 * c(m[["est"]], m[["se"]]),
                         paste0(if (g == "base") "youth" else "youth1617", ".a4.", c("more", "same", "less", "unsure")[k], c(".pct", ".se"))))
}
less <- as.numeric(Y$trust == 3)
for (p in c("facts", "fun", "images", "crea_u")) {
  v <- Y[[p]]
  RES[paste0("youth.", p, ".share")] <- 100 * dom_ratio(as.numeric(v %in% 1), flag$bu, Y$wt)[["est"]]
  for (val in 1:0) {
    g <- flag$bu & v %in% val; m <- dom_ratio(less, g, Y$wt)
    RES <- c(RES, setNames(c(sum(g), 100 * m[["est"]], 100 * m[["se"]]), paste0("youth.less.", p, val, c(".n", ".pct", ".se"))))
  }
}
save_res("youth", RES)
cat("alt youth: done,", length(RES), "ids\n")
