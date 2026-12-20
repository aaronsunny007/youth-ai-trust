# Young people's trust in generative AI: project build report

Status date: 2026-12-20. Built from `Youth_AI_Trust_Research_Protocol.pdf` (v1.0, December 2026). Data © Ofcom (public release).

## 1. Summary

The reproducible analysis workflow the protocol specifies is built and has been run. Phases 1 and 2 (the adult survey reproduction and the youth survey comparison) run on the real Ofcom files and match every published figure checked. Phases 3 to 5 (verification task, measurement, human-LLM interactions, Delphi panel) are built and tested only on invented data, because the protocol's fieldwork has not happened.

Two things stop this from being a finished study:

1. **No Stata run.** The protocol asks for R and Stata. No Stata licence was available, so Phase 1 is closed under a recorded deviation: a second, independently written R implementation stands in. The Stata scripts exist but have never been executed.
2. **No fieldwork.** The claim pool, power inputs, ethics approvals, recruitment and all participant data are outside what software can supply.

## 2. What was built

| Area | Where | State |
|---|---|---|
| Adult survey: cohort, weighted estimates, regressions, paired model | `R/00`–`R/05` | Run on real data |
| Youth survey | `R/06` | Run on real data |
| Acceptance tests and cross-run comparison | `R/07`, `R/08`, `R/08b` | Run |
| Independent second R implementation | `R/alt/` | Run |
| Power simulation, randomisation, task analysis | `R/09`–`R/11` | Run on invented data |
| Scale validation, interaction coding, Delphi | `R/12`–`R/14` | Run on invented data |
| Claim pool builder, worksheet, guide, sample claims and evidence pack | `R/10a`, `instruments/`, `docs/claim_pool_guide.md` | Built and tested; real claims not written |
| Stata scripts and hand-off package | `stata/`, `handoff/` | Written, read through, never run |
| Environment check and launchers | `R/env_check.R`, `run.ps1`, `run_synthetic.ps1` | Run |

Data: Ofcom Adults' Media Literacy Tracker 2025 (7,533 respondents) and Children and Parents Media Literacy Tracker 2025–26 (5,008). Nine public files were downloaded with your explicit permission; the respondent key and every raw field name and code are recorded in `config/mapping.csv`, with no unverified rows.

## 3. Results on the real data

The cohort sequence reproduces exactly: 7,533 → 3,768 → 3,274 → 501 → 416 → 413 → 411 → 391. The main analysis group is the 391 respondents aged 16–24 who use AI, answered both purpose questions, and gave a definite trust answer.

**Adult survey (descriptive and preliminary).**
- Among 498 weighted 16–24-year-old AI users, 61.6% (SE 2.3) say they trust AI less than in the past year's comparison; 6.8% more, 26.8% the same, 4.8% unsure. For 25–34s the "less" share is 46.4%.
- Using AI for factual purposes: 54.8% say less (n = 161), against 61.2% for non-users of that purpose (n = 252), a 6.4-point gap. For creative use: 60.9% against 57.2%. Chi-square tests of purpose by trust: factual p = 0.62, creative p = 0.25.
- Primary model (391 people, weights, respondent-level robust SEs): odds ratio for factual use 0.76 (95% CI 0.48–1.19); creative 1.21 (0.78–1.89); social grade C2DE 1.34 (0.84–2.13); in-person survey mode 0.92 (0.51–1.66). Every interval includes 1. The adjusted share saying "less" is 57.7% with factual use against 64.3% without, a 6.6-point difference. The result holds with no weights (OR 0.81) and under both treatments of the 20 unsure answers (0.74 and 0.79).
- Paired model (factual and creative use for the same person): the interaction of purpose with lower trust has OR 1.49 (0.83–2.70), also including 1.
- Weight check: effective sample size 338 of 391; largest weight 2.6 times the mean; smallest cell for the main contrast 64.

Reading: the estimates are consistent with a small lower trust among factual users, but the data cannot distinguish that from no difference.

**Youth survey (13–17, analysed separately).** 825 aware of AI (327 aged 16–17). 42.8% say "less" (16–17s: 43.3%, SE 3.3), 9.2% more, 31.3% the same, 16.7% unsure. Among those aware of AI, 28.1% use it for factual information and 40.9% for fun. Comparability with the adult question is limited and is documented in `docs/comparability.md`.

## 4. Verification

| Check | Result |
|---|---|
| Published counts and estimates (66 adult and 10 youth checks) | 76 of 76 pass in the first R run and in the independent run |
| First R run against the independent implementation (410 shared results) | 372 agree to 1e-6 or better; 38 agree to 1e-3 or better |
| Phases 3 to 5 | All six scripts run end to end on invented data |

The 38 looser agreements are the multinomial model (`nnet` stops at a loose tolerance; the independent exact Newton fit is the more accurate), and the ordinal model and chi-square p-values, where the two runs use slightly different conventions.

The independent implementation uses only base R and `haven`, shares no code or cleaned data with the first run, and reads the same raw files and codebook. It is a check on the code, not on the choice of method.

## 5. Deviations and open risks

1. **Stata (deviation).** Phase 1's two-language criterion is not met. `R/07_acceptance.R --no-stata` closes it with two R implementations, and the log records this. If the protocol owner does not accept the substitute, the Stata run can be done by anyone with a licence using `handoff/stata-handoff.zip` (instructions inside).
2. **Stata scripts are untested.** They were read against the R code line by line and no errors were found, but they have never run. Two behaviours are unverified: how Stata stores the chi-square results, and the batch-run flag in `run_stata.ps1`.
3. **Variance convention.** Stata's `logit … vce(cluster id)` adds a small-sample factor (N−1)/(N−k) that the R runs do not. Expect about 0.5% differences in standard errors when Stata runs, until one side is aligned.
4. **Youth unsure code.** The protocol says 97; this SPSS file codes "don't know" as 4. The mapping file records the change.
5. **Real-data caveats for later phases.** The near-duplicate step now runs in chunks (fixed; peak 440 MB at 20,000 turns); the challenge-to-revision step takes about 10 seconds at 50,000 turns. The `revision` code has no double-coded agreement sample, so its kappa is NA.

## 6. Not done, and who can do it

- **Claim pool.** Two reviewers independently verify each answer key, then run `R/10a_build_pool.R`. A template, guide and 12-claim sample are ready; the sample articles are not written.
- **Power inputs.** Readers and editors agree the placeholder values (questions in `docs/power_inputs_questions.md`); only then does `R/09_power_sim.R` run without its dry-run switch.
- **Ethics, recruitment, fieldwork, Delphi panel, interaction collection.** Nothing in the repository replaces these. Scripts `R/10`–`R/14` need the real files named in `instruments/data_dictionary.csv`.
- **Structural model.** The protocol leaves the decision on SEM to reviewers after measurement results; it is not run.
- **Package lockfile.** `renv` was not set up; the R version and package versions are recorded in `output/r/sessionInfo.txt`.

## 7. How to reproduce

From the project folder in PowerShell:

```powershell
.\run.ps1 R\env_check.R
.\run.ps1 R\master.R
.\run.ps1 R\alt\alt_master.R
.\run.ps1 R\08b_compare_r_alt.R
.\run.ps1 R\07_acceptance.R --no-stata
.\run_synthetic.ps1
```

The first five take a few minutes and need the raw files in `data/raw/`. The last runs phases 3 to 5 on invented data in `synthetic_run\` (about 3 minutes) and never touches the real data folders. Seed 20261219 is fixed throughout. Participant-level files are excluded from any release by `.gitignore` and by the protocol (p13).

## 8. File guide

`README.md` (start here) · `config/` (codebook mapping, expected and published values, power inputs) · `R/` (numbered pipeline, `alt/` second implementation, `synthetic/` test-data generator) · `stata/` and `handoff/` (Stata scripts and package) · `instruments/` (worksheet, pool, scale, codebook, Delphi, evidence pack sample) · `docs/` (research log, comparability, guides, this report) · `output/` (results, acceptance and comparison files).
