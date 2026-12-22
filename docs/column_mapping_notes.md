# Column mapping notes

> **Status: partly reviewed.** Claude Code drafted this mapping. Sai reviewed the 37 unsure rows
> through 8 grouped questions on 2026-12-22. The other 174 rows have **not** been individually
> checked by a person. If this key is used to score an AI tool, say so next to the score.

## Safety rule

- The payments are **synthetic**: IBM generated them, and no real person or company made them.
- The sanctions lists name **real** people and companies.
- Never link a name from these lists to a payment or account in this project. The two sides share
  naming rules only, never records.

## How to read the answer key

- `source_field` is the exact field name. For the XML lists it is the path from the record's tag,
  such as `sdnEntry/addressList/address/city`.
- The payment file has two columns called `Account`. The key calls them `Account (column 3)`, the
  sender, and `Account (column 5)`, the receiver.
- Bank codes, postal codes and ID numbers stay text, so leading zeros are not lost.
- `not_mapped` means the field was left out on purpose. The note says why.
- `REVIEWED` in a note marks one of the 37 rows that were unsure in the draft and were decided through
  the 8 questions below.
- The UN list has two record types, INDIVIDUAL and ENTITY, so shared fields appear once for each.

## Sources

| Source | Records | Publication date | Terms of use |
|---|---|---|---|
| Payments (HI-Small_Trans.csv) | 5,078,345 | Kaggle file dated 2025-07-08 | Community Data License Agreement - Sharing - Version 1.0 |
| OFAC SDN list | 19,635 | 2026-12-18 | Data.gov lists OFAC's SDN Advanced XML file as CC0 / public domain. No terms were found on OFAC's own pages. |
| UK Sanctions List | 6,478 | 2026-12-22 | Open Government Licence v3.0 (footer of the GOV.UK page) |
| UN consolidated list | 1,008 (733 individuals, 275 entities) | 2026-12-22 | UN website terms: personal, non-commercial use, no redistribution. Read from search results only, because un.org blocked the script. **Check by hand.** |

Download addresses, times, sizes and checksums are in `data/raw/reference/manifest.json`.
Keep the UN file, and tables made from it, off GitHub unless its terms are checked and allow it.

## Decisions (2026-12-22)

"Rows" counts the unsure rows each question covered. Together they make 37.

| # | Topic | Rows | Decision | Reason |
|---|---|---|---|---|
| 1 | Middle names | 7 | Keep `name_middle_1` to `name_middle_4` for the UK and `name_part_2` to `name_part_4` for the UN. | The UK guide says these are never the surname. In the UN list, a second name can be the surname, so one shared name would be wrong. |
| 2 | Titles and jobs | 5 | Split. `honorific_title` for UK Title and UN TITLE. `job_position` for OFAC title, UK Position and UN DESIGNATION. | "Doctor" and "Deputy Director" are two different facts. OFAC's title field mostly holds jobs. |
| 3 | Alias quality | 4 | Move the UN entity QUALITY field to `alias_type`. Keep the other three as `alias_quality`. | For entities, that field only says a.k.a. or f.k.a. That is a type of alias, not how good it is. |
| 4 | ID numbers and documents | 6 | Keep as drafted. | A type plus a number can hold any kind of ID. The two UN country fields sometimes differ, so merging them would lose data. |
| 5 | Sanctions program | 3 | Keep `sanctions_program` for the UK and UN too. | All three publishers use the field to say why an entry is listed. The meaning matches, even though the values do not. |
| 6 | File date and record ID | 4 | Keep `list_published_date`, with a note that it is the file's generated date. Keep DATAID as `source_record_id`. | It is the only date these two files give for the whole list. REFERENCE_NUMBER is the better main ID, because the UK list has a field for it too. |
| 7 | Citizenship, birth place, birth year | 3 | Keep as drafted. | Citizenship and nationality can differ. OFAC's birth place is one piece of text, so splitting it would be guessing. A year alone is not a full date. |
| 8 | Five single fields | 5 | UK TonnageOfShip becomes `vessel_gross_tonnage`. UK CurrentOwnerOperator becomes `vessel_owner_or_operator`. OFAC tonnage, UK AddressLine6 and UKStatementofReasons stay. | The UK guide says its tonnage is gross tonnage, and that an operator may only manage the ship. Address line 6 is not always a city. |

To match question 8, the UK PreviousOwnerOperator field became `vessel_previous_owner_or_operator`.
It is one of the other 174 rows.

Field meanings come from the
[UK format guide](https://www.gov.uk/guidance/format-guide-for-the-uk-sanctions-list), the
[OFAC data specification](https://ofac.treasury.gov/media/29976/download?inline=) and the UN list page.
The UN page blocked the script, so its meanings were read from a search summary.
