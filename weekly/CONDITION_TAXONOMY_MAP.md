# Condition Taxonomy Map — Rollout Checkpoint 1

**Status:** First-pass mapping inventory created for all 380 conditions across Weeks 01–14.

**Purpose:** Preserve condition IDs and existing topics while adding one canonical primary taxonomy category and optional secondary tags. This is a classification inventory, not a claim about hidden-data coverage.

## Classification method

- The primary category is assigned from the condition title, existing Atlas topic, and the condition's documented business-context/root-cause text.
- Existing topics are preserved verbatim as `Legacy topic`.
- Secondary tags are used only where a separate cross-cutting concern is clear from the condition description.
- DSR-04 is reserved for timestamp representation/normalization; business calendar, shift, and effective-period decisions belong to BDT-05.
- BDT-02 is used for entity/ownership resolution; DSR-03 is used for canonicalizing identifier representation; DPI-01 is used for row/event uniqueness and deduplication.
- DPI-02 is used for retention/incremental extraction; DPI-03 for late arrival, replay, ordering, and reprocessing; DPI-04 for preserving/selecting historical versions.
- Any category should be revisited if the official DOC's condition explanation contradicts the Atlas description. No hidden dataset assumptions are used.

## Source inventory

| Week | Atlas | Conditions | Atlas source blob SHA |
|---:|---|---:|---|
| 01 | [Week 01 Atlas](./week-01-the-handoff/PROBLEM_ATLAS.html) | 15 | `a2852a4a62879f639f1f99a252b25d482101c0a4` |
| 02 | [Week 02 Atlas](./week-02-the-manifest/PROBLEM_ATLAS.html) | 20 | `aa873f44a65e0f8e42faa3b31befea8d023e57d5` |
| 03 | [Week 03 Atlas](./week-03-the-register/PROBLEM_ATLAS.html) | 19 | `4dc28f22fc96ba9465f14741fd5dd9e97af2b466` |
| 04 | [Week 04 Atlas](./week-04-the-interface/PROBLEM_ATLAS.html) | 33 | `eb6fea321ac2e20d99f669c15c51e68824bded17` |
| 05 | [Week 05 Atlas](./week-05-the-close/PROBLEM_ATLAS.html) | 33 | `613adcb16265849f5f223070abb3d01af5c33555` |
| 06 | [Week 06 Atlas](./week-06-the-dwell/PROBLEM_ATLAS.html) | 34 | `8e77ddb272d7749fd57351eefbc1b087d5e47b58` |
| 07 | [Week 07 Atlas](./week-07-the-timetable/PROBLEM_ATLAS.html) | 30 | `2144efb3e37e43532899f3143e26b9bf3488f73b` |
| 08 | [Week 08 Atlas](./week-08-the-auction/PROBLEM_ATLAS.html) | 30 | `8d149b4e4bb472c13a79f87bb80c40c83beee046` |
| 09 | [Week 09 Atlas](./week-09-the-basket/PROBLEM_ATLAS.html) | 30 | `864e3e109b708e4f9f04dd5cafd7931241aafe80` |
| 10 | [Week 10 Atlas](./week-10-the-ceiling/PROBLEM_ATLAS.html) | 28 | `240d28ca3f7a18fb6f86c245239aa41f9225bbff` |
| 11 | [Week 11 Atlas](./week-11-the-switchboard/PROBLEM_ATLAS.html) | 24 | `d8f080954fc32a20ecab3253d5e2c0f877daf55b` |
| 12 | [Week 12 Atlas](./week-12-the-shot/PROBLEM_ATLAS.html) | 27 | `d0e6fff38a2130c10556c59ec49604faa1901a89` |
| 13 | [Week 13 Atlas](./week-13-the-timecard/PROBLEM_ATLAS.html) | 22 | `1af2fa100ba4a048141c6dbe6e8213f5466a864f` |
| 14 | [Week 14 Atlas](./week-14-the-tap/PROBLEM_ATLAS.html) | 35 | `a1a489d4d006a45c6492f6f97a3aa33b047b7e67` |

**Total:** 380 conditions.

## Category distribution

| Category | Count |
|---|---:|
| DSR-01 | 15 |
| DSR-02 | 37 |
| DSR-03 | 88 |
| DSR-04 | 35 |
| BDT-01 | 16 |
| BDT-02 | 26 |
| BDT-03 | 2 |
| BDT-04 | 14 |
| BDT-05 | 6 |
| BDT-06 | 20 |
| DPI-01 | 6 |
| DPI-02 | 8 |
| DPI-03 | 87 |
| DPI-04 | 20 |
| DPI-05 | 0 |

## Condition-level mapping

Each row retains the existing week-local ID and topic. The summary is a short excerpt/paraphrase of the Atlas condition context; the `Why` column records the taxonomy rationale.

### Week 01

| ID | Condition | Legacy topic | Primary | Secondary | Why |
|---:|---|---|---|---|---|
| 1 | Key order changes | Parsing & schema | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 2 | Broken JSON structure | Parsing & schema | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 3 | Nesting and flattening | Normalization & validation | **DSR-01** | — | The condition concerns source/target field structure, schema selection, or contract-level fields. |
| 4 | Localized key names | Parsing & schema | **DSR-01** | — | The condition concerns source/target field structure, schema selection, or contract-level fields. |
| 5 | Epoch seconds or millis | Time & ordering | **DSR-04** | — | The condition's central requirement is interpreting or normalizing a timestamp, date, clock, timezone, or time encoding. |
| 6 | Nulls spelled as strings | Normalization & validation | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 7 | Padding and casing | Normalization & validation | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 8 | Mixed date formats | Time & ordering | **DSR-04** | — | The condition's central requirement is interpreting or normalizing a timestamp, date, clock, timezone, or time encoding. |
| 9 | Export bookkeeping fields | Normalization & validation | **DSR-01** | — | The condition concerns source/target field structure, schema selection, or contract-level fields. |
| 10 | Plan aliases | Normalization & validation | **BDT-01** | DSR-03 | The condition maps source-specific labels, codes, or vocabulary to a canonical domain meaning. |
| 11 | Numbers as strings | Normalization & validation | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 12 | Emails with display names | Normalization & validation | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 13 | Duplicate records | History & replay | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 14 | Truncated lines | Parsing & schema | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 15 | Plans outside the contract | Identity & relationships | **BDT-06** | BDT-01 | The condition determines whether a record is eligible, valid, billable, or excluded under a business rule. |

### Week 02

| ID | Condition | Legacy topic | Primary | Secondary | Why |
|---:|---|---|---|---|---|
| 1 | Key order changes | Parsing & schema | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 2 | Rung as size, name or number | Normalization & validation | **DSR-03** | — | The condition normalizes a source value into a canonical representation; review the source rationale if this is not the main failure mode. |
| 3 | Nesting and flattening | Normalization & validation | **DSR-01** | — | The condition concerns source/target field structure, schema selection, or contract-level fields. |
| 4 | Job close lines | Parsing & schema | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 5 | Broken JSON structure | Parsing & schema | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 6 | Epoch seconds or millis | Time & ordering | **DSR-04** | — | The condition's central requirement is interpreting or normalizing a timestamp, date, clock, timezone, or time encoding. |
| 7 | Mixed date formats | Time & ordering | **DSR-03** | — | The condition normalizes a source value into a canonical representation; review the source rationale if this is not the main failure mode. |
| 8 | Export bookkeeping fields | Normalization & validation | **DSR-01** | — | The condition concerns source/target field structure, schema selection, or contract-level fields. |
| 9 | Codec tags from 3 toolchains | Normalization & validation | **BDT-01** | DSR-03 | The condition maps source-specific labels, codes, or vocabulary to a canonical domain meaning. |
| 10 | Rate unit drift: bps, Mbps, k | Units & financial logic | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 11 | Length as ms, timecode or ISO | Time & ordering | **BDT-04** | — | The condition calculates, converts, or aggregates a business measurement, quantity, amount, or counter. |
| 12 | Sentinels in place of null | Normalization & validation | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 13 | Padding and casing | Normalization & validation | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 14 | Numbers as strings | Normalization & validation | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 15 | Key names in another case | Parsing & schema | **DSR-01** | — | The condition concerns source/target field structure, schema selection, or contract-level fields. |
| 16 | Nulls spelled as strings | Normalization & validation | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 17 | Truncated lines | Parsing & schema | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 18 | Duplicate records | History & replay | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 19 | Codec outside the contract | Identity & relationships | **BDT-06** | BDT-01 | The condition determines whether a record is eligible, valid, billable, or excluded under a business rule. |
| 20 | Re-delivery of an older run | History & replay | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |

### Week 03

| ID | Condition | Legacy topic | Primary | Secondary | Why |
|---:|---|---|---|---|---|
| 1 | Local time, CDT or CST | Time & ordering | **DSR-04** | — | The condition's central requirement is interpreting or normalizing a timestamp, date, clock, timezone, or time encoding. |
| 2 | Key order changes | Parsing & schema | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 3 | Stamped at the start | Time & ordering | **BDT-05** | DPI-04 | The condition decides which business period, shift, effective rate, calendar date, or time-dependent rule applies. |
| 4 | Fill-in, then the real read | History & replay | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 5 | CDC envelopes | History & replay | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 6 | Running totals, no usage | Normalization & validation | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 7 | Wh in place of kWh | Units & financial logic | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 8 | Head-end bookkeeping fields | Normalization & validation | **DSR-01** | — | The condition concerns source/target field structure, schema selection, or contract-level fields. |
| 9 | JSON as a quoted string | Parsing & schema | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 10 | Padding and casing | Normalization & validation | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 11 | Read flags per maker | Normalization & validation | **BDT-01** | DSR-03 | The condition maps source-specific labels, codes, or vocabulary to a canonical domain meaning. |
| 12 | Broken JSON structure | Parsing & schema | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 13 | Numbers as strings | Normalization & validation | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 14 | Nulls spelled as strings | Normalization & validation | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 15 | Epoch seconds or millis | Time & ordering | **DSR-04** | — | The condition's central requirement is interpreting or normalizing a timestamp, date, clock, timezone, or time encoding. |
| 16 | Duplicate records | History & replay | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 17 | Reads that come in late | History & replay | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 18 | Truncated lines | Parsing & schema | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 19 | Flag outside the contract | Identity & relationships | **BDT-06** | BDT-01 | The condition determines whether a record is eligible, valid, billable, or excluded under a business rule. |

### Week 04

| ID | Condition | Legacy topic | Primary | Secondary | Why |
|---:|---|---|---|---|---|
| 1 | Key order changes | Parsing & schema | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 2 | Extra segments | Parsing & schema | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 3 | Values that are not numbers | Normalization & validation | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 4 | Units as typed | Units & financial logic | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 5 | Test codes, 5 ways | Identity & relationships | **BDT-02** | DPI-05 | The condition resolves an identifier, alias, ownership, or cross-system reference to the correct entity. |
| 6 | Merged chart numbers | Identity & relationships | **BDT-02** | DPI-05 | The condition resolves an identifier, alias, ownership, or cross-system reference to the correct entity. |
| 7 | MRN in 6 forms | Identity & relationships | **BDT-02** | DPI-05 | The condition resolves an identifier, alias, ownership, or cross-system reference to the correct entity. |
| 8 | More than 1 OBX | Parsing & schema | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 9 | Times with no offset | Time & ordering | **DSR-04** | — | The condition's central requirement is interpreting or normalizing a timestamp, date, clock, timezone, or time encoding. |
| 10 | Engine bookkeeping fields | Normalization & validation | **DSR-01** | — | The condition concerns source/target field structure, schema selection, or contract-level fields. |
| 11 | Times in 5 widths | Time & ordering | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 12 | MR numbers from 2 issuers | Identity & relationships | **BDT-02** | DPI-05 | The condition resolves an identifier, alias, ownership, or cross-system reference to the correct entity. |
| 13 | Tests named, not coded | Normalization & validation | **DSR-03** | — | The condition normalizes a source value into a canonical representation; review the source rationale if this is not the main failure mode. |
| 14 | Time in SPM-17 | Time & ordering | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 15 | Revised by a later line | History & replay | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 16 | Time moved to the OBX | Time & ordering | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 17 | LOINC as the alternate code | Identity & relationships | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 18 | Enter typed inside a field | Identity & relationships | **BDT-02** | DPI-05 | The condition resolves an identifier, alias, ownership, or cross-system reference to the correct entity. |
| 19 | Order-level code | Normalization & validation | **DSR-03** | — | The condition normalizes a source value into a canonical representation; review the source rationale if this is not the main failure mode. |
| 20 | Lines split by LF or CRLF | Parsing & schema | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 21 | SI units beside US units | Units & financial logic | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 22 | Batch headers around it | History & replay | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 23 | Padding and casing | Normalization & validation | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 24 | Run time beside the draw | Time & ordering | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 25 | Decimals as written | Units & financial logic | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 26 | OBR-3 with a namespace | Parsing & schema | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 27 | Flags written in the value | Normalization & validation | **BDT-01** | DSR-03 | The condition maps source-specific labels, codes, or vocabulary to a canonical domain meaning. |
| 28 | Withdrawn by W | Normalization & validation | **BDT-06** | BDT-01 | The condition determines whether a record is eligible, valid, billable, or excluded under a business rule. |
| 29 | Duplicate records | History & replay | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 30 | MLLP framing characters | Parsing & schema | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 31 | Backslashes doubled | Parsing & schema | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 32 | Flags outside the list | Identity & relationships | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 33 | Truncated lines | Parsing & schema | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |

### Week 05

| ID | Condition | Legacy topic | Primary | Secondary | Why |
|---:|---|---|---|---|---|
| 1 | Copied on more than 1 night | History & replay | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 2 | Same row twice in 1 batch | History & replay | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 3 | Paid out over several nights | Units & financial logic | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 4 | Landed after the run time | Time & ordering | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 5 | Created on a day with no rate | Units & financial logic | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 6 | Last row lacks older fields | History & replay | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 7 | Money that moved after | Units & financial logic | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 8 | NULL landed as text | History & replay | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 9 | Words of the other gateway | Normalization & validation | **BDT-01** | DSR-03 | The condition maps source-specific labels, codes, or vocabulary to a canonical domain meaning. |
| 10 | 0 and 3 decimal currencies | Units & financial logic | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 11 | Ids that lost their zeros | Identity & relationships | **BDT-03** | BDT-02 | The condition composes related records or pairs events/entities across source rows. |
| 12 | Old rows in a newer batch | History & replay | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 13 | 2 rates for 1 day | Units & financial logic | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 14 | Times in a local offset | Time & ordering | **DSR-04** | — | The condition's central requirement is interpreting or normalizing a timestamp, date, clock, timezone, or time encoding. |
| 15 | More 0 and 3 place money | Units & financial logic | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 16 | Major units, not minor | Units & financial logic | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 17 | A state that came days late | History & replay | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 18 | Epoch time in a text field | Time & ordering | **DSR-04** | — | The condition's central requirement is interpreting or normalizing a timestamp, date, clock, timezone, or time encoding. |
| 19 | A rate that came after the run | Units & financial logic | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 20 | Fixed by hand, same stamp | History & replay | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 21 | Camel case key in the JSON | Parsing & schema | **DSR-01** | — | The condition concerns source/target field structure, schema selection, or contract-level fields. |
| 22 | Country cased or padded | Normalization & validation | **DSR-03** | — | The condition normalizes a source value into a canonical representation; review the source rationale if this is not the main failure mode. |
| 23 | A night the copy never came | Normalization & validation | **DPI-02** | DPI-03 | The condition concerns source retention, incremental extraction, file availability, or durable ingestion across runs. |
| 24 | A day sent twice over | History & replay | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 25 | A seller that went live | Identity & relationships | **BDT-02** | DPI-05 | The condition resolves an identifier, alias, ownership, or cross-system reference to the correct entity. |
| 26 | A seller that moved | Identity & relationships | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 27 | Money taken back later | History & replay | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 28 | Status casing and padding | Normalization & validation | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 29 | UTC time, spelt 3 ways | Time & ordering | **DSR-04** | — | The condition's central requirement is interpreting or normalizing a timestamp, date, clock, timezone, or time encoding. |
| 30 | A seller gone from the copy | Identity & relationships | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 31 | Ids cased by 1 app | Identity & relationships | **BDT-03** | BDT-02 | The condition composes related records or pairs events/entities across source rows. |
| 32 | Blank refs that hold text | Normalization & validation | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 33 | JSON cut at the field width | Identity & relationships | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |

### Week 06

| ID | Condition | Legacy topic | Primary | Secondary | Why |
|---:|---|---|---|---|---|
| 1 | Copied on several nights | Visit history & identity | **DPI-04** | BDT-05 | The condition requires preserving or selecting the correct historical version/snapshot rather than overwriting history with current state. |
| 2 | Charged over several nights | Storage charges & restatements | **BDT-04** | — | The condition calculates, converts, or aggregates a business measurement, quantity, amount, or counter. |
| 3 | Loaded after the run started | Late arrivals & replays | **DPI-02** | DPI-03 | The condition concerns source retention, incremental extraction, file availability, or durable ingestion across runs. |
| 4 | Newest row missing fields | Visit history & identity | **DPI-04** | BDT-05 | The condition requires preserving or selecting the correct historical version/snapshot rather than overwriting history with current state. |
| 5 | The same row twice in a batch | Deduplication | **DPI-01** | — | The condition requires stable row/event identity so duplicate deliveries do not create duplicate logical records. |
| 6 | NULL written as text | Normalization & validation | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 7 | Days charged after the close | Storage charges & restatements | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 8 | Old rows in a newer batch | Late arrivals & replays | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 9 | The gate app's own state words | Normalization & validation | **BDT-01** | DSR-03 | The condition maps source-specific labels, codes, or vocabulary to a canonical domain meaning. |
| 10 | Box numbers spaced or cased | Normalization & validation | **DSR-03** | — | The condition canonicalizes the representation of an identifier or value before matching. |
| 11 | A state that came days late | Late arrivals & replays | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 12 | A rate change during the stay | Tariffs & effective dates | **DPI-04** | BDT-05 | The condition requires preserving or selecting the correct historical version/snapshot rather than overwriting history with current state. |
| 13 | Line codes typed at the gate | Normalization & validation | **DSR-03** | — | The condition normalizes a source value into a canonical representation; review the source rationale if this is not the main failure mode. |
| 14 | Camel-case JSON keys | Booking references & JSON | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 15 | Visit keys with leading zeros | Normalization & validation | **DSR-03** | — | The condition canonicalizes the representation of an identifier or value before matching. |
| 16 | A test line that went live | Shipping line snapshots | **DPI-04** | BDT-05 | The condition requires preserving or selecting the correct historical version/snapshot rather than overwriting history with current state. |
| 17 | A night with no line copy | Shipping line snapshots | **DPI-04** | BDT-05 | The condition requires preserving or selecting the correct historical version/snapshot rather than overwriting history with current state. |
| 18 | Times in the sender's offset | Timestamps & terminal days | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 19 | A line whose agent changed | Shipping line snapshots | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 20 | A line gone from the list | Shipping line snapshots | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 21 | Unloaded near the 06:00 cutoff | Timestamps & terminal days | **DSR-04** | — | The condition's central requirement is interpreting or normalizing a timestamp, date, clock, timezone, or time encoding. |
| 22 | Line codes cased or padded | Normalization & validation | **DSR-03** | — | The condition normalizes a source value into a canonical representation; review the source rationale if this is not the main failure mode. |
| 23 | Status casing and padding | Normalization & validation | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 24 | Local time with no zone | Timestamps & terminal days | **DSR-04** | — | The condition's central requirement is interpreting or normalizing a timestamp, date, clock, timezone, or time encoding. |
| 25 | The same day sent twice | Storage charges & restatements | **DPI-01** | — | The condition requires stable row/event identity so duplicate deliveries do not create duplicate logical records. |
| 26 | Numbers with no check digit | Normalization & validation | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 27 | UTC formatted 3 ways | Timestamps & terminal days | **DSR-04** | — | The condition's central requirement is interpreting or normalizing a timestamp, date, clock, timezone, or time encoding. |
| 28 | Blank refs holding text | Booking references & JSON | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 29 | Epoch seconds as text | Timestamps & terminal days | **DSR-04** | — | The condition's central requirement is interpreting or normalizing a timestamp, date, clock, timezone, or time encoding. |
| 30 | 2 rates for the same day | Tariffs & effective dates | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 31 | The same box on a second visit | Visit history & identity | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 32 | Days waived later | Storage charges & restatements | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 33 | Fixed by hand, same timestamp | Visit history & identity | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 34 | JSON cut short | Booking references & JSON | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |

### Week 07

| ID | Condition | Legacy topic | Primary | Secondary | Why |
|---:|---|---|---|---|---|
| 1 | Times in 3 forms in the files | Times in 3 forms in the files | **DSR-04** | — | The condition's central requirement is interpreting or normalizing a timestamp, date, clock, timezone, or time encoding. |
| 2 | Start dates with dashes | Start dates with dashes | **DSR-03** | — | The condition normalizes a source value into a canonical representation; review the source rationale if this is not the main failure mode. |
| 3 | Times as millis or ISO text | Times as millis or ISO text | **DSR-04** | — | The condition's central requirement is interpreting or normalizing a timestamp, date, clock, timezone, or time encoding. |
| 4 | Start and end, in other words | Start and end, in other words | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 5 | An unplanned extra trip | An unplanned extra trip | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 6 | End rows with no fleet number | End rows with no fleet number | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 7 | Exported after the run began | Exported after the run began | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 8 | NULL written as text | NULL written as text | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 9 | The same row twice in a file | The same row twice in a file | **DPI-01** | — | The condition requires stable row/event identity so duplicate deliveries do not create duplicate logical records. |
| 10 | A trip retimed in a later file | A trip retimed in a later file | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 11 | Fleet numbers in other forms | Fleet numbers in other forms | **DSR-03** | — | The condition canonicalizes the representation of an identifier or value before matching. |
| 12 | A trip past 24:00:00 | A trip past 24:00:00 | **DSR-03** | — | The condition normalizes a source value into a canonical representation; review the source rationale if this is not the main failure mode. |
| 13 | The day left off the row | The day left off the row | **DSR-03** | — | The condition normalizes a source value into a canonical representation; review the source rationale if this is not the main failure mode. |
| 14 | Rail rows after the run began | Rail rows after the run began | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 15 | Dates with dashes in them | Dates with dashes in them | **DSR-03** | — | The condition normalizes a source value into a canonical representation; review the source rationale if this is not the main failure mode. |
| 16 | Left ahead of its time | Left ahead of its time | **DSR-03** | — | The condition normalizes a source value into a canonical representation; review the source rationale if this is not the main failure mode. |
| 17 | Reported across 2 files | Reported across 2 files | **DSR-04** | — | The condition's central requirement is interpreting or normalizing a timestamp, date, clock, timezone, or time encoding. |
| 18 | Trips file after the run began | Trips file after the run began | **DPI-02** | DPI-03 | The condition concerns source retention, incremental extraction, file availability, or durable ingestion across runs. |
| 19 | Old rows sent in a newer file | Old rows sent in a newer file | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 20 | A route id the poller cached | A route id the poller cached | **BDT-02** | DPI-05 | The condition resolves an identifier, alias, ownership, or cross-system reference to the correct entity. |
| 21 | Its end came in days later | Its end came in days later | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 22 | Trip ids with .0 on the end | Trip ids with .0 on the end | **DSR-03** | — | The condition normalizes a source value into a canonical representation; review the source rationale if this is not the main failure mode. |
| 23 | Trip ids with blanks | Trip ids with blanks | **DSR-03** | — | The condition normalizes a source value into a canonical representation; review the source rationale if this is not the main failure mode. |
| 24 | A relief bus took over | A relief bus took over | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 25 | Announced ahead of its day | Announced ahead of its day | **DSR-03** | — | The condition normalizes a source value into a canonical representation; review the source rationale if this is not the main failure mode. |
| 26 | A unit clock not yet set | A unit clock not yet set | **DSR-04** | — | The condition's central requirement is interpreting or normalizing a timestamp, date, clock, timezone, or time encoding. |
| 27 | A cancelled trip | A cancelled trip | **BDT-06** | BDT-01 | The condition determines whether a record is eligible, valid, billable, or excluded under a business rule. |
| 28 | Withdrawn, then it ran | Withdrawn, then it ran | **BDT-06** | BDT-01 | The condition determines whether a record is eligible, valid, billable, or excluded under a business rule. |
| 29 | A trip moved to a new route | A trip moved to a new route | **DSR-03** | — | The condition normalizes a source value into a canonical representation; review the source rationale if this is not the main failure mode. |
| 30 | A file sent again, amended | A file sent again, amended | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |

### Week 08

| ID | Condition | Legacy topic | Primary | Secondary | Why |
|---:|---|---|---|---|---|
| 1 | Ids with = padding on the end | Event identity & normalization | **DSR-03** | — | The condition canonicalizes the representation of an identifier or value before matching. |
| 2 | Times in 3 other forms | Event identity & normalization | **BDT-02** | DPI-05 | The condition resolves an identifier, alias, ownership, or cross-system reference to the correct entity. |
| 3 | An ad someone clicked | Click & fraud settlement | **BDT-06** | BDT-01 | The condition determines whether a record is eligible, valid, billable, or excluded under a business rule. |
| 4 | Events in their writer's words | Event identity & normalization | **BDT-01** | DSR-03 | The condition maps source-specific labels, codes, or vocabulary to a canonical domain meaning. |
| 5 | Slots named the old way | Event identity & normalization | **BDT-02** | DPI-05 | The condition resolves an identifier, alias, ownership, or cross-system reference to the correct entity. |
| 6 | The account's day, not UTC's | Account history & calendar | **DPI-04** | BDT-05 | The condition requires preserving or selecting the correct historical version/snapshot rather than overwriting history with current state. |
| 7 | Copied after the run began | DAG operations & replay | **DPI-02** | DPI-03 | The condition concerns source retention, incremental extraction, file availability, or durable ingestion across runs. |
| 8 | The same row twice in a file | DAG operations & replay | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 9 | Account ids with dashes | Account history & calendar | **DPI-04** | BDT-05 | The condition requires preserving or selecting the correct historical version/snapshot rather than overwriting history with current state. |
| 10 | No account table that run | Account history & calendar | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 11 | Click ids encoded for a URL | Event identity & normalization | **BDT-02** | DPI-05 | The condition resolves an identifier, alias, ownership, or cross-system reference to the correct entity. |
| 12 | Prices in units of money | Click & fraud settlement | **BDT-06** | BDT-01 | The condition determines whether a record is eligible, valid, billable, or excluded under a business rule. |
| 13 | A day's rows sent again | DAG operations & replay | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 14 | NULL written as text | Event identity & normalization | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 15 | Asia's file after the run | DAG operations & replay | **DPI-02** | DPI-03 | The condition concerns source retention, incremental extraction, file availability, or durable ingestion across runs. |
| 16 | A second click, on a sitelink | Click & fraud settlement | **BDT-06** | BDT-01 | The condition determines whether a record is eligible, valid, billable, or excluded under a business rule. |
| 17 | An account that left mid-month | Account history & calendar | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 18 | A click a day ahead of its ad | Click & fraud settlement | **BDT-06** | BDT-01 | The condition determines whether a record is eligible, valid, billable, or excluded under a business rule. |
| 19 | An account id short of its 0 | Account history & calendar | **DPI-04** | BDT-05 | The condition requires preserving or selecting the correct historical version/snapshot rather than overwriting history with current state. |
| 20 | A verdict after the log forgot | Click & fraud settlement | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 21 | An account opened mid-month | Account history & calendar | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 22 | A click the filter ruled out | Click & fraud settlement | **BDT-06** | BDT-01 | The condition determines whether a record is eligible, valid, billable, or excluded under a business rule. |
| 23 | A repeat click priced 0 | Click & fraud settlement | **BDT-06** | BDT-01 | The condition determines whether a record is eligible, valid, billable, or excluded under a business rule. |
| 24 | Flagged, then cleared | Click & fraud settlement | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 25 | A third click on 1 ad | Click & fraud settlement | **BDT-06** | BDT-01 | The condition determines whether a record is eligible, valid, billable, or excluded under a business rule. |
| 26 | A clock change mid-month | Account history & calendar | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 27 | A click refused on the spot | Click & fraud settlement | **BDT-06** | BDT-01 | The condition determines whether a record is eligible, valid, billable, or excluded under a business rule. |
| 28 | Credited the month after | Click & fraud settlement | **BDT-06** | BDT-01 | The condition determines whether a record is eligible, valid, billable, or excluded under a business rule. |
| 29 | An old verdict sent again | Click & fraud settlement | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 30 | An account that moved east | Account history & calendar | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |

### Week 09

| ID | Condition | Legacy topic | Primary | Secondary | Why |
|---:|---|---|---|---|---|
| 1 | An item sold by the pound | Item quantity and weight | **BDT-04** | — | The condition calculates, converts, or aggregates a business measurement, quantity, amount, or counter. |
| 2 | A price changed since ordered | Price history and effective time | **DPI-04** | BDT-05 | The condition requires preserving or selecting the correct historical version/snapshot rather than overwriting history with current state. |
| 3 | Events deleted before a run | Source retention and incremental history | **DPI-04** | BDT-05 | The condition requires preserving or selecting the correct historical version/snapshot rather than overwriting history with current state. |
| 4 | Scanned on the newer app | Item quantity and weight | **BDT-04** | — | The condition calculates, converts, or aggregates a business measurement, quantity, amount, or counter. |
| 5 | A 2 for $5 offer | Price parsing and promotions | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 6 | A label printed at the deli | Barcode and encoded price | **BDT-04** | — | The condition calculates, converts, or aggregates a business measurement, quantity, amount, or counter. |
| 7 | UPCs with a 0 in front | Barcode normalization | **DSR-03** | — | The condition normalizes a source value into a canonical representation; review the source rationale if this is not the main failure mode. |
| 8 | A day sent again whole | Scan-file replay and replacement | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 9 | Times in 2 other forms | Timestamp normalization | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 10 | Tips with $ or USD | Tip parsing and event history | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 11 | A unit taken back out | Scan quantity and reversals | **DSR-03** | — | The condition normalizes a source value into a canonical representation; review the source rationale if this is not the main failure mode. |
| 12 | A scale that reads in ounces | Unit conversion | **DPI-04** | BDT-05 | The condition requires preserving or selecting the correct historical version/snapshot rather than overwriting history with current state. |
| 13 | A tip changed after delivery | Tip parsing and event history | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 14 | NULL written as text | Null and type normalization | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 15 | Each app's own words | Event vocabulary and lifecycle | **BDT-01** | DSR-03 | The condition maps source-specific labels, codes, or vocabulary to a canonical domain meaning. |
| 16 | Order numbers typed with # | Identifier normalization | **BDT-02** | DPI-05 | The condition resolves an identifier, alias, ownership, or cross-system reference to the correct entity. |
| 17 | Copied after the run began | Late-arriving files and incremental processing | **DPI-02** | DPI-03 | The condition concerns source retention, incremental extraction, file availability, or durable ingestion across runs. |
| 18 | An item no longer sold | Price history and effective time | **DPI-04** | BDT-05 | The condition requires preserving or selecting the correct historical version/snapshot rather than overwriting history with current state. |
| 19 | Saved on the phone for hours | Event time versus ingestion time | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 20 | The same scan twice in a file | Scan deduplication | **DPI-01** | — | The condition requires stable row/event identity so duplicate deliveries do not create duplicate logical records. |
| 21 | A replacement turned down | Replacement decisions | **DSR-03** | — | The condition normalizes a source value into a canonical representation; review the source rationale if this is not the main failure mode. |
| 22 | A scan the store took out | Scan-file replay and replacement | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 23 | A tip change synced late | Event time versus ingestion time | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 24 | Ordered ahead of a new price | Price history and effective time | **DPI-04** | BDT-05 | The condition requires preserving or selecting the correct historical version/snapshot rather than overwriting history with current state. |
| 25 | A shelf find priced days later | Price history and late reference data | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 26 | Refused, then taken after all | Replacement decisions | **DSR-03** | — | The condition normalizes a source value into a canonical representation; review the source rationale if this is not the main failure mode. |
| 27 | A day with no price list | Price history and effective time | **DPI-04** | BDT-05 | The condition requires preserving or selecting the correct historical version/snapshot rather than overwriting history with current state. |
| 28 | An order brought back | Order lifecycle | **DSR-03** | — | The condition normalizes a source value into a canonical representation; review the source rationale if this is not the main failure mode. |
| 29 | A cancelled order | Order lifecycle and zero-charge rules | **BDT-06** | BDT-01 | The condition determines whether a record is eligible, valid, billable, or excluded under a business rule. |
| 30 | Picked, then called off | Order lifecycle and zero-charge rules | **BDT-06** | BDT-01 | The condition determines whether a record is eligible, valid, billable, or excluded under a business rule. |

### Week 10

| ID | Condition | Legacy topic | Primary | Secondary | Why |
|---:|---|---|---|---|---|
| 1 | A value typed in 2 parts | METAR token boundaries | **DSR-03** | — | The condition normalizes a source value into a canonical representation; review the source rationale if this is not the main failure mode. |
| 2 | KTS, KM, QNH: units by hand | Units and numeric normalization | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 3 | Key order changes | JSON envelope and metadata | **DSR-01** | — | The condition concerns source/target field structure, schema selection, or contract-level fields. |
| 4 | A time with no Z | Observation time reconstruction | **DSR-04** | — | The condition's central requirement is interpreting or normalizing a timestamp, date, clock, timezone, or time encoding. |
| 5 | A bulletin heading in front | Message framing and continuations | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 6 | Readings below zero | Signed values and temperatures | **DSR-03** | — | The condition normalizes a source value into a canonical representation; review the source rationale if this is not the main failure mode. |
| 7 | Minus signs and loose digits | Signed values and temperatures | **DSR-03** | — | The condition normalizes a source value into a canonical representation; review the source rationale if this is not the main failure mode. |
| 8 | CAVOK in place of numbers | Weather-group semantics | **DSR-03** | — | The condition normalizes a source value into a canonical representation; review the source rationale if this is not the main failure mode. |
| 9 | An = at the end | Message framing and continuations | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 10 | Split over 2 log lines | Message framing and continuations | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 11 | Wind in m/s | Units and numeric normalization | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 12 | Collector bookkeeping fields | JSON envelope and metadata | **DSR-01** | — | The condition concerns source/target field structure, schema selection, or contract-level fields. |
| 13 | NDV and runway range | Visibility and ceiling groups | **DSR-03** | — | The condition normalizes a source value into a canonical representation; review the source rationale if this is not the main failure mode. |
| 14 | TEMPO and BECMG outlooks | Observation versus forecast | **DSR-03** | — | The condition normalizes a source value into a canonical representation; review the source rationale if this is not the main failure mode. |
| 15 | Sent late, after an outage | Observation time reconstruction | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 16 | A date line or a tag kept | Message framing and continuations | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 17 | Local time on the envelope | Observation time reconstruction | **DSR-04** | — | The condition's central requirement is interpreting or normalizing a timestamp, date, clock, timezone, or time encoding. |
| 18 | A line break in the middle | Message framing and continuations | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 19 | Miles with a fraction | Visibility and ceiling groups | **DSR-03** | — | The condition normalizes a source value into a canonical representation; review the source rationale if this is not the main failure mode. |
| 20 | CB or TCU on a layer | Visibility and ceiling groups | **DSR-03** | — | The condition normalizes a source value into a canonical representation; review the source rationale if this is not the main failure mode. |
| 21 | An O typed for a zero | OCR and keyboard normalization | **DSR-03** | — | The condition normalizes a source value into a canonical representation; review the source rationale if this is not the main failure mode. |
| 22 | Sent again with a fix | Corrections and deduplication | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 23 | The relay's own line format | JSON envelope and metadata | **DSR-01** | — | The condition concerns source/target field structure, schema selection, or contract-level fields. |
| 24 | The same line sent twice | Corrections and deduplication | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 25 | The line in lower case | OCR and keyboard normalization | **DSR-03** | — | The condition normalizes a source value into a canonical representation; review the source rationale if this is not the main failure mode. |
| 26 | Sensors out, parts absent | Missing measurements and ceilings | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 27 | VV: a sky no one can see | Missing measurements and ceilings | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 28 | Midnight as hour 2400 | Observation time reconstruction | **DSR-04** | — | The condition's central requirement is interpreting or normalizing a timestamp, date, clock, timezone, or time encoding. |

### Week 11

| ID | Condition | Legacy topic | Primary | Secondary | Why |
|---:|---|---|---|---|---|
| 1 | 10-digit national numbers | Phone normalization | **BDT-02** | DPI-05 | The condition resolves an identifier, alias, ownership, or cross-system reference to the correct entity. |
| 2 | Local time with an offset | Timestamp normalization | **DSR-04** | — | The condition's central requirement is interpreting or normalizing a timestamp, date, clock, timezone, or time encoding. |
| 3 | The cause as text | Call outcome | **BDT-01** | DSR-03 | The condition maps source-specific labels, codes, or vocabulary to a canonical domain meaning. |
| 4 | JSON key order changes | JSON parsing | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 5 | Only billsec, no start of talk | Duration reconstruction | **BDT-04** | — | The condition calculates, converts, or aggregates a business measurement, quantity, amount, or counter. |
| 6 | Digits with no plus | Phone normalization | **DSR-03** | — | The condition canonicalizes the representation of an identifier or value before matching. |
| 7 | Times as YYMMDDhhmmss | Timestamp normalization | **DSR-04** | — | The condition's central requirement is interpreting or normalizing a timestamp, date, clock, timezone, or time encoding. |
| 8 | MOC under another name | Record classification | **BDT-01** | DSR-03 | The condition maps source-specific labels, codes, or vocabulary to a canonical domain meaning. |
| 9 | Zero for a time that never was | Timestamp normalization | **DSR-04** | — | The condition's central requirement is interpreting or normalizing a timestamp, date, clock, timezone, or time encoding. |
| 10 | Spaces and brackets | Phone normalization | **DSR-03** | — | The condition canonicalizes the representation of an identifier or value before matching. |
| 11 | SIP and tel addresses | Phone normalization | **BDT-02** | DPI-05 | The condition resolves an identifier, alias, ownership, or cross-system reference to the correct entity. |
| 12 | Mediation bookkeeping fields | Schema selection | **DSR-01** | — | The condition concerns source/target field structure, schema selection, or contract-level fields. |
| 13 | A long call closed in parts | Stateful aggregation | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 14 | An F after the last digit | Phone normalization | **BDT-02** | DPI-05 | The condition resolves an identifier, alias, ownership, or cross-system reference to the correct entity. |
| 15 | 011 or 00 in front | Phone normalization | **DSR-03** | — | The condition canonicalizes the representation of an identifier or value before matching. |
| 16 | 7-digit dialing next door | Phone normalization | **BDT-02** | DPI-05 | The condition resolves an identifier, alias, ownership, or cross-system reference to the correct entity. |
| 17 | Times in other formats | Timestamp normalization | **DSR-04** | — | The condition's central requirement is interpreting or normalizing a timestamp, date, clock, timezone, or time encoding. |
| 18 | An extension after it | Phone normalization | **DSR-03** | — | The condition canonicalizes the representation of an identifier or value before matching. |
| 19 | A routing number tacked on | Phone normalization | **DSR-03** | — | The condition canonicalizes the representation of an identifier or value before matching. |
| 20 | Cut off in the middle | Partial records | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 21 | The same record twice | Deduplication | **DPI-01** | — | The condition requires stable row/event identity so duplicate deliveries do not create duplicate logical records. |
| 22 | A (0) in the number | Phone normalization | **BDT-02** | DPI-05 | The condition resolves an identifier, alias, ownership, or cross-system reference to the correct entity. |
| 23 | The calling line withheld | Privacy and nulls | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 24 | 911, 411 and star codes | Service codes | **BDT-01** | DSR-03 | The condition maps source-specific labels, codes, or vocabulary to a canonical domain meaning. |

### Week 12

| ID | Condition | Legacy topic | Primary | Secondary | Why |
|---:|---|---|---|---|---|
| 1 | A count that starts above 0 | Counter intervals | **BDT-04** | — | The condition calculates, converts, or aggregates a business measurement, quantity, amount, or counter. |
| 2 | A job no longer on the floor | Temporal dimensions | **BDT-05** | DPI-04 | The condition decides which business period, shift, effective rate, calendar date, or time-dependent rule applies. |
| 3 | Keyed on a number pad | Identifier normalization | **DSR-03** | — | The condition canonicalizes the representation of an identifier or value before matching. |
| 4 | Reads in more than 1 file | Durable ingestion | **DSR-03** | — | The condition normalizes a source value into a canonical representation; review the source rationale if this is not the main failure mode. |
| 5 | Scrap put on a scale | Scrap conversion | **DPI-04** | BDT-05 | The condition requires preserving or selecting the correct historical version/snapshot rather than overwriting history with current state. |
| 6 | Copied after the run began | Late-arriving data | **DPI-02** | DPI-03 | The condition concerns source retention, incremental extraction, file availability, or durable ingestion across runs. |
| 7 | Time as a count of seconds | Timestamp normalization | **DSR-04** | — | The condition's central requirement is interpreting or normalizing a timestamp, date, clock, timezone, or time encoding. |
| 8 | A press under 2 tags | Machine identity | **BDT-02** | DPI-05 | The condition resolves an identifier, alias, ownership, or cross-system reference to the correct entity. |
| 9 | Time on a 1904 clock | Timestamp normalization | **DSR-04** | — | The condition's central requirement is interpreting or normalizing a timestamp, date, clock, timezone, or time encoding. |
| 10 | A count below zero | Counter decoding | **BDT-04** | — | The condition calculates, converts, or aggregates a business measurement, quantity, amount, or counter. |
| 11 | A job typed in by hand | Identifier normalization | **BDT-02** | DPI-05 | The condition resolves an identifier, alias, ownership, or cross-system reference to the correct entity. |
| 12 | A job keyed in late | Correction and replay | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 13 | Polls that got no reply | Quality filtering | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 14 | Scrap in pounds or grams | Unit normalization | **BDT-04** | — | The condition calculates, converts, or aggregates a business measurement, quantity, amount, or counter. |
| 15 | Set aside, then put back on | Interval attribution | **BDT-05** | DPI-04 | The condition decides which business period, shift, effective rate, calendar date, or time-dependent rule applies. |
| 16 | Run 2 of a job, keyed -2 | Identifier normalization | **BDT-02** | DPI-05 | The condition resolves an identifier, alias, ownership, or cross-system reference to the correct entity. |
| 17 | Lost power, back to 0 | Rollover vs restart | **BDT-04** | — | The condition calculates, converts, or aggregates a business measurement, quantity, amount, or counter. |
| 18 | Scrap by the shot | Scrap conversion | **DPI-04** | BDT-05 | The condition requires preserving or selecting the correct historical version/snapshot rather than overwriting history with current state. |
| 19 | Scrap found days later | Late-arriving facts | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 20 | Parts written ea or pc | Unit normalization | **DSR-03** | — | The condition normalizes a source value into a canonical representation; review the source rationale if this is not the main failure mode. |
| 21 | Moved to a second press | Multi-machine aggregation | **BDT-04** | — | The condition calculates, converts, or aggregates a business measurement, quantity, amount, or counter. |
| 22 | Ran 1 short after a mold fix | Effective-dated dimensions | **BDT-05** | DPI-04 | The condition decides which business period, shift, effective rate, calendar date, or time-dependent rule applies. |
| 23 | Rolled past 65,535 to 0 | Counter rollover | **BDT-04** | — | The condition calculates, converts, or aggregates a business measurement, quantity, amount, or counter. |
| 24 | Scrap taken back off | Signed adjustments | **BDT-04** | — | The condition calculates, converts, or aggregates a business measurement, quantity, amount, or counter. |
| 25 | The same ticket twice | Idempotent ingestion | **DPI-01** | — | The condition requires stable row/event identity so duplicate deliveries do not create duplicate logical records. |
| 26 | Flipped sign at 32,767 | Signed counter decoding | **BDT-04** | — | The condition calculates, converts, or aggregates a business measurement, quantity, amount, or counter. |
| 27 | A day the jobs list never came | Snapshot continuity | **DPI-04** | BDT-05 | The condition requires preserving or selecting the correct historical version/snapshot rather than overwriting history with current state. |

### Week 13

| ID | Condition | Legacy topic | Primary | Secondary | Why |
|---:|---|---|---|---|---|
| 1 | A meal in the middle | Meal & break semantics | **DSR-04** | — | The condition's central requirement is interpreting or normalizing a timestamp, date, clock, timezone, or time encoding. |
| 2 | Copied after the run began | Incremental history & replay | **DPI-02** | DPI-03 | The condition concerns source retention, incremental extraction, file availability, or durable ingestion across runs. |
| 3 | Badge with zeros in front | Identifier normalization | **DSR-03** | — | The condition canonicalizes the representation of an identifier or value before matching. |
| 4 | A paid rest break | Meal & break semantics | **DSR-03** | — | The condition normalizes a source value into a canonical representation; review the source rationale if this is not the main failure mode. |
| 5 | MEAL_OUT and MEAL_IN | Direction normalization | **BDT-01** | DSR-03 | The condition maps source-specific labels, codes, or vocabulary to a canonical domain meaning. |
| 6 | The same swipe twice | Deduplication | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 7 | Badge with a code in front | Identifier normalization | **DSR-03** | — | The condition canonicalizes the representation of an identifier or value before matching. |
| 8 | Put in by hand, days later | Late manager edits | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 9 | A punch with no partner | Sequential event pairing | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 10 | Badge with a second owner | Temporal identity joins | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 11 | A shift past midnight | Shift and calendar assignment | **BDT-05** | DPI-04 | The condition decides which business period, shift, effective rate, calendar date, or time-dependent rule applies. |
| 12 | Time on a 12 hour clock | Timestamp normalization | **DSR-04** | — | The condition's central requirement is interpreting or normalizing a timestamp, date, clock, timezone, or time encoding. |
| 13 | A punch struck out later | Late manager edits | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 14 | No longer on HR's list | History retention | **DPI-04** | BDT-05 | The condition requires preserving or selecting the correct historical version/snapshot rather than overwriting history with current state. |
| 15 | IN pressed on the way out | Event corrections & pairing | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 16 | Non-exempt, with a rate | Pay eligibility & rate | **BDT-06** | BDT-01 | The condition determines whether a record is eligible, valid, billable, or excluded under a business rule. |
| 17 | A lost badge, a new number | Temporal identity joins | **BDT-02** | DPI-05 | The condition resolves an identifier, alias, ownership, or cross-system reference to the correct entity. |
| 18 | A night shift over 2 weeks | Shift and calendar assignment | **BDT-05** | DPI-04 | The condition decides which business period, shift, effective rate, calendar date, or time-dependent rule applies. |
| 19 | A raise keyed in early | Effective-dated pay rates | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 20 | A raise keyed in late | Effective-dated pay rates | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 21 | An edit with no E on the id | Identifier normalization | **BDT-02** | DPI-05 | The condition resolves an identifier, alias, ownership, or cross-system reference to the correct entity. |
| 22 | A clock that was offline | Late-arriving events | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |

### Week 14

| ID | Condition | Legacy topic | Primary | Secondary | Why |
|---:|---|---|---|---|---|
| 1 | The OS under its own name | Platform | **BDT-01** | DSR-03 | The condition maps source-specific labels, codes, or vocabulary to a canonical domain meaning. |
| 2 | Times in other units | Timestamps | **DSR-04** | — | The condition's central requirement is interpreting or normalizing a timestamp, date, clock, timezone, or time encoding. |
| 3 | Build number glued on | App version | **DPI-04** | BDT-05 | The condition requires preserving or selecting the correct historical version/snapshot rather than overwriting history with current state. |
| 4 | The wait in a key of its own | Event time | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 5 | Upper case ids | Event identity | **BDT-02** | DPI-05 | The condition resolves an identifier, alias, ownership, or cross-system reference to the correct entity. |
| 6 | Names from a tracking plan | Event names | **BDT-01** | DSR-03 | The condition maps source-specific labels, codes, or vocabulary to a canonical domain meaning. |
| 7 | The flag as text | Debug filtering | **BDT-06** | BDT-01 | The condition determines whether a record is eligible, valid, billable, or excluded under a business rule. |
| 8 | Names in Title Case | Event names | **BDT-01** | DSR-03 | The condition maps source-specific labels, codes, or vocabulary to a canonical domain meaning. |
| 9 | Names in other casings | Event names | **BDT-01** | DSR-03 | The condition maps source-specific labels, codes, or vocabulary to a canonical domain meaning. |
| 10 | Key order changes | JSON parsing | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 11 | An id that is no id | Device identity | **BDT-02** | DPI-05 | The condition resolves an identifier, alias, ownership, or cross-system reference to the correct entity. |
| 12 | Times written as text | Timestamps | **DSR-04** | — | The condition's central requirement is interpreting or normalizing a timestamp, date, clock, timezone, or time encoding. |
| 13 | An anonymous id as the user | User identity | **BDT-02** | DPI-05 | The condition resolves an identifier, alias, ownership, or cross-system reference to the correct entity. |
| 14 | Pixel GET lines | Alternate transport | **DSR-04** | — | The condition's central requirement is interpreting or normalizing a timestamp, date, clock, timezone, or time encoding. |
| 15 | The user id as a float | User identity | **DSR-03** | — | The condition canonicalizes the representation of an identifier or value before matching. |
| 16 | Only a build number | App version | **DPI-04** | BDT-05 | The condition requires preserving or selecting the correct historical version/snapshot rather than overwriting history with current state. |
| 17 | The phone clock is off | Event time | **DSR-04** | — | The condition's central requirement is interpreting or normalizing a timestamp, date, clock, timezone, or time encoding. |
| 18 | Thousands marks in an id | User identity | **DSR-03** | — | The condition canonicalizes the representation of an identifier or value before matching. |
| 19 | A 12 hour clock | Timestamps | **DSR-04** | — | The condition's central requirement is interpreting or normalizing a timestamp, date, clock, timezone, or time encoding. |
| 20 | Collector bookkeeping fields | Envelope fields | **DSR-01** | — | The condition concerns source/target field structure, schema selection, or contract-level fields. |
| 21 | Named by a later sign in | Stateful identity | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 22 | navigator.platform on the web | Platform | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 23 | No send time at all | Event time | **DSR-04** | — | The condition's central requirement is interpreting or normalizing a timestamp, date, clock, timezone, or time encoding. |
| 24 | Sent hours or days late | Late data | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 25 | Sent again by a retry | Idempotency | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 26 | Names off the list | Unknown events | **BDT-06** | BDT-01 | The condition determines whether a record is eligible, valid, billable, or excluded under a business rule. |
| 27 | Numerals of another alphabet | Unicode digits | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 28 | After someone signs out | Shared device | **BDT-02** | DPI-05 | The condition resolves an identifier, alias, ownership, or cross-system reference to the correct entity. |
| 29 | Turkish i and I | Unicode casing | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 30 | Clock reset in between | Event-time fallback | **DSR-04** | — | The condition's central requirement is interpreting or normalizing a timestamp, date, clock, timezone, or time encoding. |
| 31 | Year 2569 or year 0008 | Calendar parsing | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 32 | A UUID run together | Event identity | **DSR-03** | — | The condition canonicalizes the representation of an identifier or value before matching. |
| 33 | A word where the user goes | Anonymous markers | **BDT-02** | DPI-05 | The condition resolves an identifier, alias, ownership, or cross-system reference to the correct entity. |
| 34 | Keys in camelCase | Field names | **DSR-01** | — | The condition concerns source/target field structure, schema selection, or contract-level fields. |
| 35 | User id as a number | User identity | **DSR-03** | — | The condition canonicalizes the representation of an identifier or value before matching. |

## Checkpoint validation

- [x] 14 Atlas condition arrays located and parsed.
- [x] 380 total condition records mapped; no week-local condition IDs renumbered.
- [x] Every row has exactly one valid primary category.
- [x] Secondary tags, when present, use valid category IDs.
- [ ] Manual review of boundary cases against each official `Week_X_DOC.md` remains part of the next checkpoint.
- [ ] Weekly Atlas HTML metadata and filters are not yet modified in this checkpoint.
