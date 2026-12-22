# AI scorecard

A record of what AI tools got right and wrong in my projects, and how each answer was checked.

| Date | Tool | Task | What was right | What was wrong | How it was checked |
|---|---|---|---|---|---|
| 2026-12-22 | Genie Code | Row count and explanation of a table from the earlier NJ school project | 2,357 rows, matched by a separate COUNT | It said `risk_tier` combines rank and label. The notebook code sets it from `risk_probability` only. | Ran COUNT and read the code |
