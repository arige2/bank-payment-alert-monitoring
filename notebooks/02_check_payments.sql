-- Databricks notebook source
-- MAGIC %md
-- MAGIC # Check the payments
-- MAGIC
-- MAGIC Did every payment arrive, and did the cleaning do what we wanted?
-- MAGIC
-- MAGIC The expected numbers were counted from the original file on the Mac, before the pipeline existed.
-- MAGIC
-- MAGIC - Run **cell 2 before** the pipeline.
-- MAGIC - Run **cells 3 to 9 after** the pipeline.
-- MAGIC
-- MAGIC The payments are synthetic. No cell here calls an AI.

-- COMMAND ----------

-- Cell 2: make the places that the pipeline needs. Safe to run twice.
CREATE SCHEMA IF NOT EXISTS bank_alerts.silver;
CREATE VOLUME IF NOT EXISTS bank_alerts.bronze.payment_files;

-- COMMAND ----------

-- Cell 3: did the whole file arrive in bronze?
-- "header lines" must be 0: the header is not a payment.
SELECT check_name, actual, expected, CASE WHEN actual = expected THEN 'OK' ELSE 'LOOK AT THIS' END AS result
FROM (
  SELECT 1 AS n, 'bronze rows' AS check_name, count(*) AS actual, 5078345 AS expected FROM bank_alerts.bronze.payments_raw
  UNION ALL
  SELECT 2 AS n, 'laundering rows' AS check_name, count_if(is_laundering = '1') AS actual, 5177 AS expected FROM bank_alerts.bronze.payments_raw
  UNION ALL
  SELECT 3 AS n, 'files loaded' AS check_name, count(DISTINCT source_file) AS actual, 1 AS expected FROM bank_alerts.bronze.payments_raw
  UNION ALL
  SELECT 4 AS n, 'header lines loaded by mistake' AS check_name, count_if(payment_time = 'Timestamp') AS actual, 0 AS expected FROM bank_alerts.bronze.payments_raw
)
ORDER BY n;

-- COMMAND ----------

-- Cell 4: look at a few raw rows. Everything is text, and bank codes keep their zeros.
SELECT * FROM bank_alerts.bronze.payments_raw LIMIT 5;

-- COMMAND ----------

-- Cell 5: exact copies in bronze.
-- 9 payments appear twice. That is 18 rows in total, and 9 of them are extra copies.
SELECT count(*) AS payments_that_repeat, sum(copies) AS rows_involved, sum(copies - 1) AS extra_copies
FROM (
  SELECT count(*) AS copies
  FROM bank_alerts.bronze.payments_raw
  GROUP BY payment_time, sender_bank_code, sender_account, receiver_bank_code, receiver_account,
    amount_received, currency_received, amount_paid, currency_paid, payment_format, is_laundering
  HAVING count(*) > 1
);
-- Expected: 9, 18, 9

-- COMMAND ----------

-- Cell 6: where did every row go?
SELECT check_name, actual, expected, CASE WHEN actual = expected THEN 'OK' ELSE 'LOOK AT THIS' END AS result
FROM (
  SELECT 1 AS n, 'clean payments' AS check_name, count(*) AS actual, 5078336 AS expected FROM bank_alerts.silver.payments
  UNION ALL
  SELECT 2 AS n, 'duplicates removed' AS check_name, count(*) AS actual, 9 AS expected FROM bank_alerts.silver.payments_duplicates
  UNION ALL
  SELECT 3 AS n, 'rejected' AS check_name, count(*) AS actual, 0 AS expected FROM bank_alerts.silver.payments_rejected
)
ORDER BY n;

-- COMMAND ----------

-- Cell 7: the most important check. No row may be lost: bronze = clean + duplicates + rejected.
SELECT *,
  CASE WHEN bronze = clean + duplicates + rejected THEN 'OK: no row is lost' ELSE 'LOOK AT THIS' END AS result
FROM (
  SELECT
    (SELECT count(*) FROM bank_alerts.bronze.payments_raw) AS bronze,
    (SELECT count(*) FROM bank_alerts.silver.payments) AS clean,
    (SELECT count(*) FROM bank_alerts.silver.payments_duplicates) AS duplicates,
    (SELECT count(*) FROM bank_alerts.silver.payments_rejected) AS rejected
);

-- COMMAND ----------

-- Cell 8: is the clean table right?
-- None of the 9 extra copies was laundering, so laundering is still 5,177.
-- Every bank code in this file starts with 0. If they had become numbers, that count would be 0.
SELECT check_name, actual, expected, CASE WHEN actual = expected THEN 'OK' ELSE 'LOOK AT THIS' END AS result
FROM (
  SELECT 1 AS n, 'laundering rows' AS check_name, count_if(is_laundering) AS actual, 5177 AS expected FROM bank_alerts.silver.payments
  UNION ALL
  SELECT 2 AS n, 'rows dated Sep 11-18' AS check_name, count_if(is_after_main_period) AS actual, 1108 AS expected FROM bank_alerts.silver.payments
  UNION ALL
  SELECT 3 AS n, 'laundering rows dated Sep 11-18' AS check_name, count_if(is_after_main_period AND is_laundering) AS actual, 655 AS expected FROM bank_alerts.silver.payments
  UNION ALL
  SELECT 4 AS n, 'sender bank codes that start with 0' AS check_name, count_if(sender_bank_code LIKE '0%') AS actual, 5078336 AS expected FROM bank_alerts.silver.payments
)
ORDER BY n;

-- COMMAND ----------

-- Cell 9: read the rows we took out, and why. The second result should be empty.
SELECT * FROM bank_alerts.silver.payments_duplicates ORDER BY payment_time;
SELECT * FROM bank_alerts.silver.payments_rejected LIMIT 100;
