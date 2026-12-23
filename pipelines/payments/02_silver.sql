-- SILVER: clean the payments. No row is lost. Every bronze row goes to exactly one of three tables:
--   payments             clean rows, ready to use
--   payments_duplicates  extra copies of a row that we already have
--   payments_rejected    rows with a bad value, and the reason
-- So: bronze = payments + payments_duplicates + payments_rejected

-- Step 1: check every row. This is a helper table, so it is PRIVATE (only this pipeline sees it).
--   copy_number    1 = first time we see this row, 2 = an exact copy of it
--   reject_reason  empty = the row is fine
-- The CONSTRAINT lines only count problems. You see the counts in the pipeline's data quality view.
CREATE OR REFRESH PRIVATE MATERIALIZED VIEW bank_alerts.silver.payments_checked (
  CONSTRAINT not_a_duplicate EXPECT (copy_number = 1),
  CONSTRAINT valid_time EXPECT (payment_time IS NOT NULL),
  CONSTRAINT valid_amounts EXPECT (amount_received IS NOT NULL AND amount_received > 0 AND amount_paid IS NOT NULL AND amount_paid > 0),
  CONSTRAINT no_bad_values EXPECT (reject_reason = '')
)
AS WITH numbered AS (
  SELECT *,
    row_number() OVER (
      PARTITION BY payment_time, sender_bank_code, sender_account, receiver_bank_code, receiver_account,
        amount_received, currency_received, amount_paid, currency_paid, payment_format, is_laundering
      ORDER BY source_file
    ) AS copy_number
  FROM bank_alerts.bronze.payments_raw
)
SELECT
  -- try_... gives NULL for a bad value instead of stopping the whole pipeline.
  try_to_timestamp(payment_time, 'yyyy/MM/dd HH:mm') AS payment_time,
  sender_bank_code,    -- stays text, so 010 does not become 10
  sender_account,
  receiver_bank_code,  -- stays text
  receiver_account,
  -- DECIMAL is exact. FLOAT would be off by tiny amounts, which is not OK for money.
  -- The file has up to 13 digits before the point and 6 after it.
  try_cast(amount_received AS DECIMAL(22,6)) AS amount_received,
  currency_received,
  try_cast(amount_paid AS DECIMAL(22,6)) AS amount_paid,
  currency_paid,
  payment_format,
  is_laundering = '1' AS is_laundering,  -- true or false
  source_file,
  loaded_at,
  copy_number,
  -- One message for each problem, with the original text. concat_ws skips the empty ones.
  concat_ws('; ',
    CASE WHEN try_to_timestamp(payment_time, 'yyyy/MM/dd HH:mm') IS NULL THEN concat('bad payment_time: ', coalesce(payment_time, 'empty')) END,
    CASE WHEN coalesce(try_cast(amount_received AS DECIMAL(22,6)), 0) <= 0 THEN concat('bad amount_received: ', coalesce(amount_received, 'empty')) END,
    CASE WHEN coalesce(try_cast(amount_paid AS DECIMAL(22,6)), 0) <= 0 THEN concat('bad amount_paid: ', coalesce(amount_paid, 'empty')) END,
    CASE WHEN NOT coalesce(rlike(sender_bank_code, '^[0-9]+$'), false) THEN concat('bad sender_bank_code: ', coalesce(sender_bank_code, 'empty')) END,
    CASE WHEN NOT coalesce(rlike(receiver_bank_code, '^[0-9]+$'), false) THEN concat('bad receiver_bank_code: ', coalesce(receiver_bank_code, 'empty')) END,
    CASE WHEN sender_account IS NULL OR receiver_account IS NULL THEN 'missing account' END,
    CASE WHEN currency_received IS NULL OR currency_paid IS NULL OR payment_format IS NULL THEN 'missing currency or format' END,
    CASE WHEN coalesce(is_laundering, '') NOT IN ('0', '1') THEN concat('bad is_laundering: ', coalesce(is_laundering, 'empty')) END
  ) AS reject_reason
FROM numbered;

-- Step 2: the clean payments.
-- The dataset page says the data covers Sep 1-10, 2022, but some rows are dated Sep 11-18, and most
-- of those are laundering. We keep them and flag them, so nobody is misled by them later.
-- FAIL UPDATE is a safety net: if a bad row ever got here, the pipeline would stop.
CREATE OR REFRESH MATERIALIZED VIEW bank_alerts.silver.payments (
  CONSTRAINT complete_row EXPECT (payment_time IS NOT NULL AND amount_paid > 0 AND amount_received > 0 AND is_laundering IS NOT NULL) ON VIOLATION FAIL UPDATE
)
COMMENT 'Clean synthetic payments: correct types, no exact copies.'
AS SELECT
  * EXCEPT (copy_number, reject_reason),
  payment_time >= TIMESTAMP '2022-09-11 00:00:00' AS is_after_main_period
FROM bank_alerts.silver.payments_checked
WHERE reject_reason = '' AND copy_number = 1;

-- Step 3: the extra copies we removed, kept here so that anyone can see them.
CREATE OR REFRESH MATERIALIZED VIEW bank_alerts.silver.payments_duplicates
COMMENT 'Exact extra copies that were removed from payments.'
AS SELECT * EXCEPT (reject_reason)
FROM bank_alerts.silver.payments_checked
WHERE reject_reason = '' AND copy_number > 1;

-- Step 4: rows with a bad value, and the reason. We expect 0 rows with this file.
CREATE OR REFRESH MATERIALIZED VIEW bank_alerts.silver.payments_rejected
COMMENT 'Rows that failed a check, with the reason.'
AS SELECT *
FROM bank_alerts.silver.payments_checked
WHERE reject_reason <> '';
