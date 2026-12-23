# Payments pipeline: results

**The pipeline loaded 5,078,345 raw payments and turned them into 5,078,336 clean ones. No row was lost.**

- Date: 2026-12-23, on Databricks Free Edition
- Code: [01_bronze.sql](../pipelines/payments/01_bronze.sql) and [02_silver.sql](../pipelines/payments/02_silver.sql)
- Checks: [02_check_payments.sql](../notebooks/02_check_payments.sql)

The payments are synthetic (made by IBM). They are not real people, banks or transfers.

## What each table is for

| Table | Rows | What it is for |
|---|---|---|
| `bronze.payments_raw` | 5,078,345 | The file exactly as it came, all text. Loaded in about 25 seconds. |
| `silver.payments` | 5,078,336 | Clean payments with correct types, ready to use |
| `silver.payments_duplicates` | 9 | Exact extra copies, set aside so that anyone can see them |
| `silver.payments_rejected` | 0 | Rows with a bad value, and the reason. This file had none. |

The pipeline also uses a private helper table, `silver.payments_checked`, which checks every row.

The counts add up: 5,078,336 clean + 9 copies + 0 rejected = 5,078,345 raw.

## What is in the clean payments

- **5,177 payments are marked as laundering**, the same number as in the raw file.
- **1,108 payments are dated Sep 11-18, 2022**, after the main period of Sep 1-10. Of these, 655 (59%)
  are laundering. We keep them and flag them in `is_after_main_period`, because a rule could look good
  just by picking those dates.

## A lesson about DECIMAL

`DECIMAL(18,6)` means 18 digits in total, with 6 after the point. That leaves 12 before the point.

The biggest payment is **1,046,302,363,293.48 Yen**, which has 13 digits before the point. So it does
not fit. Our silver code uses `DECIMAL(22,6)`, which leaves room for 16.

Genie Code suggested `DECIMAL(18,6)` when asked to write a cleaning query. Only 1 payment in 5 million
did not fit, but that was enough to stop a query that used its type. The error message suggested turning
off `ansi_mode`. That would hide the error and turn our biggest payment into an empty value, so the
right fix is a bigger type.

**Lesson:** check the biggest value in the full data, not only the number of decimal places.
See the [AI scorecard](ai_scorecard.md).
