# Contributing

Issues and pull requests are welcome, especially for the Stata scripts (which have never been run) and for the phase 3-5 scripts once real data exists.

## Ground rules

- **No participant-level data, ever.** Do not commit anything under `data/raw/`, `data/derived/`, or real task, interaction or Delphi files. `.gitignore` blocks the usual paths; check `git status` before you push.
- **Keep the two implementations independent.** `R/alt/` must not use `R/00_setup.R`, the `survey` or `sandwich` packages, or `data/derived/cohort.rds`. Do not pass cleaned results between languages (protocol p12).
- **Stay within the protocol's tools.** Analysis is in R and Stata. Do not add new analysis dependencies without agreeing it first.
- **Record choices.** Analyst decisions go in `docs/research_log.md`.

## Before opening a pull request

```powershell
.\run.ps1 R\master.R
.\run.ps1 R\alt\alt_master.R
.\run.ps1 R\08b_compare_r_alt.R
.\run.ps1 R\07_acceptance.R --no-stata
```

All 76 acceptance checks must still pass, and `output/comparison_r_vs_r2.csv` must show no `DIFFER`. If you change a script in `R/09`-`R/14`, also run `.\run_synthetic.ps1`.
