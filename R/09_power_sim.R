# Sample-size simulation for the source-link experiment (p7): smallest design with 80% power,
# two-sided 5% test on reader-level accuracy, over baseline, reader dependence, story variation, dropout.
source("R/00_setup.R")
inp <- read_csv("config/power_inputs.csv", col_types = "ccc", progress = FALSE)
if (any(inp$status == "PLACEHOLDER") && Sys.getenv("POWER_DRYRUN") != "yes")
  stop("Agree these inputs with readers and editors, then set status AGREED (record it before recruitment): ",
       paste(inp$param[inp$status == "PLACEHOLDER"], collapse = ", "), "\nPOWER_DRYRUN=yes runs the code on placeholders.", call. = FALSE)
vals <- function(p) as.numeric(strsplit(inp$values[inp$param == p], ";")[[1]])
nsim <- vals("nsim"); k <- vals("claims_per_reader"); pool <- vals("claim_pool")
grid <- expand.grid(baseline = vals("baseline"), effect = vals("effect"), reader_sd = vals("reader_sd"),
                    claim_sd = vals("claim_sd"), dropout = vals("dropout"), n_arm = vals("n_per_arm"))

zz <- qnorm(ppoints(20000))   # deterministic grid: calibrate marginal accuracy on the logit scale
calib <- function(p, s) uniroot(function(a) mean(plogis(a + s * zz)) - p, c(-10, 10))$root

power_of <- function(g) {
  s <- sqrt(g$reader_sd^2 + g$claim_sd^2)
  a <- c(calib(g$baseline, s), calib(min(g$baseline + g$effect, 0.99), s))   # list, inline
  n <- 2 * g$n_arm; arm <- rep(1:2, each = g$n_arm)
  p <- replicate(nsim, {
    claim_eff <- rnorm(pool, 0, g$claim_sd)
    # shortcut: a reader's claims are drawn with replacement from the pool, so a reader can see one claim twice; upgrade to sample.int(pool, k) per reader if the pool is small
    eta <- a[arm] + rnorm(n, 0, g$reader_sd) + matrix(claim_eff[sample.int(pool, n * k, replace = TRUE)], n, k)
    acc <- rowMeans(matrix(rbinom(n * k, 1, plogis(eta)), n, k))
    keep <- runif(n) > g$dropout                      # readers lost before completing
    tryCatch(t.test(acc[keep & arm == 2], acc[keep & arm == 1])$p.value, error = function(e) NA_real_)
  })
  mean(p < 0.05, na.rm = TRUE)
}
set.seed(SEED)
grid$power <- vapply(seq_len(nrow(grid)), function(i) power_of(grid[i, ]), numeric(1))
write_csv(grid, file.path(OUT, "power_table.csv"))
smallest <- grid %>% filter(power >= 0.8) %>% group_by(baseline, effect, reader_sd, claim_sd, dropout) %>%
  slice_min(n_arm, n = 1, with_ties = FALSE) %>% ungroup()
write_csv(smallest, file.path(OUT, "power_smallest_design.csv"))
nsc <- nrow(distinct(grid, baseline, effect, reader_sd, claim_sd, dropout))
message(nrow(smallest), " of ", nsc, " scenarios reach 80% power. ",
        "Smallest design covering all that do: ", if (nrow(smallest)) max(smallest$n_arm) else NA, " readers per arm. Record the decision before recruitment.")
