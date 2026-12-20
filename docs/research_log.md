# Research log

Protocol: *Young people's trust in generative AI*, version 1.0, December 2026 (prepared for Naveen Jakkula).
Independent study using public sources; no affiliation with the BBC or the University of Oxford.

## Status by phase (protocol p14)

| Phase | Output | Ready to progress when | Status |
|---|---|---|---|
| 1. Reproduce | Adult tables, model results, parallel R and Stata logs | Both runs meet the p13 checks | Code written, **not run**: needs the Ofcom adult file and `config/mapping.csv` confirmed |
| 2. Compare | Youth estimates and a wording-difference table | Routing and weights match youth documentation | Code written, **not run**; wording table in `docs/comparability.md` |
| 3. Pilot | Reviewed tasks, scale interviews, power analysis, analysis plan | Approvals, safety checks and pilot decisions recorded | `R/09`, `R/10` written; **stimuli, approvals and agreed power inputs do not exist yet** |
| 4. Assess | Verification accuracy, interaction codes, measurement evidence | Reviewers have checked coding and model diagnostics | `R/11`-`R/13` written; no data |
| 5. Consult | Round summaries, dissent map, creator feedback log | Panel coverage and revisions documented | `R/14` written; no panel recruited |
| 6. Report | Manuscript, plain-language brief, aggregate outputs | An independent reviewer can trace each claim to evidence | Not started |

## Gate: do not collect anything new until all are recorded

- [ ] Institutional review and appropriate approvals (surveys, conversations, Delphi ratings).
- [ ] Accessible explanation of recorded information, reuse, withdrawal limits and support.
- [ ] First pilot restricted to adults (18-24). Including 16-17 later needs age-appropriate consent and a safeguarding plan with the host institution.
- [ ] Participants use supplied fictional material and avoid personal details; names, locations and unrelated disclosures redacted before analysis.
- [ ] Contact key stored separately with limited access.
- [ ] Retention and deletion dates agreed before recruitment.
- [ ] Escalation process approved; collection pauses after unexpected disclosure.
- [ ] Raw chats and identifiable panel responses are never published.

## Decisions the protocol leaves to the analyst (fill in before use)

| Item | Where | Value now | Why it needs a decision |
|---|---|---|---|
| Seed | `R/00_setup.R` | 20261219 | Arbitrary; recorded so allocations and simulations repeat |
| Tolerance for published rounded values | `config/expected.csv` | 0.051 (percent), 0.0051 (odds ratios) | Published values are rounded; the protocol gives a 0.00001 tolerance only for R-versus-Stata comparison |
| Sparse expected count flag | `R/03` | < 5 | Conventional flag; the protocol only says to flag sparse expected counts |
| Paired model weights | `R/05`, `stata/04` | Survey weights used | The protocol does not say. If 1.49 (0.83-2.70) is not reproduced, try the unweighted model and record both |
| Weighted CI method | `R/03`, `stata/02` | Estimate +/- 1.96 SE (the published intervals are symmetric) | The protocol says only "approximate" |
| Claims per reader | `R/10` | 2 supported + 2 contradicted | Protocol says four claims, balanced pool, supported and contradicted included |
| Claims needed for a claim random intercept | `R/11` | 20 | Protocol says "enough distinct claims" |
| Power inputs | `config/power_inputs.csv` | All `PLACEHOLDER` | Agree smallest worthwhile improvement and plausible values with readers and editors; the script refuses to run otherwise. Session questions and plain-language tables: `docs/power_inputs_questions.md` |
| Reader-level test split, near-duplicate flag | `R/13` | 30%, cosine 0.9 | Unspecified in the protocol |
| Bootstrap size for omega | `R/12` | 200 | Unspecified |
| Challenge-to-revision window | `R/13` | the next two turns | "Observable next response" is not defined further |

## Mapping file

`config/mapping.csv` is now filled and set to `VERIFIED` (2026-12-19). Provenance: Ofcom *Adults' Media Literacy Tracker 2025* SPSS file
and *Children and Parents Media Literacy Tracker 2025-26* SPSS file, both public downloads from Ofcom's statistical release calendar
(source data (c) Ofcom). Field names and value codes were read from the SPSS variable and value labels. Check against the protocol:
the cohort counts (7,533 > 3,768 > 3,274 > 501 > 416 > 413 > 411 > 391), the young trust distribution (6.8/26.8/61.6/4.8), the 25-34
figure (46.4), the subgroup shares, the four odds ratios with CIs, and the adjusted probabilities (57.7/64.3/-6.6) were each reproduced
from the raw adult file with an independent stdlib reader. This is a check on the mapping, not a run of the R or Stata scripts.

| Key | Value | Evidence |
|---|---|---|
| Respondent key | `ZID_AUTO` (text GUID, unique) | Scripts make a numeric id from row order |
| Module A | `MODULEA` = 1 | 3,768 rows |
| Weight | `WT` | Positive for 7,501 of 7,533 rows |
| Social grade | `SEG` 1,2 = AB/C1 ; 3,4 = C2/DE ; 5 = unclassified | Cohort 411 reproduced |
| Mode | `P_METHOD` 2 = Web, 3 = CAPI | No CATI cases in cohort |
| Purpose "Don't know" | `A3J` | Needed to reach 411 (one case) |
| Youth | `RESPONSEID`, `WEIGHT`, `ALLOCATEDCHILD_AGE` 14-18 = ages 13-17, 17-18 = ages 16-17, `QC39AI`, `QC40_2` fun, `QC40_6` images, `QC40_7` information | A4 base 825 (327 aged 16-17) matches Ofcom Table 165 |

R run 2026-12-19 (R 4.6.2): all 76 acceptance checks pass. The published p4 subgroup CIs only reproduce with a t quantile on 390 df (analysis sample - 1), not 1.96; both languages now use it. The Stata run has not happened (no licence on this machine).

Smoke test 2026-12-19: R/09 to R/14 were run end to end on synthetic inputs in a throwaway copy (nothing synthetic is in this folder).
It found and fixed three bugs (omega table, text classifier formula, identical omega bootstrap draws). This shows the code runs,
not that any real result is right. Real data, agreed power inputs and a verified claim pool are still needed.

Differences from the protocol text, both handled in code: (1) the youth file codes A4 "Don't know" as 4, not 97 (`code_y_unsure`);
(2) the "purpose known" step needs the A3 "Don't know" flag (`var_purposedk`), which the protocol does not name.

## Specification log (keep the original specification when a model is simplified)

| Date | Model | Change | Reason |
|---|---|---|---|
| | | | |

## Stata read-through (no Stata available, 2026-12-20)

All of `stata/00` to `05` were read line by line against their R counterparts for syntax, variable names, cohort flags, variance conventions and export names. No syntax or logic error was found in the Phase 1 files. Two changes: `02_survey_estimates.do` now warns if `svy: tabulate` does not store `e(p_Pear)`/`e(F_Pear)` (the names are from memory of the Stata manual), and `R/00_setup.R` now creates `data/task`, `data/interaction` and `data/delphi`, because `R/10` failed without them in a fresh copy. This is a read-through, not a run: the first real run may still hit errors.

Known places where the two languages may legitimately differ, all outside the 1e-5 tolerance check (`R/08` marks them `info_only`): chi-square F and p (Stata's design degrees of freedom come from the whole analysis sample, R's from the subpopulation), the multinomial standard errors (Stata `svy: mlogit` is design-robust, R `nnet::multinom` uses the model Hessian), and ordinal cut-point names. Compare conclusions for these by hand.

## Independent second R implementation (2026-12-20)

Reason: no Stata licence available. `R/alt/*.R` re-implements Phase 1 (cohort, weighted estimates, Rao-Scott test, all regressions, paired model, youth survey) with hand-written Newton/BFGS fits and cluster-robust variances. Deviation from the protocol (R and Stata): this is a second R implementation, not a second language; it does not satisfy the Phase 1 two-language criterion. Result: 76/76 acceptance checks in both runs; `output/comparison_r_vs_r2.csv`.

Conventions the independent code had to match (all documented in `R/alt/`): cluster variance uses G/(G-1) only; domain means and the Rao-Scott V use n/(n-1) with n = the whole design; Rao-Scott denominator df = domain respondents - 1; `svyglm` with one person per cluster equals the primary model.

Known: `nnet::multinom` stops at a loose tolerance (coefficients off by up to 5e-4 against an exact Newton fit); the exact values are `alt`'s.
Open risk for the Stata run: Stata's `logit ... vce(cluster id)` also applies (N-1)/(N-k), which R's `HC0` does not; expect small SE differences (about 0.5%) in primary, unweighted, unsure, conf, int and paired rows until one side is aligned.

## Phases 3-5 run on synthetic data (2026-12-20)

`run_synthetic.ps1` ran R/09-14 end to end in `synthetic_run/` on invented data (placeholder power inputs via POWER_DRYRUN, 12-claim sample pool, 200 readers, 240 scale responses, 120 readers' conversations, 30 Delphi panellists). All six scripts completed. Findings are invented and must not be reported. Observed script behaviour to revisit with real data: (1) FIXED: `R/13` built a dense turn-by-turn similarity matrix (3.2 GB at 20,000 turns); it now compares sparse tf-idf rows in chunks of 500 (peak about 440 MB at 20,000 turns, same pairs and cosines as before on the synthetic corpus). The number of flagged pairs is still data-dependent: many repeated short turns ("thanks") flag each other; (2) the `revision` code has no user-turn double coding, so its kappa is NA; (3) `R/14` correctly reports "insufficient coverage" once fewer than 5 valid ratings remain in any group.
