-- BRONZE: load the payment file exactly as it is. Every column stays text.
--
-- The file's header has two columns called "Account", and a table cannot have two columns
-- with the same name. So we skip the header line and name the 11 columns ourselves, by position:
--   column 3 = the sender's account, column 5 = the receiver's account.
--
-- STREAMING TABLE = it remembers which files it has loaded, so running it again adds no copies.
-- Keep only HI-Small_Trans.csv in this volume: any other file there would be loaded too.

CREATE OR REFRESH STREAMING TABLE bank_alerts.bronze.payments_raw
COMMENT 'Synthetic IBM payments, as they are in the file. All columns are text.'
AS SELECT
  payment_time,
  sender_bank_code,
  sender_account,
  receiver_bank_code,
  receiver_account,
  amount_received,
  currency_received,
  amount_paid,
  currency_paid,
  payment_format,
  is_laundering,
  _metadata.file_name AS source_file,
  current_timestamp() AS loaded_at
FROM STREAM read_files(
  '/Volumes/bank_alerts/bronze/payment_files/',
  format => 'csv',
  header => false,
  skipRows => 1,
  schema => 'payment_time STRING, sender_bank_code STRING, sender_account STRING, receiver_bank_code STRING, receiver_account STRING, amount_received STRING, currency_received STRING, amount_paid STRING, currency_paid STRING, payment_format STRING, is_laundering STRING'
);
