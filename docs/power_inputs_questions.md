# Power inputs: questions for readers and editors

Protocol section 6 (p7): *agree the smallest worthwhile improvement with readers and editors, simulate candidate sample sizes over plausible baseline accuracy, reader dependence, story variation and dropout, choose the smallest design reaching 80% power for a two-sided 5% test, and record the decision before recruitment.*

`R/09_power_sim.R` reads `config/power_inputs.csv`. It will not run for real while any row says `PLACEHOLDER`. Replace the value, then change the status to `AGREED`. Nothing here is a recommended number: the protocol gives none, and the current values are only there so the code can run.

Run it with the people in one session, one question at a time. Write the answers and who gave them in `docs/research_log.md`.

## 1. Smallest worthwhile improvement (`effect`)

The primary outcome is the share of claims a reader gets fully right (correct judgement **and** correct passage), compared between links beside the claims (inline) and a separate list.

- **Editors:** If inline links lifted the share of claims verified correctly by 5, 10 or 15 percentage points, which is the smallest lift that would make you change how you publish links?
- **Readers:** Would you notice the difference between, say, 2 in 4 and 3 in 4 claims checked correctly?
- Record as a proportion, for example `0.10` means 10 points. List more than one (`0.05;0.10`) if the group will not settle on one; the script then reports a design for each.

## 2. Baseline accuracy in the list format (`baseline`)

Share of claims answered correctly under the **strict** scoring rule (right judgement and right passage), when the sources sit in a separate list.

- **Readers:** With the sources in a list, out of four claims, how many would you expect a typical person your age to get completely right, with the passage?
- **Editors:** From your own checking or audience feedback, how often do readers who open a source actually reach the right conclusion?
- Strict scoring means this is lower than a plain "right or wrong" rate. Ask for a low, a middle and a high guess (the placeholder is `0.4;0.5;0.6`) rather than one number.

## 3. How much readers differ from each other (`reader_sd`)

Some readers are careful and some are not, whatever the format. The more they differ, the more readers are needed. The value is a spread on the log-odds scale, which is hard to judge directly, so ask in plain terms and read the answer off this table. It shows the range holding the middle 80% of readers (10th to 90th percentile) of their personal accuracy, for the two spreads in the placeholders, when claim difficulty is moderate (`claim_sd` 0.5):

| Typical accuracy (`baseline`) | `reader_sd` 0.5: middle 80% of readers | `reader_sd` 1.0: middle 80% of readers |
|---|---|---|
| 40% | 26% to 54% | 15% to 68% |
| 50% | 35% to 65% | 23% to 77% |
| 60% | 46% to 74% | 32% to 85% |

- **Question to the group:** Picture 10 readers of the same age. Would the best of them get close to everything right and the weakest close to nothing (wide, `1.0`), or would most land fairly near the middle (narrower, `0.5`)? Agree the row that looks right. Keep both values in the file if there is no agreement.

## 4. How much claims differ in difficulty (`claim_sd`)

Some claims are easy to settle from the pack and some are not. The same style of table, for the range of claim difficulty (the share of readers who would answer a claim correctly, 10th to 90th percentile claim), when readers differ moderately (`reader_sd` 0.5):

| Typical accuracy (`baseline`) | `claim_sd` 0.5 | `claim_sd` 1.0 |
|---|---|---|
| 40% | 26% to 54% | 15% to 68% |
| 50% | 35% to 65% | 23% to 77% |
| 60% | 46% to 74% | 32% to 85% |

- **Editors and reviewers writing the claims:** Will you be able to keep the claims roughly equally hard to settle? If some will be much harder than others (long documents, indirect evidence), choose the wider value.
- A small pool makes claim differences matter more. Note the planned size from `docs/claim_pool_guide.md` (`claim_pool`).

## 5. Dropout (`dropout`)

Share of recruited readers who never produce usable answers (withdrew, timed out, failed an attention check). Unsure answers are **not** dropout: they are logged and scored as not correct.

- **Whoever runs recruitment:** Of readers who start comparable online tasks with your recruiters, what share do not finish? What would a bad week look like?
- Record two values, an expected and a pessimistic one (placeholder `0.05;0.15`).

## 6. Pool size (`claim_pool`)

Number of verified claims available. Set it to the real count after `R/10a_build_pool.R`, not to a hoped-for number.

## 7. Candidate sample sizes (`n_per_arm`)

Readers per format (so the total is double). Ask the person who controls the budget and recruitment channel:

- What is the most readers per arm you could realistically recruit, across student and non-student settings, in the time and money available? That is the **documented feasibility limit** the protocol says to stop at. Make sure the largest candidate in the list reaches that limit, otherwise the script cannot tell you whether it is enough.
- What is the smallest number worth running at all?

## 8. Simulation runs (`nsim`)

Analyst's call, already `1000` (status `ANALYST`). Raise to 5000 for the final figures if the power curve looks noisy near 80%.

## After the session

1. Edit `config/power_inputs.csv`: put in the agreed values and change `PLACEHOLDER` to `AGREED` on each row.
2. Add the decision (values, who agreed, date) to `docs/research_log.md` before recruitment starts.
3. `Rscript R/09_power_sim.R` writes `output/r/power_table.csv`, `power_smallest_design.csv` and prints the smallest readers-per-arm that covers every scenario reaching 80% power.
4. If no scenario reaches 80% inside the feasibility limit, the protocol's answer is to stop at the limit and document it, not to relax the effect size without recording why.

## Things the simulation does not model (so do not ask people to estimate them)

- Reader draws claims **with replacement** from the pool, so a small pool can show one claim twice, which the real draw (`R/10`, two supported and two contradicted, no repeats) does not allow. With a pool of 12 or more the difference is small.
- It uses a plain two-group t test on reader-level accuracy, not the mixed model in section 5 of the protocol. It is a planning figure, not the final analysis.
- The effect is applied as the same change in overall accuracy for every claim and reader, with no interaction by story.
