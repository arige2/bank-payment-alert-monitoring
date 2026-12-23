-- Databricks notebook source
-- MAGIC %md
-- MAGIC # AI mapping exam
-- MAGIC
-- MAGIC Can an AI match each field to our standard name? We ask it about all 211 fields, twice:
-- MAGIC - **name_only**: it sees the source and the field name.
-- MAGIC - **with_neighbors**: it also sees the full list of fields in that source, in file order.
-- MAGIC
-- MAGIC Then we mark its answers against our answer key.
-- MAGIC
-- MAGIC Run one cell at a time, from top to bottom. Cell 8 is the only one that calls the AI (422 calls).
-- MAGIC
-- MAGIC The payments are synthetic. The exam uses field names only, never names of people or companies.

-- COMMAND ----------

-- Cell 2: make the places where our data will live.
-- catalog = the project, schema = a folder of tables, volume = a folder of files.
CREATE CATALOG IF NOT EXISTS bank_alerts;
CREATE SCHEMA IF NOT EXISTS bank_alerts.bronze;
CREATE VOLUME IF NOT EXISTS bank_alerts.bronze.reference_files;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Cell 3: upload the answer key (by hand)**
-- MAGIC
-- MAGIC In Catalog, open `bank_alerts` > `bronze` > `reference_files`, choose **Upload to this volume**,
-- MAGIC and pick `docs/column_mapping_answer_key.csv` from the project folder.

-- COMMAND ----------

-- Cell 4: read the CSV file into a table.
-- inferColumnTypes = false keeps every column as text.
-- escape = '"' is needed because some notes contain quote marks, written as "" in the file.
CREATE OR REPLACE TABLE bank_alerts.bronze.mapping_answer_key AS
SELECT source, source_field, standard_field, note
FROM read_files(
  '/Volumes/bank_alerts/bronze/reference_files/column_mapping_answer_key.csv',
  format => 'csv',
  header => true,
  inferColumnTypes => false,
  escape => '"'
);

-- COMMAND ----------

-- Cell 5: check the table before we use it. This cell fails on purpose if a number is wrong.
-- Expected: 211 rows, 211 different fields, 131 standard names, 37 reviewed rows, 0 blank answers.
SELECT
  CASE
    WHEN count(*) = 211
     AND count(DISTINCT source, source_field) = 211
     AND count(DISTINCT standard_field) = 131
     AND count_if(note LIKE 'REVIEWED:%') = 37
     AND count_if(standard_field IS NULL OR trim(standard_field) = '') = 0
    THEN 'OK: 211 rows'
    ELSE raise_error('The answer key did not load correctly. Stop here and check the upload.')
  END AS answer_key_check
FROM bank_alerts.bronze.mapping_answer_key;

-- COMMAND ----------

-- Cell 6: the fields of each source, in the same order as in the real file.
-- A table has no fixed row order, so the order is written out here.
-- These are field names only. There are no answers in this table.
CREATE OR REPLACE TABLE bank_alerts.bronze.exam_field_lists AS
SELECT * FROM VALUES
  ('payments', array(
    'Timestamp',
    'From Bank',
    'Account (column 3)',
    'To Bank',
    'Account (column 5)',
    'Amount Received',
    'Receiving Currency',
    'Amount Paid',
    'Payment Currency',
    'Payment Format',
    'Is Laundering')),
  ('ofac_sdn', array(
    'publshInformation/Publish_Date',
    'publshInformation/Record_Count',
    'sdnEntry/uid',
    'sdnEntry/firstName',
    'sdnEntry/lastName',
    'sdnEntry/title',
    'sdnEntry/sdnType',
    'sdnEntry/remarks',
    'sdnEntry/programList/program',
    'sdnEntry/idList/id/uid',
    'sdnEntry/idList/id/idType',
    'sdnEntry/idList/id/idNumber',
    'sdnEntry/idList/id/idCountry',
    'sdnEntry/idList/id/issueDate',
    'sdnEntry/idList/id/expirationDate',
    'sdnEntry/akaList/aka/uid',
    'sdnEntry/akaList/aka/type',
    'sdnEntry/akaList/aka/category',
    'sdnEntry/akaList/aka/lastName',
    'sdnEntry/akaList/aka/firstName',
    'sdnEntry/addressList/address/uid',
    'sdnEntry/addressList/address/address1',
    'sdnEntry/addressList/address/address2',
    'sdnEntry/addressList/address/address3',
    'sdnEntry/addressList/address/city',
    'sdnEntry/addressList/address/stateOrProvince',
    'sdnEntry/addressList/address/postalCode',
    'sdnEntry/addressList/address/country',
    'sdnEntry/vesselInfo/callSign',
    'sdnEntry/vesselInfo/vesselType',
    'sdnEntry/vesselInfo/vesselFlag',
    'sdnEntry/vesselInfo/vesselOwner',
    'sdnEntry/vesselInfo/tonnage',
    'sdnEntry/vesselInfo/grossRegisteredTonnage',
    'sdnEntry/nationalityList/nationality/uid',
    'sdnEntry/nationalityList/nationality/country',
    'sdnEntry/nationalityList/nationality/mainEntry',
    'sdnEntry/citizenshipList/citizenship/uid',
    'sdnEntry/citizenshipList/citizenship/country',
    'sdnEntry/citizenshipList/citizenship/mainEntry',
    'sdnEntry/dateOfBirthList/dateOfBirthItem/uid',
    'sdnEntry/dateOfBirthList/dateOfBirthItem/dateOfBirth',
    'sdnEntry/dateOfBirthList/dateOfBirthItem/mainEntry',
    'sdnEntry/placeOfBirthList/placeOfBirthItem/uid',
    'sdnEntry/placeOfBirthList/placeOfBirthItem/placeOfBirth',
    'sdnEntry/placeOfBirthList/placeOfBirthItem/mainEntry')),
  ('uk_sanctions_list', array(
    'DateGenerated',
    'Designation/LastUpdated',
    'Designation/DateDesignated',
    'Designation/UniqueID',
    'Designation/OFSIGroupID',
    'Designation/UNReferenceNumber',
    'Designation/Names/Name/Name1',
    'Designation/Names/Name/Name2',
    'Designation/Names/Name/Name3',
    'Designation/Names/Name/Name4',
    'Designation/Names/Name/Name5',
    'Designation/Names/Name/Name6',
    'Designation/Names/Name/NameType',
    'Designation/Names/Name/AliasStrength',
    'Designation/NonLatinNames/NonLatinName/NameNonLatinScript',
    'Designation/NonLatinNames/NonLatinName/NonLatinScriptType',
    'Designation/NonLatinNames/NonLatinName/NonLatinScriptLanguage',
    'Designation/Titles/Title',
    'Designation/RegimeName',
    'Designation/IndividualEntityShip',
    'Designation/DesignationSource',
    'Designation/SanctionsImposed',
    'Designation/SanctionsImposedIndicators/AssetFreeze',
    'Designation/SanctionsImposedIndicators/ArmsEmbargo',
    'Designation/SanctionsImposedIndicators/TargetedArmsEmbargo',
    'Designation/SanctionsImposedIndicators/CharteringOfShips',
    'Designation/SanctionsImposedIndicators/ClosureOfRepresentativeOffices',
    'Designation/SanctionsImposedIndicators/CrewServicingOfShipsAndAircraft',
    'Designation/SanctionsImposedIndicators/Deflag',
    'Designation/SanctionsImposedIndicators/PreventionOfBusinessArrangements',
    'Designation/SanctionsImposedIndicators/ProhibitionOfPortEntry',
    'Designation/SanctionsImposedIndicators/TravelBan',
    'Designation/SanctionsImposedIndicators/PreventionOfCharteringOfShips',
    'Designation/SanctionsImposedIndicators/PreventionOfCharteringOfShipsAndAircraft',
    'Designation/SanctionsImposedIndicators/TechnicalAssistanceRelatedToAircraft',
    'Designation/SanctionsImposedIndicators/TrustServicesSanctions',
    'Designation/SanctionsImposedIndicators/DirectorDisqualificationSanction',
    'Designation/OtherInformation',
    'Designation/UKStatementofReasons',
    'Designation/Addresses/Address/AddressLine1',
    'Designation/Addresses/Address/AddressLine2',
    'Designation/Addresses/Address/AddressLine3',
    'Designation/Addresses/Address/AddressLine4',
    'Designation/Addresses/Address/AddressLine5',
    'Designation/Addresses/Address/AddressLine6',
    'Designation/Addresses/Address/AddressPostalCode',
    'Designation/Addresses/Address/AddressCountry',
    'Designation/ShipDetails/Ship/IMONumbers/IMONumber',
    'Designation/ShipDetails/Ship/CurrentOwnerOperators/CurrentOwnerOperator',
    'Designation/ShipDetails/Ship/PreviousOwnerOperators/PreviousOwnerOperator',
    'Designation/ShipDetails/Ship/CurrentBelievedFlagOfShips/CurrentBelievedFlagOfShip',
    'Designation/ShipDetails/Ship/PreviousFlags/PreviousFlag',
    'Designation/ShipDetails/Ship/TypeOfShipDetails/TypeOfShip',
    'Designation/ShipDetails/Ship/TonnageOfShipDetails/TonnageOfShip',
    'Designation/ShipDetails/Ship/LengthOfShipDetails/LengthOfShip',
    'Designation/ShipDetails/Ship/YearsBuilt/YearBuilt',
    'Designation/PhoneNumbers/PhoneNumber',
    'Designation/Websites/Website',
    'Designation/EmailAddresses/EmailAddress',
    'Designation/IndividualDetails/Individual/DOBs/DOB',
    'Designation/IndividualDetails/Individual/PassportDetails/Passport/PassportNumber',
    'Designation/IndividualDetails/Individual/PassportDetails/Passport/PassportAdditionalInformation',
    'Designation/IndividualDetails/Individual/Nationalities/Nationality',
    'Designation/IndividualDetails/Individual/NationalIdentifierDetails/NationalIdentifier/NationalIdentifierNumber',
    'Designation/IndividualDetails/Individual/NationalIdentifierDetails/NationalIdentifier/NationalIdentifierAdditionalInformation',
    'Designation/IndividualDetails/Individual/Positions/Position',
    'Designation/IndividualDetails/Individual/Genders/Gender',
    'Designation/IndividualDetails/Individual/BirthDetails/Location/TownOfBirth',
    'Designation/IndividualDetails/Individual/BirthDetails/Location/CountryOfBirth',
    'Designation/EntityDetails/Entity/TypeOfEntities/TypeOfEntity',
    'Designation/EntityDetails/Entity/Subsidiaries/Subsidiary',
    'Designation/EntityDetails/Entity/ParentCompanies/ParentCompany',
    'Designation/EntityDetails/Entity/BusinessRegistrationNumbers/BusinessRegistrationNumber')),
  ('un_consolidated', array(
    'CONSOLIDATED_LIST@dateGenerated',
    'INDIVIDUAL (tag name)',
    'INDIVIDUAL/DATAID',
    'INDIVIDUAL/VERSIONNUM',
    'INDIVIDUAL/FIRST_NAME',
    'INDIVIDUAL/SECOND_NAME',
    'INDIVIDUAL/THIRD_NAME',
    'INDIVIDUAL/FOURTH_NAME',
    'INDIVIDUAL/UN_LIST_TYPE',
    'INDIVIDUAL/REFERENCE_NUMBER',
    'INDIVIDUAL/LISTED_ON',
    'INDIVIDUAL/GENDER',
    'INDIVIDUAL/NAME_ORIGINAL_SCRIPT',
    'INDIVIDUAL/COMMENTS1',
    'INDIVIDUAL/HAS_INTERPOL_LINK',
    'INDIVIDUAL/INTERPOL_LINK',
    'INDIVIDUAL/TITLE/VALUE',
    'INDIVIDUAL/DESIGNATION/VALUE',
    'INDIVIDUAL/NATIONALITY/VALUE',
    'INDIVIDUAL/LIST_TYPE/VALUE',
    'INDIVIDUAL/LAST_DAY_UPDATED/VALUE',
    'INDIVIDUAL/LAST_REVIEWED_ON/VALUE',
    'INDIVIDUAL/INDIVIDUAL_ALIAS/QUALITY',
    'INDIVIDUAL/INDIVIDUAL_ALIAS/ALIAS_NAME',
    'INDIVIDUAL/INDIVIDUAL_ALIAS/DATE_OF_BIRTH',
    'INDIVIDUAL/INDIVIDUAL_ALIAS/CITY_OF_BIRTH',
    'INDIVIDUAL/INDIVIDUAL_ALIAS/COUNTRY_OF_BIRTH',
    'INDIVIDUAL/INDIVIDUAL_ALIAS/NOTE',
    'INDIVIDUAL/INDIVIDUAL_ADDRESS/STREET',
    'INDIVIDUAL/INDIVIDUAL_ADDRESS/CITY',
    'INDIVIDUAL/INDIVIDUAL_ADDRESS/STATE_PROVINCE',
    'INDIVIDUAL/INDIVIDUAL_ADDRESS/ZIP_CODE',
    'INDIVIDUAL/INDIVIDUAL_ADDRESS/COUNTRY',
    'INDIVIDUAL/INDIVIDUAL_ADDRESS/NOTE',
    'INDIVIDUAL/INDIVIDUAL_DATE_OF_BIRTH/TYPE_OF_DATE',
    'INDIVIDUAL/INDIVIDUAL_DATE_OF_BIRTH/YEAR',
    'INDIVIDUAL/INDIVIDUAL_DATE_OF_BIRTH/DATE',
    'INDIVIDUAL/INDIVIDUAL_DATE_OF_BIRTH/FROM_YEAR',
    'INDIVIDUAL/INDIVIDUAL_DATE_OF_BIRTH/TO_YEAR',
    'INDIVIDUAL/INDIVIDUAL_DATE_OF_BIRTH/NOTE',
    'INDIVIDUAL/INDIVIDUAL_PLACE_OF_BIRTH/STREET',
    'INDIVIDUAL/INDIVIDUAL_PLACE_OF_BIRTH/CITY',
    'INDIVIDUAL/INDIVIDUAL_PLACE_OF_BIRTH/STATE_PROVINCE',
    'INDIVIDUAL/INDIVIDUAL_PLACE_OF_BIRTH/COUNTRY',
    'INDIVIDUAL/INDIVIDUAL_PLACE_OF_BIRTH/NOTE',
    'INDIVIDUAL/INDIVIDUAL_DOCUMENT/TYPE_OF_DOCUMENT',
    'INDIVIDUAL/INDIVIDUAL_DOCUMENT/TYPE_OF_DOCUMENT2',
    'INDIVIDUAL/INDIVIDUAL_DOCUMENT/NUMBER',
    'INDIVIDUAL/INDIVIDUAL_DOCUMENT/ISSUING_COUNTRY',
    'INDIVIDUAL/INDIVIDUAL_DOCUMENT/DATE_OF_ISSUE',
    'INDIVIDUAL/INDIVIDUAL_DOCUMENT/DATE_OF_EXPIRY',
    'INDIVIDUAL/INDIVIDUAL_DOCUMENT/CITY_OF_ISSUE',
    'INDIVIDUAL/INDIVIDUAL_DOCUMENT/COUNTRY_OF_ISSUE',
    'INDIVIDUAL/INDIVIDUAL_DOCUMENT/NOTE',
    'INDIVIDUAL/SORT_KEY',
    'INDIVIDUAL/SORT_KEY_LAST_MOD',
    'ENTITY (tag name)',
    'ENTITY/DATAID',
    'ENTITY/VERSIONNUM',
    'ENTITY/FIRST_NAME',
    'ENTITY/UN_LIST_TYPE',
    'ENTITY/REFERENCE_NUMBER',
    'ENTITY/LISTED_ON',
    'ENTITY/NAME_ORIGINAL_SCRIPT',
    'ENTITY/COMMENTS1',
    'ENTITY/HAS_INTERPOL_LINK',
    'ENTITY/INTERPOL_LINK',
    'ENTITY/LIST_TYPE/VALUE',
    'ENTITY/LAST_DAY_UPDATED/VALUE',
    'ENTITY/LAST_REVIEWED_ON/VALUE',
    'ENTITY/ENTITY_ALIAS/QUALITY',
    'ENTITY/ENTITY_ALIAS/ALIAS_NAME',
    'ENTITY/ENTITY_ALIAS/NOTE',
    'ENTITY/ENTITY_ADDRESS/STREET',
    'ENTITY/ENTITY_ADDRESS/CITY',
    'ENTITY/ENTITY_ADDRESS/STATE_PROVINCE',
    'ENTITY/ENTITY_ADDRESS/ZIP_CODE',
    'ENTITY/ENTITY_ADDRESS/COUNTRY',
    'ENTITY/ENTITY_ADDRESS/NOTE',
    'ENTITY/SORT_KEY',
    'ENTITY/SORT_KEY_LAST_MOD'))
AS t(source, fields);

-- COMMAND ----------

-- Cell 7: write the exam questions. No AI is called here.
-- Look at a few questions: they must not contain our answers or notes.
-- (A few fields simply have the same name as ours, such as OFAC's remarks. That is fine.)
CREATE OR REPLACE TABLE bank_alerts.bronze.exam_questions AS
SELECT source, source_field, 'name_only' AS round,
  concat('Source: ', source, '\nField: ', source_field) AS question
FROM bank_alerts.bronze.exam_field_lists LATERAL VIEW explode(fields) f AS source_field
UNION ALL
SELECT source, source_field, 'with_neighbors' AS round,
  concat('Source: ', source, '\nField: ', source_field,
         '\nAll fields of this source, in file order: ', array_join(fields, ', ')) AS question
FROM bank_alerts.bronze.exam_field_lists LATERAL VIEW explode(fields) f AS source_field;

SELECT * FROM bank_alerts.bronze.exam_questions WHERE source = 'payments' ORDER BY source_field, round;

-- COMMAND ----------

-- Cell 8: THE EXAM. This is the only cell that calls the AI: 211 fields x 2 rounds = 422 calls.
-- The raw replies are saved, so marking never calls the AI again.
-- IF NOT EXISTS: running this cell again does nothing, so you cannot use up AI quota twice by accident.
-- To really start over, first run: DROP TABLE bank_alerts.bronze.exam_replies;
--
-- What we relied on, from the official ai_classify page (read 2026-12-22):
--   https://docs.databricks.com/aws/en/sql/language-manual/functions/ai_classify
--   * 2 to 500 choices, each 1 to 100 characters. We have 131, and the longest is 54.
--   * The choices are one string holding a JSON list, and may come from a query.
--   * The question and choices together must stay under 1 million tokens. Ours are far smaller.
--   * 'version' is an official option. We pin 2.0, because 2.1 replies in a different shape.
-- The choices are the same 131 names, in A to Z order, for every question in both rounds.
CREATE TABLE IF NOT EXISTS bank_alerts.bronze.exam_replies AS
WITH choices AS (
  SELECT to_json(sort_array(collect_set(standard_field))) AS labels
  FROM bank_alerts.bronze.mapping_answer_key
)
SELECT q.source, q.source_field, q.round, q.question,
  ai_classify(
    q.question,
    c.labels,
    map('version', '2.0',
        'instructions', 'Choose the standard column name that means the same as the given field.')
  ) AS raw_reply,
  current_timestamp() AS asked_at
FROM bank_alerts.bronze.exam_questions q
CROSS JOIN choices c;

-- COMMAND ----------

-- Cell 9: mark the exam, using the saved replies.
-- An error or an empty reply is "not answered". It never counts as right.
CREATE OR REPLACE TABLE bank_alerts.bronze.exam_marks AS
WITH replies AS (
  SELECT source, source_field, round,
    raw_reply:response[0]::string AS ai_answer,
    raw_reply:error_message::string AS error_message
  FROM bank_alerts.bronze.exam_replies
)
SELECT r.*,
  k.standard_field AS correct_answer,
  CASE WHEN k.note LIKE 'REVIEWED:%' THEN 'reviewed by a person' ELSE 'not reviewed' END AS key_status,
  CASE
    WHEN r.error_message IS NOT NULL OR r.ai_answer IS NULL OR r.ai_answer = '' THEN 'not answered'
    WHEN r.ai_answer = k.standard_field THEN 'right'
    ELSE 'wrong'
  END AS mark
FROM replies r
LEFT JOIN bank_alerts.bronze.mapping_answer_key k
  ON r.source = k.source AND r.source_field = k.source_field;

-- COMMAND ----------

-- Cell 10: total score, both rounds together. Expect 422 questions.
SELECT
  count_if(mark = 'right') AS right_answers,
  count_if(mark = 'wrong') AS wrong_answers,
  count_if(mark = 'not answered') AS not_answered,
  count(*) AS questions,
  round(100 * count_if(mark = 'right') / count(*), 1) AS percent_right
FROM bank_alerts.bronze.exam_marks;

-- COMMAND ----------

-- Cell 11: score by round. Did seeing the other fields help?
SELECT round,
  count_if(mark = 'right') AS right_answers,
  count_if(mark = 'wrong') AS wrong_answers,
  count_if(mark = 'not answered') AS not_answered,
  count(*) AS questions,
  round(100 * count_if(mark = 'right') / count(*), 1) AS percent_right
FROM bank_alerts.bronze.exam_marks
GROUP BY round
ORDER BY round;

-- COMMAND ----------

-- Cell 12: score by source and round.
SELECT source, round,
  count_if(mark = 'right') AS right_answers,
  count_if(mark = 'wrong') AS wrong_answers,
  count_if(mark = 'not answered') AS not_answered,
  count(*) AS questions,
  round(100 * count_if(mark = 'right') / count(*), 1) AS percent_right
FROM bank_alerts.bronze.exam_marks
GROUP BY source, round
ORDER BY source, round;

-- COMMAND ----------

-- Cell 13: reviewed and unreviewed rows, scored separately.
-- A person reviewed only 37 of the 211 answers, through 8 grouped questions. The other 174 are a draft,
-- so a "wrong" there may be a mistake in our key, not in the AI.
SELECT key_status, round,
  count_if(mark = 'right') AS right_answers,
  count_if(mark = 'wrong') AS wrong_answers,
  count_if(mark = 'not answered') AS not_answered,
  count(*) AS questions,
  round(100 * count_if(mark = 'right') / count(*), 1) AS percent_right
FROM bank_alerts.bronze.exam_marks
GROUP BY key_status, round
ORDER BY key_status, round;

-- COMMAND ----------

-- Cell 14: every wrong or missing answer, to read by hand.
SELECT source, source_field, round, ai_answer, correct_answer, key_status, mark, error_message
FROM bank_alerts.bronze.exam_marks
WHERE mark <> 'right'
ORDER BY source, source_field, round;
