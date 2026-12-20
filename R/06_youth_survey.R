# Youth survey (p3): analysed on its own, never merged with adult records. Child-level weight.
source("R/00_setup.R")
raw <- read_raw(cfg("raw_youth"))
yv <- sapply(c("id", "age", "aware", "fun", "images", "factual", "trust", "weight"), function(k) cfg(paste0("var_y_", k)))
miss <- setdiff(yv, names(raw)); if (length(miss)) stop("Not in youth file: ", paste(miss, collapse = ", "))
stopifnot(!anyNA(raw[[yv[["id"]]]]), !anyDuplicated(raw[[yv[["id"]]]]))
inspect_raw(raw, yv, yv[["weight"]], file.path(OUT, "inspect_youth.txt"))

sel <- codes("code_y_selected")
chosen <- function(x) if_else(is.na(x), NA_real_, as.numeric(x %in% sel))
y <- tibble(age = num(raw[[yv[["age"]]]]), aware = num(raw[[yv[["aware"]]]]), trust_raw = num(raw[[yv[["trust"]]]]),
            wt = num(raw[[yv[["weight"]]]]), facts = chosen(num(raw[[yv[["factual"]]]])),
            fun = chosen(num(raw[[yv[["fun"]]]])), images = chosen(num(raw[[yv[["images"]]]]))) %>%
  # unsure -> 4. The protocol says 97; this SPSS file codes Don't know as 4 (code_y_unsure in mapping.csv)
  mutate(trust_h = case_when(trust_raw %in% 1:3 ~ trust_raw, trust_raw %in% codes("code_y_unsure") ~ 4),
         crea_u = pmax(fun, images, na.rm = TRUE),                                  # fun OR images/songs (sensitivity)
         t_more = as.numeric(trust_h == 1), t_same = as.numeric(trust_h == 2),
         t_less = as.numeric(trust_h == 3), t_unsure = as.numeric(trust_h == 4),
         base  = age %in% codes("code_y_age_1317"), a1617 = age %in% codes("code_y_age_1617"),
         user  = aware %in% codes("code_y_aware_yes")) %>%
  filter(!is.na(trust_h), !is.na(wt), wt > 0) %>%   # A4 routing: recheck age and internet conditions in the log
  mutate(base = base, f1617 = base & a1617, bu = base & user)

RES <- c(youth.base_n = sum(y$base), youth.n1617 = sum(y$f1617))
for (k in c("more", "same", "less", "unsure")) for (g in c("base", "f1617")) {
  m <- dom_mean(y, paste0("t_", k), g)
  RES <- c(RES, setNames(100 * c(m[["est"]], m[["se"]]), paste0(if (g == "base") "youth" else "youth1617", ".a4.", k, c(".pct", ".se"))))
}
for (p in c("facts", "fun", "images", "crea_u")) {
  y[[paste0("sel_", p)]] <- y$bu & y[[p]] %in% 1; y[[paste0("uns_", p)]] <- y$bu & y[[p]] %in% 0
  RES[paste0("youth.", p, ".share")] <- 100 * dom_mean(mutate(y, pp = as.numeric(.data[[p]] %in% 1)), "pp", "bu")[["est"]]
  for (s in c("sel", "uns")) {
    g <- paste0(s, "_", p); m <- dom_mean(y, "t_less", g); lab <- paste0("youth.less.", p, if (s == "sel") 1 else 0)
    RES <- c(RES, setNames(c(sum(y[[g]]), 100 * m[["est"]], 100 * m[["se"]]), paste0(lab, c(".n", ".pct", ".se"))))
  }
}
message("16-17 base n = ", RES[["youth.n1617"]], ", SE of 'less' = ", round(RES[["youth1617.a4.less.se"]], 1),
        " pp: show 16-17 separately only if this is sufficiently precise.")
put_res("youth", RES)
