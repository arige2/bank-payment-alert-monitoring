# AI mapping exam: results

**The AI matched our answer key on 351 of 422 questions (83.2%).** It did better when it could also
see the neighboring fields.

This is a match with our key, not proof of accuracy: a person has checked only 37 of the key's 211 rows.

## What we did

- Date: 2026-12-22, on Databricks Free Edition
- Tool: `ai_classify`, version 2.0
- Task: match each of 211 field names to one of 131 standard names
- Each field was asked about twice, so 422 questions:
  - **name_only**: the AI saw the source and the field name
  - **with_neighbors**: it also saw the full list of fields in that source, in file order
- All 422 questions were answered, in 2 minutes 33 seconds
- Notebook: [01_ai_mapping_exam.sql](../notebooks/01_ai_mapping_exam.sql)

The payments are synthetic. The AI saw field names only, never names of people or companies.

## Scores

| Round | Right | Questions | Score |
|---|---|---|---|
| name_only | 170 | 211 | 80.6% |
| with_neighbors | 181 | 211 | 85.8% |
| **Total** | **351** | **422** | **83.2%** |

| Source | name_only | with_neighbors |
|---|---|---|
| Payments | 10 of 11 | 11 of 11 |
| OFAC (US) | 40 of 46 | 43 of 46 |
| UK | 65 of 73 | 66 of 73 |
| UN | 55 of 81 | 61 of 81 |

| Answer key rows | name_only | with_neighbors |
|---|---|---|
| Reviewed by a person (37) | 20 of 37 | 26 of 37 |
| Not reviewed (174) | 150 of 174 | 155 of 174 |

The reviewed rows score lower because they were chosen for review as the unclear ones. They are the
hard questions.

## The 71 wrong answers

They cover 42 different fields. The groups are our own judgment.

| Group | Wrong answers | What is in it |
|---|---|---|
| The name misleads, and only the data shows the answer | 22 | Fields we marked `not_mapped` (16), OFAC title (2), UN entity alias QUALITY (2), UN entity FIRST_NAME (2) |
| Our own standard names are close to each other | 29 | `entry_type` and `entity_type` (8), middle names and name parts (13), `list_entry_id`, `source_record_id` and other ID names (8) |
| Other mistakes | 20 | For example, an alias's birth country was matched to the person's own birth country |

Two of the counts need a note:
- The 8 for `entry_type` include one answer of `name_last_or_entity`.
- The 13 for names include UK Name5, which was answered `not_mapped` once and `alias_full_name` once.

## What the Account columns taught us

The payment file has two columns called `Account`: column 3 is the sender, column 5 the receiver.

| Test | Column 3 | Column 5 |
|---|---|---|
| Earlier small test, name only, 11 choices | right | wrong (called the sender) |
| This exam, name only | wrong (called the receiver) | right |
| This exam, with neighbors | right | right |

By name alone, the AI was guessing. The neighboring fields gave it the clue it needed.

## Limits

- We ran the exam once. Another run could give slightly different numbers.
- Claude Code drafted the key, and 174 of its 211 rows have not been checked by a person. Some
  "wrong" answers may be mistakes in the key.
- We did not change the key after seeing the AI's answers.
- Do not compare this with the earlier 10 of 11 payment test. That one had 11 choices, this one 131.

## What we learned

- Give the AI the neighboring fields, not only the name.
- Use standard names that are clearly different from each other.
- Show sample values when a name can mislead.
- Let the AI draft the mapping, and let a person check it.
