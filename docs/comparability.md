# Which survey questions can be compared (protocol p3)

| Measure | Adult questionnaire | Youth questionnaire and decision |
|---|---|---|
| Age and routing | S3 = 2 identifies 16-24. A4 requires AI awareness and internet use. | Use the published 13-17 A4 base first. Show 16-17 separately only if available and sufficiently precise. |
| Ever used AI | A2 = 1 before interpreting A3 purposes. | QC39AI = 1 before analysing QC40. Recheck the age and internet conditions for A4. |
| Factual purpose | A3H includes general knowledge, weather and news. | QC40 option 7 covers similar uses. Neither survey isolates news queries. |
| Creative purpose | A3C combines fun and creative activity. | QC40 separates fun (2) and making images or songs (6). Show both, then their union as a sensitivity check. |
| Relative trust | A4 codes 1, 2 and 3 mean more, same and less. Code 4 means unsure. | A4 uses 1, 2 and 3 in the same order. Map 97 to unsure before calculating percentages. |
| Confidence | A5 concerns recognising AI-created material. | A5 asks a related question. Verify both scales before comparison. Confidence is self-reported. |

## Processing rules

- Retain the original response and a harmonised field for each item. Keep unanswered, skipped, unsure and refused responses distinct.
- Verify the respondent key, question labels, legal values and weight distribution separately for each file.
- Use the correct child-level weight for youth answers. Never attach adult data to child records using age or other shared attributes.
- Check the youth estimates against their own published tables (`config/youth_published.csv`). Report each survey separately.
- Age bands overlap, and recruitment and wording differ. A difference between surveys cannot establish an age effect or trend.
