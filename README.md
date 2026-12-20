# Young people's trust in generative AI: UK research protocol, implemented

Implements `Youth_AI_Trust_Research_Protocol.pdf` (v1.0, December 2026) using only the two analysis languages the protocol names: **R and Stata**.
The R side has been run on the real Ofcom files and passes its 76 acceptance checks. The Stata side has not been run (no licence), so Phase 1 is not formally complete.

## Set up this machine

```
.\run.ps1 R\env_check.R   # installs missing R packages, then lists what is ready and what is not
.\run.ps1 R\master.R      # any R script: run.ps1 finds Rscript, which is not on PATH
```

## Phases 3-5 on invented data (pipeline test only)

```powershell
.\run_synthetic.ps1
```

Copies the scripts into `synthetic_run\` (never touching the real `data\` folders or `instruments\claim_pool.csv`), generates invented data with `R/synthetic/make_synthetic.R`, and runs `R/09` to `R/14` (about 3 minutes). It proves the scripts run end to end. Every number in `synthetic_run\output\r` is invented and not a finding: the classifier scores 1.0, the effect size and the Delphi results mean nothing.

## Independent second R implementation (stand-in while Stata is outstanding)

`R/alt/` re-derives every Phase 1 result from the raw files with its own code (base R + `haven` only: no `survey`, `sandwich`, `dplyr`, `nnet`, no shared setup, no `cohort.rds`). Only `config/mapping.csv` (the shared codebook) is common to both.

```powershell
.\run.ps1 R\alt\alt_master.R      # writes output\r2\res_*.csv
.\run.ps1 R\08b_compare_r_alt.R    # output\r vs output\r2, id by id
.\run.ps1 R\07_acceptance.R --r-only   # now also checks output\r2 against the published values
```

Status: 372 of 410 shared ids agree to 1e-6 or better; the rest agree to 1e-3 (multinomial: `nnet` stops early, the exact solution is `alt`'s; ordinal: 2e-5). Both pass 76/76 acceptance checks. This is **not** the protocol's two-language check: Stata is still required for that, and the report must say so until it has run.

### Finish Phase 1 without Stata

```powershell
.\run.ps1 R\master.R
.\run.ps1 R\alt\alt_master.R
.\run.ps1 R\08b_compare_r_alt.R
.\run.ps1 R\07_acceptance.R --no-stata
```

The last line prints "Phase 1 criteria met with two independent R implementations". Stata files stay in `stata/` but nothing depends on them.

## No Stata licence? Hand the Stata run to someone who has it

`handoff\stata-handoff.zip` holds the Phase 1 do-files, the mapping file and the two Ofcom files, with one-page instructions (`handoff/HANDOFF.md`). They run it once and send back the `output\stata` folder. Put that folder at `output\stata` here, then run `.\run.ps1 R\07_acceptance.R` and `.\run.ps1 R\08_compare_runs.R`. Rebuild the zip after any change to a Stata file: `.\make_handoff.ps1`.

## What you must supply

1. Ofcom *Adults' Media Literacy Tracker 2025* respondent file in `data/raw/` (read-only) and the youth *Children and Parents Media Literacy Tracker 2025-26* file. Both are public-source Ofcom data (source data (c) Ofcom).
2. `config/mapping.csv` is filled and VERIFIED against the downloaded files (see `docs/research_log.md`). Re-check it if Ofcom reissues either file.

## Phase 1-2: reproduce and compare (protocol s2-s5, s11-s12)

```
Rscript R/master.R                 # 01 inspect, 02 cohort, 03 estimates, 04 models, 05 paired model, 06 youth survey
stata -b do stata/master.do        # the same, independently, from the same raw files
Rscript R/07_acceptance.R --r-only # interim, no Stata licence; without the flag it needs Stata results too
Rscript R/07_acceptance.R          # every p4/p5/p6/p13 count and estimate, per language
Rscript R/08_compare_runs.R        # R vs Stata exports, tolerance 0.00001
```

| Protocol | Where |
|---|---|
| p4 selection sequence (7,533 to 391) and weighted tables | `R/02`, `R/03`; `stata/01`, `stata/02` |
| p5 weighted logit, robust SE, adjusted probabilities, alternatives (unweighted, 20 unsure both ways, ordinal, multinomial, A5, interaction, qualification checks) | `R/04`; `stata/03` |
| p6 paired model (782 rows, interaction OR 1.49) | `R/05`; `stata/04` |
| p3 youth survey, harmonised separately | `R/06`; `stata/05`; `docs/comparability.md` |
| p13 acceptance tests; expected values | `R/07`; `config/expected.csv` |

## Phase 3-5: new data collection (needs approvals first, see `docs/research_log.md`)

| Step | Where |
|---|---|
| Sample size by simulation (80% power, two-sided 5%) | `R/09_power_sim.R`, `config/power_inputs.csv`; questions to agree the inputs: `docs/power_inputs_questions.md` |
| Equal randomisation, four claims per reader | `R/10_randomise.R`, `instruments/claim_pool.csv` (empty until `R/10a_build_pool.R` builds it from `instruments/claim_worksheet.csv`; see `docs/claim_pool_guide.md`) |
| Verification accuracy, mixed model, ICC | `R/11_task_analysis.R`; `stata/06_task_checks.do` |
| Scale items R1-R3, V1-V3; EFA, CFA, omega | `instruments/scale_items.csv`, `R/12_scale_validation.R`; `stata/07_scale_checks.do` |
| Interaction coding, sequences, classifier, near-duplicates | `instruments/interaction_codebook.csv`, `R/13_interactions.R`; `stata/08_text_and_ratings.do` |
| Delphi classification and Kendall's W | `instruments/delphi_panel.md`, `delphi_statements.csv`, `R/14_delphi.R` |
| Evidence review plan | `docs/evidence_review_log.csv` |
| File formats for the new data | `instruments/data_dictionary.csv` |

## Deliberately not built

- SEM (p8): the protocol makes it conditional on reviewer judgement after validation. `R/12` produces the evidence and stops.
- Stimuli, answer keys and the evidence pack: they must be written and verified by two reviewers.
- Power inputs, ethics approvals, panel recruitment: they need agreement with real people; see the log.
- Manuscript and plain-language brief (Phase 6).

## Reproducibility

Run in a fresh session. `R/master.R` writes `output/r/sessionInfo.txt` and `master.log`; run `renv::init()` then `renv::snapshot()` once to lock versions.
`stata/master.do` writes `output/stata/master.log`. Seeds are fixed in `R/00_setup.R`. Participant-level files stay out of any release (`.gitignore`).
R packages used: dplyr, tidyr, readr, haven, survey, sandwich, nnet, ordinal, lme4, psych, lavaan, quanteda, topicmodels (optional).

## Licence

Code, instruments and documents: MIT (see `LICENSE`). The Ofcom survey data is not included or covered: it is (c) Ofcom, downloaded separately into `data/raw/` under Ofcom's own terms.
