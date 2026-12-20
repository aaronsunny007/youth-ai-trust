# Claim pool: how to build and verify it

Protocol section 6 (p7). This is the checklist for the people who write and review the claims. No claim text is supplied here: the protocol asks for short, low-risk **fictional** local news items with a dated evidence pack, and those have to be written by your team.

## What the protocol requires

- Short, low-risk, fictional local news items. The article, AI disclosure, wording, time budget and source documents are identical in both formats.
- A common evidence pack of dated documents.
- Each reader judges four claims drawn from a larger, balanced pool: **two supported and two contradicted** (what `R/10_randomise.R` draws).
- A response is correct only if the judgement **and** the supporting passage match the key.
- Two reviewers verify each answer key independently, then resolve conflicts.

## Files

| File | Who fills it | Purpose |
|---|---|---|
| `instruments/claim_worksheet.csv` | Author and two reviewers | The working sheet. Header only for now. |
| `instruments/claim_pool.csv` | Written by `R/10a_build_pool.R`; do not hand edit | What `R/10_randomise.R` reads. Only fully reviewed rows get `verified = yes`. |
| `instruments/worked_item.csv` | Already there | The protocol's library example, for training and the practice screen. It is kept out of the pool (`story_id = WORKED`). |

## Worksheet columns

| Column | Fill with |
|---|---|
| `claim_id` | Unique, for example `C01` |
| `story_id` | Which story the claim belongs to, for example `S1` |
| `claim_text` | The sentence the reader sees, as written in the article |
| `author_key`, `author_passage` | The author's intended answer: `supported` or `contradicted`, and the evidence-pack document that settles it (an id such as `council_timetable`, as in the worked item) |
| `r1_name`, `r1_key`, `r1_passage` | Reviewer 1, filled **without seeing** the author's key |
| `r2_name`, `r2_key`, `r2_passage` | Reviewer 2, filled without seeing the author's key or reviewer 1's answer |
| `resolution_note` | Required whenever the two reviewers disagree on key or passage: who decided, what was checked in the pack, why |
| `final_key`, `final_passage` | The agreed key and passage. This is what goes into the pool. |

Passage ids must be spelled identically across columns, because the build compares them as text.

## Procedure

1. **Write the evidence pack first.** Dated documents, each with a short id. Every claim must be settled by one identifiable passage.
2. **Write claims.** Per story, mix supported and contradicted claims. Keep them low risk (no health, safety, crime or named real people). Avoid claims that need outside knowledge, because the pack has to be enough.
3. **Reviewers label independently.** Give each reviewer the articles and the pack only, not the author's key. They record the key and the passage that settles it.
4. **Resolve conflicts.** Any difference in key or passage is resolved by discussion against the pack, written in `resolution_note`. If it cannot be settled, drop or rewrite the claim.
5. **Build the pool:** `Rscript R/10a_build_pool.R`. It lists every row it rejected and why (missing label, same person twice, disagreement with no note, final key different from agreed labels), and writes only the rows that pass.
6. **Check balance** from the message it prints. Draw at least 6 supported and 6 contradicted so the pool is genuinely "larger" than four draws; this is also the `claim_pool` figure of 12 in `config/power_inputs.csv`, which should match the real pool size before the power run.
7. **Record** the reviewer names and the date in `docs/research_log.md`, then `N_READERS=<even number> Rscript R/10_randomise.R`.

## Worked example row (illustration, do not copy into the pool)

```
WORKED1, WORKED, "A community library will open on Sunday.", contradicted, council_timetable, ...
```

The timetable lists Monday to Saturday and marks Sunday closed. The correct response is *contradicted* with the timetable identified. Opening the source without reaching the right answer counts as a visit only.

## Points to settle with the reviewers

- Is the passage unit a whole document or a paragraph? Whichever you pick, use the same unit everywhere.
- Can a claim have more than one acceptable passage? The key allows exactly one, so write claims where only one document settles them.
- What counts as "unsure" and what as a withdrawal? The protocol logs them separately, so the task software needs two distinct buttons.
