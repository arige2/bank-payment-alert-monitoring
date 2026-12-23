# AI scorecard

A record of what AI tools got right and wrong in my projects, and how each answer was checked.

| Date | Tool | Task | What was right | What was wrong | How it was checked |
|---|---|---|---|---|---|
| 2026-12-22 | Genie Code | Row count and explanation of a table from the earlier NJ school project | 2,357 rows, matched by a separate COUNT | It said `risk_tier` combines rank and label. The notebook code sets it from `risk_probability` only. | Ran COUNT and read the code |
| 2026-12-22 | Databricks ai_classify v2.0 (Free Edition) | Match the 11 payment columns to standard names, from the column name only, with 11 choices | 10 of 11 | It called `Account (column 5)` `sender_account`. The key says `receiver_account`. It gave `sender_account` for both Account columns. | Sai compared each row with the answer key |
| 2026-12-22 | Databricks ai_classify v2.0 (Free Edition) | Ask again about `Account (column 5)`, this time with the file's column order given | `receiver_account` | Nothing. This is one retry after a known mistake, so the 10 of 11 score above does not change. | Compared with the answer key |
| 2026-12-22 | Databricks ai_classify v2.0 (Free Edition) | Match all 211 fields to 131 standard names, asked twice: name only, then with neighboring fields (422 questions) | 351 of 422 (83.2%). Name only: 170 of 211 (80.6%). With neighbors: 181 of 211 (85.8%). | 71 answers, over 42 fields. 22 had misleading names, 29 hit our own similar standard names, 20 were other mistakes. | Marked by SQL against the answer key. 174 of the 211 key rows are not checked by a person. Details: [ai_mapping_exam_results.md](ai_mapping_exam_results.md) |
