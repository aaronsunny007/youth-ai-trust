# Young people's trust in generative AI

[![CI](https://github.com/aaronsunny007/youth-ai-trust/actions/workflows/ci.yml/badge.svg)](https://github.com/aaronsunny007/youth-ai-trust/actions/workflows/ci.yml)
[![Licence: MIT](https://img.shields.io/badge/licence-MIT-blue.svg)](LICENSE)
![R >= 4.1](https://img.shields.io/badge/R-%E2%89%A5%204.1-276DC3)

A reproducible R workflow, instruments and acceptance tests for a UK research protocol on how young people trust generative AI. It reproduces the protocol's preliminary survey findings from public Ofcom data and provides tested scripts for the behavioural, measurement, interaction and Delphi phases that follow.

> **Status.** Phases 1-2 (survey reproduction and youth comparison) run on real Ofcom data and match all 76 published figures checked. Phases 3-5 are built and tested on **invented** data only; no fieldwork has happened. Stata, which the protocol also names, has not been run. See [Status and limits](#status-and-limits).

## Contents

- [What it does](#what-it-does)
- [Headline results](#headline-results)
- [Quick start](#quick-start)
- [Data](#data)
- [Repository layout](#repository-layout)
- [Verification](#verification)
- [Status and limits](#status-and-limits)
- [Documentation](#documentation)
- [Contributing, citation, licence](#contributing-citation-licence)

## What it does

| Phase | Purpose | Code | State |
|---|---|---|---|
| 1 | Reproduce the adult survey: cohort, weighted estimates, regression family, paired model | `R/01`-`R/05`, independent check in `R/alt/` | Run on real data |
| 2 | Compare the youth survey (13-17) on its own | `R/06` | Run on real data |
| 3 | Source-link reading experiment: power simulation, randomisation, mixed-model analysis | `R/09`-`R/11` | Tested on invented data |
| 4 | Scale validation (EFA, CFA, omega) and human-LLM interaction coding | `R/12`-`R/13` | Tested on invented data |
| 5 | Delphi panel classification and Kendall's W | `R/14` | Tested on invented data |

## Headline results

Preliminary, descriptive, from the Ofcom Adults' Media Literacy Tracker 2025. These are checks that the pipeline reproduces the protocol, not new findings.

| Measure | Result |
|---|---|
| Main analysis group (16-24, AI users, definite trust answer) | 391 people, from 7,533 respondents |
| Weighted share saying they trust AI less (16-24 AI users) | 61.6% (SE 2.3) |
| Factual users vs non-users saying "less" | 54.8% vs 61.2% |
| Primary model, odds ratio for factual use | 0.76 (95% CI 0.48-1.19) |
| Youth survey (13-17), saying "less" | 42.8% |

Every confidence interval in the primary model includes 1: the data cannot separate a small effect from none. Full results and caveats: [`docs/final_project_report.md`](docs/final_project_report.md).

## Quick start

Requires R 4.1 or later. The launcher scripts target Windows PowerShell; on macOS or Linux call `Rscript` directly with the same file names.

```powershell
.\run.ps1 R\env_check.R        # installs missing R packages and lists what is ready
.\run.ps1 R\master.R           # phases 1-2 (needs the raw data, see Data)
.\run.ps1 R\alt\alt_master.R   # independent second implementation
.\run.ps1 R\08b_compare_r_alt.R
.\run.ps1 R\07_acceptance.R --no-stata
```

To exercise phases 3-5 without any real data (about 3 minutes; never touches `data/`):

```powershell
.\run_synthetic.ps1
```

Every number it produces is invented and means nothing. Details for each step: [`docs/usage.md`](docs/usage.md).

## Data

The Ofcom survey files are not in this repository: they are (c) Ofcom and are downloaded separately into `data/raw/`. [`data/raw/README.md`](data/raw/README.md) lists the files and expected names. Participant-level files, including everything under `data/derived/`, are excluded from the repository by design (protocol p13).

## Repository layout

```
R/                 numbered pipeline (00-14), acceptance and comparison scripts
  alt/             independent second implementation of phases 1-2
  synthetic/       generator for the invented test data
stata/             Stata scripts for the same analyses (written, not yet run)
config/            codebook mapping, published values, power-simulation inputs
instruments/       claim worksheet and pool, scale items, codebooks, Delphi materials
docs/              usage guide, research log, final report, reviewer guides
handoff/           instructions for running the Stata scripts elsewhere
output/            result files from the runs (aggregates only)
run*.ps1           PowerShell launchers
```

## Verification

| Check | Result |
|---|---|
| Published counts and estimates (66 adult, 10 youth) | 76 of 76 pass |
| First R run vs independent implementation (410 shared results) | 372 agree to 1e-6 or better; 38 to 1e-3 or better |
| Phases 3-5 scripts, end to end on invented data | all six run |
| CI | every R script parses; the codebook mapping has no unverified rows |

The independent implementation (`R/alt/`) uses base R and `haven` only, with no shared code or cleaned data, and reads the same raw files and codebook.

## Status and limits

- **No Stata run.** The protocol asks for R and Stata. Phase 1 is closed with two independent R implementations instead, recorded as a deviation in [`docs/research_log.md`](docs/research_log.md). The Stata scripts were read line by line against the R code but never executed. To run them, use [`handoff/HANDOFF.md`](handoff/HANDOFF.md).
- **No fieldwork.** The claim pool, power-simulation inputs, ethics approvals, recruitment and all participant data must come from real people. Templates and guides are in `docs/` and `instruments/`.
- **Not built on purpose.** The structural model (the protocol makes it conditional on reviewer judgement) and Phase 6 outputs.

## Documentation

| File | Contents |
|---|---|
| [`docs/usage.md`](docs/usage.md) | Every run command and the map from protocol sections to files |
| [`docs/final_project_report.md`](docs/final_project_report.md) | Results, verification, deviations, what remains |
| [`docs/research_log.md`](docs/research_log.md) | Decisions, deviations and analyst choices |
| [`docs/comparability.md`](docs/comparability.md) | What can and cannot be compared between the two surveys |
| [`docs/claim_pool_guide.md`](docs/claim_pool_guide.md) | How reviewers build the verified claim pool |
| [`docs/power_inputs_questions.md`](docs/power_inputs_questions.md) | Questions to agree the power-simulation inputs |

## Contributing, citation, licence

See [`CONTRIBUTING.md`](CONTRIBUTING.md). To cite the software use [`CITATION.cff`](CITATION.cff) (GitHub's "Cite this repository" button). Code, instruments and documents are MIT licensed ([`LICENSE`](LICENSE)). The Ofcom data is not covered by that licence.

This is an independent project and is not affiliated with Ofcom.
