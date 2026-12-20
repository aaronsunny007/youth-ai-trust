# Raw Ofcom data (not in this repository)

These files are (c) Ofcom and are downloaded from Ofcom's public research pages. Place them here, unmodified and read-only. The pipeline expects these names:

| File | What it is |
|---|---|
| `adult_2025.sav` | Adults' Media Literacy Tracker 2025, respondent file (7,533 rows) |
| `adult_2025_codebook.xlsx`, `adult_2025_questionnaire.pdf`, `adult_2025_technical_report.pdf`, `adult_2025_data_tables.pdf` | Documentation for the adult survey |
| `youth_2025_26.sav` | Children and Parents Media Literacy Tracker 2025-26, respondent file (5,008 rows) |
| `youth_2025_26_questionnaire.pdf`, `youth_2025_26_technical_report.pdf`, `youth_2025_26_data_tables_main.xlsx` | Documentation for the youth survey |

Only the two `.sav` files are read by the code. If Ofcom reissues a file, re-check `config/mapping.csv` against it, then run `R/env_check.R`.
