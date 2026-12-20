# Two-round Delphi panel (protocol p10-11)

The panel decides which disclosures belong beside a story, which details can sit behind a link, and when a publisher must ask a creator
before changing a contribution. It maps perspectives and makes no population claim.

**Panel.** Planning target 30: six in each of five groups (young adults; parents or carers; independent creators; researchers;
newsroom or technology practitioners). Participants may state overlapping roles and choose a primary group for reporting.
Young advisers and independent creators are paid to co-chair the design session. Recruit through regional arts groups, disability-led networks,
minority-language media and freelance communities. Offer accessible formats, interpretation, expenses and an asynchronous route.

**Scenario.** A newsroom publishes a local transport update. An editor checks an AI-assisted draft against public notices. A freelancer supplies
an illustration. The publisher wants to adapt the image using AI. What do readers need to know, what requires the illustrator's agreement,
and what happens if the update is wrong?

| Stage | Materials and decisions |
|---|---|
| Before round 1 | Advisers revise the scenario and add missing proposals. Agree the rating rule, privacy arrangements and the process for challenging a summary. Advisers review the thresholds below. |
| Round 1 | Collect open comments first. Privately rate each proposal from 1 (strongly oppose) to 5 (strongly support). Allow unable to judge (UTJ). Ask what would change each rating. |
| Feedback | Return group counts where safe, median, interquartile range, reasons for support and minority concerns. A facilitator runs an optional discussion. Provide an equivalent written route. |
| Round 2 | Show each person their own prior score and the anonymous feedback. Invite a private rerating and optional explanation. Give substantively revised statements new identifiers. |

**Statements (`delphi_statements.csv`)** are rated separately so approval of one cannot conceal opposition to another.

**Classification (`R/14_delphi.R`).**
- Shared priority: scores of 4 or 5 from at least 75% of all valid respondents and at least 60% in each group.
- Shared opposition: the same thresholds applied to scores of 1 or 2.
- At least five valid ratings per group are required; otherwise report insufficient coverage separately. Remaining items stay unresolved.
- "Unable to judge" is counted separately and the denominator is reported for every item.
- Kendall's W (tie-corrected) only for a separate ranking of the same proposals by the same participants. Agreement on rank is not endorsement.

**Worked example (fictional).** 24 of 30 respondents support a source label, but only three of six creators do: overall support is 80%,
creator support 50%, so the proposal stays unresolved. `R/14_delphi.R` asserts this on every run.

**Qualitative synthesis.** Two reviewers read a varied set of comments and draft codes for transparency, accountability, permission, credit,
access and privacy (new codes and multiple codes per comment allowed), independently code a shared subset, discuss disagreements and keep a
decision log. Look for exceptions that challenge the dominant interpretation. Record, for each proposal: perspective (who benefits, who carries the cost),
condition (what change would make it acceptable) and decision (original wording, revised wording, reason).

**Return findings.** Share a plain-language summary for factual correction before release. Attribute quotations only where participants explicitly
agreed and identification is safe; use paraphrases for small groups. Return a change log showing which requests were accepted, deferred or declined, and why.
