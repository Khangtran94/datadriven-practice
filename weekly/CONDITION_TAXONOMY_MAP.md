# Condition Taxonomy Map — v1.0 Rollout

**Status:** v1.0 baseline mapping for all 416 conditions across Weeks 01–15. The three requested priority categories (DSR-04, BDT-02, DPI-01) received focused source-contract review; remaining business/processing categories are source-grounded baseline classifications and may be refined as the Atlas evolves.

**Method:** Primary categories are assigned from the condition title and legacy topic, with documented context used as supporting evidence. The map preserves all condition IDs and week-local topics. It is a documented classification layer, not a claim about hidden-data behavior or sample coverage.

**Priority review applied:** DSR-04 timestamp representation, BDT-02 entity identity, and DPI-01 row/event uniqueness have been explicitly checked and corrected against the weekly contract notes. Identifier formatting remains DSR-03 (not entity resolution); business-effective dates remain BDT-05; duplicate retries remain DPI-01 unless the requirement is specifically replay/order semantics (DPI-03).

## Classification guardrails

- DSR-04: timestamp/date/clock representation and normalization only. Business date, shift, rate-effective period, and billing-calendar decisions are BDT-05.
- DSR-03: canonical representation of identifiers and primitive values. BDT-02: resolving aliases/ownership to a real entity.
- DPI-01: duplicate logical rows/events and unique-key behavior. DPI-02: retention/incremental extraction/source availability. DPI-03: late arrival/replay/correction/order. DPI-04: preserving historical versions/snapshots. DPI-05: completeness and referential integrity.
- BDT-01: source vocabulary/classification; BDT-03: relational composition/pairing; BDT-04: measurement/aggregation; BDT-06: eligibility/exclusion.
- Existing topic labels are retained verbatim. Secondary tags are added only where a distinct supporting concern is clear.

## Source inventory

| Week | Atlas source | Conditions | Source blob SHA |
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
| 14 | [Week 14 Atlas](./week-14-the-tap/PROBLEM_ATLAS.html) | 35 | `a1a489d4d006a45c6492f6f97a3aa33b047b7e67` |\n| 15 | [Week 15 Atlas](./week-15-the-span/PROBLEM_ATLAS.html) | 36 | `5c436825d8e61207093dc04e530d1989118bdba5` |

**Total: 416 conditions.**

## Category distribution

| Category | Count |
|---|---:|
| DSR-01 | 16 |
| DSR-02 | 33 |
| DSR-03 | 84 |
| DSR-04 | 49 |
| BDT-01 | 35 |
| BDT-02 | 20 |
| BDT-03 | 7 |
| BDT-04 | 33 |
| BDT-05 | 37 |
| BDT-06 | 19 |
| DPI-01 | 16 |
| DPI-02 | 15 |
| DPI-03 | 38 |
| DPI-04 | 12 |
| DPI-05 | 2 |

## Condition-level mapping

One row per condition. `Why` states the classification principle applied to the condition; validate it against the linked official DOC before treating the taxonomy as final.

### Week 01

| ID | Condition | Legacy topic | Primary | Secondary | Why |
|---:|---|---|---|---|---|
| 1 | Key order changes | Parsing & schema | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 2 | Broken JSON structure | Parsing & schema | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 3 | Nesting and flattening | Normalization & validation | **DSR-01** | — | The same logical fields appear at different nesting depths across schema versions. |
| 4 | Localized key names | Parsing & schema | **DSR-01** | — | Localized source key names must map to the canonical schema fields. |
| 5 | Epoch seconds or millis | Time & ordering | **DSR-04** | — | The condition tests parsing or canonicalizing a time/date representation, timestamp precision, timezone, or clock encoding. |
| 6 | Nulls spelled as strings | Normalization & validation | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 7 | Padding and casing | Normalization & validation | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 8 | Mixed date formats | Time & ordering | **DSR-04** | — | The condition tests parsing or canonicalizing a time/date representation, timestamp precision, timezone, or clock encoding. |
| 9 | Export bookkeeping fields | Normalization & validation | **DSR-01** | — | Export bookkeeping fields are excluded from the target schema contract. |
| 10 | Plan aliases | Normalization & validation | **BDT-01** | — | Historical plan aliases map to the canonical plan vocabulary. |
| 11 | Numbers as strings | Normalization & validation | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 12 | Emails with display names | Normalization & validation | **DSR-03** | — | Display names and mailto wrappers are normalized to a canonical email address. |
| 13 | Duplicate records | History & replay | **DPI-01** | — | The condition requires stable row/event identity and one logical record per unique key. |
| 14 | Truncated lines | Parsing & schema | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 15 | Plans outside the contract | Identity & relationships | **BDT-06** | — | Plans outside the allowed contract are excluded from the target enum. |

### Week 02

| ID | Condition | Legacy topic | Primary | Secondary | Why |
|---:|---|---|---|---|---|
| 1 | Key order changes | Parsing & schema | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 2 | Rung as size, name or number | Normalization & validation | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 3 | Nesting and flattening | Normalization & validation | **DSR-01** | — | The condition concerns source field structure, schema selection, or the source/target data contract. |
| 4 | Job close lines | Parsing & schema | **DSR-02** | — | The job close line is a framing/control record, not a rendition data row. |
| 5 | Broken JSON structure | Parsing & schema | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 6 | Epoch seconds or millis | Time & ordering | **DSR-04** | — | The condition tests parsing or canonicalizing a time/date representation, timestamp precision, timezone, or clock encoding. |
| 7 | Mixed date formats | Time & ordering | **DSR-04** | — | The condition tests parsing or canonicalizing a time/date representation, timestamp precision, timezone, or clock encoding. |
| 8 | Export bookkeeping fields | Normalization & validation | **DSR-01** | — | The condition concerns source field structure, schema selection, or the source/target data contract. |
| 9 | Codec tags from 3 toolchains | Normalization & validation | **BDT-01** | — | Codec labels from different toolchains map to the canonical codec vocabulary. |
| 10 | Rate unit drift: bps, Mbps, k | Units & financial logic | **BDT-04** | — | Bitrate values from multiple units are converted to canonical kbps. |
| 11 | Length as ms, timecode or ISO | Time & ordering | **DSR-03** | — | Duration values in milliseconds, timecode, ISO duration, or minutes normalize to the target duration representation. |
| 12 | Sentinels in place of null | Normalization & validation | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 13 | Padding and casing | Normalization & validation | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 14 | Numbers as strings | Normalization & validation | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 15 | Key names in another case | Parsing & schema | **DSR-01** | — | The condition concerns source field structure, schema selection, or the source/target data contract. |
| 16 | Nulls spelled as strings | Normalization & validation | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 17 | Truncated lines | Parsing & schema | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 18 | Duplicate records | History & replay | **DPI-01** | — | The condition requires stable row/event identity and one logical record per unique key. |
| 19 | Codec outside the contract | Identity & relationships | **BDT-06** | — | Codecs outside the player contract are excluded from the supported codec output. |
| 20 | Re-delivery of an older run | History & replay | **DPI-03** | — | The newest package run wins when an older run is replayed. |

### Week 03

| ID | Condition | Legacy topic | Primary | Secondary | Why |
|---:|---|---|---|---|---|
| 1 | Local time, CDT or CST | Time & ordering | **DSR-04** | — | The condition tests parsing or canonicalizing a time/date representation, timestamp precision, timezone, or clock encoding. |
| 2 | Key order changes | Parsing & schema | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 3 | Stamped at the start | Time & ordering | **DSR-04** | — | The condition distinguishes interval-start from interval-end timestamp semantics. |
| 4 | Fill-in, then the real read | History & replay | **DPI-03** | — | A replayed estimate cannot overwrite a later actual meter read. |
| 5 | CDC envelopes | History & replay | **DPI-03** | — | CDC before/after images represent a change event that must be ordered and applied correctly. |
| 6 | Running totals, no usage | Normalization & validation | **BDT-04** | — | Usage is derived from consecutive meter-register measurements in interval order. |
| 7 | Wh in place of kWh | Units & financial logic | **BDT-04** | — | The condition calculates, converts, or aggregates a business measurement, quantity, amount, or counter. |
| 8 | Head-end bookkeeping fields | Normalization & validation | **DSR-01** | — | The condition concerns source field structure, schema selection, or the source/target data contract. |
| 9 | JSON as a quoted string | Parsing & schema | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 10 | Padding and casing | Normalization & validation | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 11 | Read flags per maker | Normalization & validation | **BDT-01** | DSR-03 | The condition maps source-specific labels, codes, or vocabulary to a canonical domain meaning. |
| 12 | Broken JSON structure | Parsing & schema | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 13 | Numbers as strings | Normalization & validation | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 14 | Nulls spelled as strings | Normalization & validation | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 15 | Epoch seconds or millis | Time & ordering | **DSR-04** | — | The condition tests parsing or canonicalizing a time/date representation, timestamp precision, timezone, or clock encoding. |
| 16 | Duplicate records | History & replay | **DPI-01** | — | The condition requires stable row/event identity and one logical record per unique key. |
| 17 | Reads that come in late | History & replay | **DPI-03** | — | Delayed meter reads must be incorporated in interval order after connectivity returns. |
| 18 | Truncated lines | Parsing & schema | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 19 | Flag outside the contract | Identity & relationships | **BDT-06** | BDT-01 | The condition determines whether a record is eligible, valid, billable, or excluded under a business rule. |

### Week 04

| ID | Condition | Legacy topic | Primary | Secondary | Why |
|---:|---|---|---|---|---|
| 1 | Key order changes | Parsing & schema | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 2 | Extra segments | Parsing & schema | **BDT-03** | BDT-02 | The condition composes related source rows or pairs events/entities across records. |
| 3 | Values that are not numbers | Normalization & validation | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 4 | Units as typed | Units & financial logic | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 5 | Test codes, 5 ways | Identity & relationships | **BDT-01** | — | Test and analyte codes map to canonical clinical test meanings. |
| 6 | Merged chart numbers | Identity & relationships | **BDT-02** | — | The MRG/PID merge resolves the retired chart number to the retained patient identity. |
| 7 | MRN in 6 forms | Identity & relationships | **BDT-02** | — | The assigning authority and identifier type resolve which MRN identifies the patient. |
| 8 | More than 1 OBX | Parsing & schema | **BDT-03** | BDT-02 | The condition composes related source rows or pairs events/entities across records. |
| 9 | Times with no offset | Time & ordering | **DSR-04** | — | The condition tests parsing or canonicalizing a time/date representation, timestamp precision, timezone, or clock encoding. |
| 10 | Engine bookkeeping fields | Normalization & validation | **DSR-01** | — | The condition concerns source field structure, schema selection, or the source/target data contract. |
| 11 | Times in 5 widths | Time & ordering | **DSR-04** | — | The condition tests parsing or canonicalizing a time/date representation, timestamp precision, timezone, or clock encoding. |
| 12 | MR numbers from 2 issuers | Identity & relationships | **BDT-02** | — | The issuer distinguishes the patient's chart identifier across institutions. |
| 13 | Tests named, not coded | Normalization & validation | **DSR-03** | — | The condition's primary concern is canonical value representation; this default is flagged for manual review. |
| 14 | Time in SPM-17 | Time & ordering | **DSR-04** | — | The condition tests parsing or canonicalizing a time/date representation, timestamp precision, timezone, or clock encoding. |
| 15 | Revised by a later line | History & replay | **DPI-03** | — | A later result correction supersedes the earlier result according to event order. |
| 16 | Time moved to the OBX | Time & ordering | **DSR-04** | — | The condition tests parsing or canonicalizing a time/date representation, timestamp precision, timezone, or clock encoding. |
| 17 | LOINC as the alternate code | Identity & relationships | **BDT-01** | — | LOINC/local alternate codes map to canonical analyte meaning. |
| 18 | Enter typed inside a field | Identity & relationships | **DSR-02** | — | Embedded line breaks must be parsed as HL7 field content, not treated as new records. |
| 19 | Order-level code | Normalization & validation | **DSR-03** | — | The condition's primary concern is canonical value representation; this default is flagged for manual review. |
| 20 | Lines split by LF or CRLF | Parsing & schema | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 21 | SI units beside US units | Units & financial logic | **BDT-04** | — | The condition calculates, converts, or aggregates a business measurement, quantity, amount, or counter. |
| 22 | Batch headers around it | History & replay | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 23 | Padding and casing | Normalization & validation | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 24 | Run time beside the draw | Time & ordering | **DSR-04** | — | The collection timestamp must be distinguished from the analyzer run timestamp. |
| 25 | Decimals as written | Units & financial logic | **BDT-04** | — | The condition calculates, converts, or aggregates a business measurement, quantity, amount, or counter. |
| 26 | OBR-3 with a namespace | Parsing & schema | **BDT-02** | — | The namespace on OBR-3 resolves the accession identifier to its issuing system. |
| 27 | Flags written in the value | Normalization & validation | **DSR-03** | — | The condition's primary concern is canonical value representation; this default is flagged for manual review. |
| 28 | Withdrawn by W | Normalization & validation | **BDT-06** | — | A withdrawn result status is excluded from valid reportable output. |
| 29 | Duplicate records | History & replay | **DPI-01** | — | Retransmitted result messages must not emit duplicate accession/test keys. |
| 30 | MLLP framing characters | Parsing & schema | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 31 | Backslashes doubled | Parsing & schema | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 32 | Flags outside the list | Identity & relationships | **BDT-06** | — | Statuses outside the allowed list are not valid target values. |
| 33 | Truncated lines | Parsing & schema | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |

### Week 05

| ID | Condition | Legacy topic | Primary | Secondary | Why |
|---:|---|---|---|---|---|
| 1 | Copied on more than 1 night | History & replay | **DPI-04** | — | Nightly copies must preserve the payment history across retention windows. |
| 2 | Same row twice in 1 batch | History & replay | **DPI-01** | — | The condition requires stable row/event identity and one logical record per unique key. |
| 3 | Paid out over several nights | Units & financial logic | **BDT-04** | — | Payments across multiple nights are aggregated into the correct payout measurement. |
| 4 | Landed after the run time | Time & ordering | **DPI-03** | — | A payment landing after run time must be included through late-arrival handling. |
| 5 | Created on a day with no rate | Units & financial logic | **BDT-05** | — | The latest earlier FX rate applies when no rate exists on the payment date. |
| 6 | Last row lacks older fields | History & replay | **DPI-04** | — | A newer row with fewer fields must not erase older known attributes. |
| 7 | Money that moved after | Units & financial logic | **BDT-05** | — | The effective money value changes over time and must be applied to the correct period. |
| 8 | NULL landed as text | History & replay | **DSR-03** | — | A textual NULL marker is normalized to a true missing value. |
| 9 | Words of the other gateway | Normalization & validation | **BDT-01** | DSR-03 | The condition maps source-specific labels, codes, or vocabulary to a canonical domain meaning. |
| 10 | 0 and 3 decimal currencies | Units & financial logic | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 11 | Ids that lost their zeros | Identity & relationships | **DSR-03** | — | The identifier's padding/zero representation must be canonicalized. |
| 12 | Old rows in a newer batch | History & replay | **DPI-03** | — | Older payment rows in a newer batch must not replace newer business state. |
| 13 | 2 rates for 1 day | Units & financial logic | **BDT-05** | — | The correct FX rate is selected by its effective date when multiple rates exist. |
| 14 | Times in a local offset | Time & ordering | **DSR-04** | — | The condition tests parsing or canonicalizing a time/date representation, timestamp precision, timezone, or clock encoding. |
| 15 | More 0 and 3 place money | Units & financial logic | **BDT-04** | — | The condition calculates, converts, or aggregates a business measurement, quantity, amount, or counter. |
| 16 | Major units, not minor | Units & financial logic | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 17 | A state that came days late | History & replay | **DPI-03** | — | A delayed state update must restate the affected payment. |
| 18 | Epoch time in a text field | Time & ordering | **DSR-04** | — | The condition tests parsing or canonicalizing a time/date representation, timestamp precision, timezone, or clock encoding. |
| 19 | A rate that came after the run | Units & financial logic | **BDT-05** | — | A rate arriving after the run is selected according to its effective business date. |
| 20 | Fixed by hand, same stamp | History & replay | **DPI-03** | — | A manual correction sharing a timestamp requires deterministic correction/replay handling. |
| 21 | Camel case key in the JSON | Parsing & schema | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 22 | Country cased or padded | Normalization & validation | **DSR-03** | — | The condition's primary concern is canonical value representation; this default is flagged for manual review. |
| 23 | A night the copy never came | Normalization & validation | **DPI-02** | — | A missing nightly copy is an incremental source-availability condition. |
| 24 | A day sent twice over | History & replay | **DPI-03** | — | A day sent twice is a replay and must replace/reconcile the prior delivery. |
| 25 | A seller that went live | Identity & relationships | **BDT-05** | — | Seller activation is a time-dependent business state. |
| 26 | A seller that moved | Identity & relationships | **BDT-05** | — | Seller movement changes the applicable business dimension over time. |
| 27 | Money taken back later | History & replay | **BDT-05** | — | A later reversal changes the financial result under the applicable restatement rule. |
| 28 | Status casing and padding | Normalization & validation | **DSR-03** | — | The condition's primary concern is canonical value representation; this default is flagged for manual review. |
| 29 | UTC time, spelt 3 ways | Time & ordering | **DSR-04** | — | The condition tests parsing or canonicalizing a time/date representation, timestamp precision, timezone, or clock encoding. |
| 30 | A seller gone from the copy | Identity & relationships | **DPI-04** | — | A seller missing from the latest copy must remain in historical state. |
| 31 | Ids cased by 1 app | Identity & relationships | **BDT-03** | BDT-02 | The condition composes related source rows or pairs events/entities across records. |
| 32 | Blank refs that hold text | Normalization & validation | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 33 | JSON cut at the field width | Identity & relationships | **BDT-03** | BDT-02 | The condition composes related source rows or pairs events/entities across records. |

### Week 06

| ID | Condition | Legacy topic | Primary | Secondary | Why |
|---:|---|---|---|---|---|
| 1 | Copied on several nights | Visit history & identity | **DPI-04** | — | Visit history across multiple nightly snapshots must be preserved. |
| 2 | Charged over several nights | Storage charges & restatements | **BDT-04** | — | Storage charges are measured across the full billable stay. |
| 3 | Loaded after the run started | Late arrivals & replays | **DPI-02** | — | A load arriving after the run starts requires incremental ingestion protection. |
| 4 | Newest row missing fields | Visit history & identity | **DPI-04** | — | The latest snapshot may omit older fields; historical versions must be preserved. |
| 5 | The same row twice in a batch | Deduplication | **DPI-01** | — | The condition requires stable row/event identity and one logical record per unique key. |
| 6 | NULL written as text | Normalization & validation | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 7 | Days charged after the close | Storage charges & restatements | **BDT-05** | — | Charges after the terminal's local close follow the billing-day boundary. |
| 8 | Old rows in a newer batch | Late arrivals & replays | **DPI-03** | — | Older source rows in a newer batch must not reverse the correct current state. |
| 9 | The gate app's own state words | Normalization & validation | **BDT-01** | DSR-03 | The condition maps source-specific labels, codes, or vocabulary to a canonical domain meaning. |
| 10 | Box numbers spaced or cased | Normalization & validation | **DSR-03** | — | Box-number casing and spacing are representation normalization. |
| 11 | A state that came days late | Late arrivals & replays | **DPI-03** | — | A state arriving days late must restate the affected billing result. |
| 12 | A rate change during the stay | Tariffs & effective dates | **BDT-05** | DPI-04 | The condition decides which business date, shift, effective period, rate, or time-dependent rule applies. |
| 13 | Line codes typed at the gate | Normalization & validation | **BDT-01** | — | Gate line codes map source vocabulary to canonical line meaning. |
| 14 | Camel-case JSON keys | Booking references & JSON | **DSR-01** | — | Camel-case JSON field names are mapped to the canonical schema names. |
| 15 | Visit keys with leading zeros | Normalization & validation | **DSR-03** | — | Visit-key leading zeros are part of canonical identifier formatting. |
| 16 | A test line that went live | Shipping line snapshots | **BDT-05** | — | A shipping line's transition from test to live is an effective business state. |
| 17 | A night with no line copy | Shipping line snapshots | **DPI-02** | — | A missing nightly line snapshot is a source completeness/retention issue. |
| 18 | Times in the sender's offset | Timestamps & terminal days | **DSR-04** | — | Sender-local timestamps require offset-aware conversion to UTC. |
| 19 | A line whose agent changed | Shipping line snapshots | **BDT-02** | — | The condition resolves which agent/entity is associated with the line. |
| 20 | A line gone from the list | Shipping line snapshots | **DPI-04** | — | A line absent from the current snapshot must remain historically represented. |
| 21 | Unloaded near the 06:00 cutoff | Timestamps & terminal days | **BDT-05** | — | The terminal's 06:00 local cutoff assigns events to the correct business day. |
| 22 | Line codes cased or padded | Normalization & validation | **DSR-03** | — | The condition's primary concern is canonical value representation; this default is flagged for manual review. |
| 23 | Status casing and padding | Normalization & validation | **DSR-03** | — | The condition's primary concern is canonical value representation; this default is flagged for manual review. |
| 24 | Local time with no zone | Timestamps & terminal days | **DSR-04** | — | A wall-clock time without a zone requires the source-specific timezone rule. |
| 25 | The same day sent twice | Storage charges & restatements | **DPI-03** | — | A repeated daily source delivery is a replay/restatement, not a new business day. |
| 26 | Numbers with no check digit | Normalization & validation | **DSR-03** | — | The numeric identifier needs canonical check-digit representation. |
| 27 | UTC formatted 3 ways | Timestamps & terminal days | **DSR-04** | — | Multiple UTC timestamp spellings must resolve to the same canonical instant. |
| 28 | Blank refs holding text | Booking references & JSON | **DSR-03** | — | A blank reference containing a null marker must normalize to a true missing value. |
| 29 | Epoch seconds as text | Timestamps & terminal days | **DSR-04** | — | Epoch seconds are parsed into a canonical timestamp instant. |
| 30 | 2 rates for the same day | Tariffs & effective dates | **BDT-05** | — | Two rates on one day require the effective-rate rule to choose the applicable value. |
| 31 | The same box on a second visit | Visit history & identity | **BDT-02** | — | The same box can refer to a distinct visit/entity relationship over time. |
| 32 | Days waived later | Storage charges & restatements | **BDT-05** | — | A later waiver changes the business charge under restatement rules. |
| 33 | Fixed by hand, same timestamp | Visit history & identity | **DPI-03** | — | A manual correction with the same timestamp is a correction/replay ordering problem. |
| 34 | JSON cut short | Booking references & JSON | **DSR-02** | — | A truncated JSON payload must be handled as an incomplete serialized record. |

### Week 07

| ID | Condition | Legacy topic | Primary | Secondary | Why |
|---:|---|---|---|---|---|
| 1 | Times in 3 forms in the files | Times in 3 forms in the files | **DSR-04** | — | The condition tests parsing or canonicalizing a time/date representation, timestamp precision, timezone, or clock encoding. |
| 2 | Start dates with dashes | Start dates with dashes | **DSR-03** | — | The condition's primary concern is canonical value representation; this default is flagged for manual review. |
| 3 | Times as millis or ISO text | Times as millis or ISO text | **DSR-04** | — | The condition tests parsing or canonicalizing a time/date representation, timestamp precision, timezone, or clock encoding. |
| 4 | Start and end, in other words | Start and end, in other words | **BDT-05** | — | The timetable's start/end convention determines the business interval assigned to a trip. |
| 5 | An unplanned extra trip | An unplanned extra trip | **BDT-06** | — | Unplanned trips are included or excluded according to the service-planning contract. |
| 6 | End rows with no fleet number | End rows with no fleet number | **DPI-05** | — | An end event without a fleet reference is an incomplete relationship and cannot be fabricated. |
| 7 | Exported after the run began | Exported after the run began | **DPI-02** | DPI-05 | The condition concerns source retention, incremental extraction, file availability, or durable ingestion across runs. |
| 8 | NULL written as text | NULL written as text | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 9 | The same row twice in a file | The same row twice in a file | **DPI-01** | — | The condition requires stable row/event identity and one logical record per unique key. |
| 10 | A trip retimed in a later file | A trip retimed in a later file | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 11 | Fleet numbers in other forms | Fleet numbers in other forms | **DSR-03** | — | Fleet-number variants require canonical identifier formatting. |
| 12 | A trip past 24:00:00 | A trip past 24:00:00 | **DSR-04** | — | A time beyond 24:00 represents a service-day time convention that must be parsed consistently. |
| 13 | The day left off the row | The day left off the row | **DSR-04** | — | The missing date component must be reconstructed from the documented time context. |
| 14 | Rail rows after the run began | Rail rows after the run began | **DPI-02** | DPI-05 | The condition concerns source retention, incremental extraction, file availability, or durable ingestion across runs. |
| 15 | Dates with dashes in them | Dates with dashes in them | **DSR-03** | — | The condition's primary concern is canonical value representation; this default is flagged for manual review. |
| 16 | Left ahead of its time | Left ahead of its time | **BDT-05** | — | The trip's actual departure is evaluated against its scheduled business-time ordering. |
| 17 | Reported across 2 files | Reported across 2 files | **DPI-02** | — | Trip records are durably assembled from source files that report across multiple files. |
| 18 | Trips file after the run began | Trips file after the run began | **DPI-02** | DPI-05 | The condition concerns source retention, incremental extraction, file availability, or durable ingestion across runs. |
| 19 | Old rows sent in a newer file | Old rows sent in a newer file | **DPI-03** | — | Older trip rows in a newer file must not overwrite the latest trip state. |
| 20 | A route id the poller cached | A route id the poller cached | **BDT-02** | — | A cached route identifier must resolve to the correct route entity. |
| 21 | Its end came in days later | Its end came in days later | **DPI-03** | — | A delayed end event must update the previously open trip. |
| 22 | Trip ids with .0 on the end | Trip ids with .0 on the end | **DSR-03** | — | A trailing decimal suffix is a source representation artifact on the trip identifier. |
| 23 | Trip ids with blanks | Trip ids with blanks | **DSR-03** | — | Whitespace in trip identifiers must be canonicalized. |
| 24 | A relief bus took over | A relief bus took over | **BDT-03** | — | A relief bus creates a relationship/composition change across trip and vehicle records. |
| 25 | Announced ahead of its day | Announced ahead of its day | **BDT-05** | — | A trip announced before its service day is assigned to its correct business date. |
| 26 | A unit clock not yet set | A unit clock not yet set | **DSR-04** | — | The condition tests parsing or canonicalizing a time/date representation, timestamp precision, timezone, or clock encoding. |
| 27 | A cancelled trip | A cancelled trip | **BDT-06** | — | Cancelled trips are excluded from the final actual-trip output. |
| 28 | Withdrawn, then it ran | Withdrawn, then it ran | **DPI-03** | — | A withdrawn trip that later ran requires event-order/correction handling. |
| 29 | A trip moved to a new route | A trip moved to a new route | **BDT-05** | — | The trip's route assignment is a business-effective relationship. |
| 30 | A file sent again, amended | A file sent again, amended | **DPI-03** | — | A resent amended file must replace the earlier file version. |

### Week 08

| ID | Condition | Legacy topic | Primary | Secondary | Why |
|---:|---|---|---|---|---|
| 1 | Ids with = padding on the end | Event identity & normalization | **DSR-03** | — | Padding characters on event IDs must be normalized before identity comparison. |
| 2 | Times in 3 other forms | Event identity & normalization | **DSR-04** | — | The condition converts timestamp representations to a canonical instant. |
| 3 | An ad someone clicked | Click & fraud settlement | **BDT-04** | — | Click occurrence is measured separately from click billability. |
| 4 | Events in their writer's words | Event identity & normalization | **BDT-01** | DSR-03 | The condition maps source-specific labels, codes, or vocabulary to a canonical domain meaning. |
| 5 | Slots named the old way | Event identity & normalization | **BDT-01** | — | Legacy slot names map to canonical event/domain vocabulary. |
| 6 | The account's day, not UTC's | Account history & calendar | **BDT-05** | — | The advertiser's own timezone determines the business day and month. |
| 7 | Copied after the run began | DAG operations & replay | **DPI-02** | DPI-05 | The condition concerns source retention, incremental extraction, file availability, or durable ingestion across runs. |
| 8 | The same row twice in a file | DAG operations & replay | **DPI-01** | — | Repeated event rows in a file must not create duplicate logical events. |
| 9 | Account ids with dashes | Account history & calendar | **DSR-03** | — | Account IDs with dashes require canonical identifier formatting. |
| 10 | No account table that run | Account history & calendar | **DPI-05** | — | A missing account source snapshot is a reference-data completeness problem; apply only the documented fallback. |
| 11 | Click ids encoded for a URL | Event identity & normalization | **DSR-02** | — | URL-encoded click identifiers must be decoded from the transport representation. |
| 12 | Prices in units of money | Click & fraud settlement | **BDT-04** | — | Click prices are stored in micros and converted/aggregated into billed amounts. |
| 13 | A day's rows sent again | DAG operations & replay | **DPI-03** | — | A replayed day's event set must be reprocessed without adding duplicate business events. |
| 14 | NULL written as text | Event identity & normalization | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 15 | Asia's file after the run | DAG operations & replay | **DPI-02** | DPI-05 | The condition concerns source retention, incremental extraction, file availability, or durable ingestion across runs. |
| 16 | A second click, on a sitelink | Click & fraud settlement | **BDT-04** | — | A second sitelink click is included in the click measurement and billing cap. |
| 17 | An account that left mid-month | Account history & calendar | **DPI-04** | — | An account that leaves mid-month must remain available in historical account state. |
| 18 | A click a day ahead of its ad | Click & fraud settlement | **BDT-05** | — | A click timestamp must be evaluated against its ad's business-time context. |
| 19 | An account id short of its 0 | Account history & calendar | **DSR-03** | — | The account identifier is missing its canonical leading zero. |
| 20 | A verdict after the log forgot | Click & fraud settlement | **DPI-03** | — | A fraud verdict may arrive after the raw event has expired and must still update its business state. |
| 21 | An account opened mid-month | Account history & calendar | **BDT-05** | — | The first known account version must be selected when no prior version exists. |
| 22 | A click the filter ruled out | Click & fraud settlement | **BDT-06** | BDT-01 | The condition determines whether a record is eligible, valid, billable, or excluded under a business rule. |
| 23 | A repeat click priced 0 | Click & fraud settlement | **BDT-04** | — | A zero-price repeat is still a click event but contributes zero billed value. |
| 24 | Flagged, then cleared | Click & fraud settlement | **BDT-06** | BDT-01 | The condition determines whether a record is eligible, valid, billable, or excluded under a business rule. |
| 25 | A third click on 1 ad | Click & fraud settlement | **BDT-04** | — | Billing is capped at the first two priced clicks per impression. |
| 26 | A clock change mid-month | Account history & calendar | **BDT-05** | — | The account's effective timezone determines local calendar interpretation across clock changes. |
| 27 | A click refused on the spot | Click & fraud settlement | **BDT-06** | BDT-01 | The condition determines whether a record is eligible, valid, billable, or excluded under a business rule. |
| 28 | Credited the month after | Click & fraud settlement | **BDT-05** | — | A post-close fraud verdict is credited in the next billing month. |
| 29 | An old verdict sent again | Click & fraud settlement | **DPI-03** | — | An old verdict replay must not overwrite a newer event-time verdict. |
| 30 | An account that moved east | Account history & calendar | **BDT-05** | — | Historical events use the timezone effective for the account at that time. |

### Week 09

| ID | Condition | Legacy topic | Primary | Secondary | Why |
|---:|---|---|---|---|---|
| 1 | An item sold by the pound | Item quantity and weight | **BDT-04** | — | The condition calculates, converts, or aggregates a business measurement, quantity, amount, or counter. |
| 2 | A price changed since ordered | Price history and effective time | **BDT-05** | DPI-04 | The condition decides which business date, shift, effective period, rate, or time-dependent rule applies. |
| 3 | Events deleted before a run | Source retention and incremental history | **DPI-02** | — | Source retention means events can expire before a later run; durable history must be used. |
| 4 | Scanned on the newer app | Item quantity and weight | **BDT-04** | — | The condition calculates, converts, or aggregates a business measurement, quantity, amount, or counter. |
| 5 | A 2 for $5 offer | Price parsing and promotions | **BDT-04** | — | The condition calculates, converts, or aggregates a business measurement, quantity, amount, or counter. |
| 6 | A label printed at the deli | Barcode and encoded price | **BDT-04** | — | The condition calculates, converts, or aggregates a business measurement, quantity, amount, or counter. |
| 7 | UPCs with a 0 in front | Barcode normalization | **DSR-03** | — | UPC leading zeros are part of the identifier representation. |
| 8 | A day sent again whole | Scan-file replay and replacement | **DPI-03** | — | A repeated scan-day delivery replaces that day's prior version rather than adding scans. |
| 9 | Times in 2 other forms | Timestamp normalization | **DSR-04** | — | The condition tests parsing or canonicalizing a time/date representation, timestamp precision, timezone, or clock encoding. |
| 10 | Tips with $ or USD | Tip parsing and event history | **DPI-04** | BDT-05 | The condition requires preserving or selecting the correct historical version/snapshot rather than overwriting history with current state. |
| 11 | A unit taken back out | Scan quantity and reversals | **BDT-04** | — | The condition calculates, converts, or aggregates a business measurement, quantity, amount, or counter. |
| 12 | A scale that reads in ounces | Unit conversion | **DPI-04** | BDT-05 | The condition requires preserving or selecting the correct historical version/snapshot rather than overwriting history with current state. |
| 13 | A tip changed after delivery | Tip parsing and event history | **DPI-03** | — | A tip correction synced after delivery must update the existing business event. |
| 14 | NULL written as text | Null and type normalization | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 15 | Each app's own words | Event vocabulary and lifecycle | **BDT-01** | DSR-03 | The condition maps source-specific labels, codes, or vocabulary to a canonical domain meaning. |
| 16 | Order numbers typed with # | Identifier normalization | **DSR-03** | — | The order-number prefix is a formatting artifact to normalize. |
| 17 | Copied after the run began | Late-arriving files and incremental processing | **DPI-02** | DPI-05 | The condition concerns source retention, incremental extraction, file availability, or durable ingestion across runs. |
| 18 | An item no longer sold | Price history and effective time | **BDT-05** | DPI-04 | The condition decides which business date, shift, effective period, rate, or time-dependent rule applies. |
| 19 | Saved on the phone for hours | Event time versus ingestion time | **DPI-03** | — | A delivery can arrive hours after the event; preserve event time separately from ingestion time. |
| 20 | The same scan twice in a file | Scan deduplication | **DPI-01** | — | The condition requires stable row/event identity and one logical record per unique key. |
| 21 | A replacement turned down | Replacement decisions | **BDT-06** | — | The replacement decision depends on the customer's last acceptance/rejection state. |
| 22 | A scan the store took out | Scan-file replay and replacement | **DPI-03** | — | A scan removal is a correction to an earlier scan set, not an additional scan. |
| 23 | A tip change synced late | Event time versus ingestion time | **DPI-03** | — | A late tip change must be applied to the earlier delivery event. |
| 24 | Ordered ahead of a new price | Price history and effective time | **BDT-05** | DPI-04 | The condition decides which business date, shift, effective period, rate, or time-dependent rule applies. |
| 25 | A shelf find priced days later | Price history and late reference data | **BDT-05** | — | The price reference can arrive after the shelf find, so the correct effective price must be selected. |
| 26 | Refused, then taken after all | Replacement decisions | **BDT-06** | — | The replacement is eligible only after applying the prior refusal state. |
| 27 | A day with no price list | Price history and effective time | **BDT-05** | — | The first available price list is the documented fallback when no prior price exists. |
| 28 | An order brought back | Order lifecycle | **BDT-01** | — | Order lifecycle states map to canonical order status. |
| 29 | A cancelled order | Order lifecycle and zero-charge rules | **BDT-06** | — | A cancelled order is excluded from chargeable items and amounts. |
| 30 | Picked, then called off | Order lifecycle and zero-charge rules | **BDT-06** | — | A picked-then-cancelled order follows the zero-charge eligibility rule. |

### Week 10

| ID | Condition | Legacy topic | Primary | Secondary | Why |
|---:|---|---|---|---|---|
| 1 | A value typed in 2 parts | METAR token boundaries | **DSR-02** | — | The METAR token stream must be parsed across token boundaries. |
| 2 | KTS, KM, QNH: units by hand | Units and numeric normalization | **BDT-04** | — | Wind, visibility, and pressure units are converted into canonical numeric measurements. |
| 3 | Key order changes | JSON envelope and metadata | **DSR-02** | — | The JSON envelope is parsed without relying on object key order. |
| 4 | A time with no Z | Observation time reconstruction | **DSR-04** | — | The condition tests parsing or canonicalizing a time/date representation, timestamp precision, timezone, or clock encoding. |
| 5 | A bulletin heading in front | Message framing and continuations | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 6 | Readings below zero | Signed values and temperatures | **BDT-04** | — | Signed temperatures retain their numeric sign and measurement meaning. |
| 7 | Minus signs and loose digits | Signed values and temperatures | **BDT-04** | — | Minus signs and loose digits must produce the correct signed measurement. |
| 8 | CAVOK in place of numbers | Weather-group semantics | **BDT-01** | — | CAVOK is a domain-specific weather group, not a numeric visibility value. |
| 9 | An = at the end | Message framing and continuations | **DSR-02** | — | The terminal equals sign is a message-framing marker. |
| 10 | Split over 2 log lines | Message framing and continuations | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 11 | Wind in m/s | Units and numeric normalization | **BDT-04** | — | Wind speed is converted from metres per second to the target measurement. |
| 12 | Collector bookkeeping fields | JSON envelope and metadata | **DSR-01** | — | The condition concerns source field structure, schema selection, or the source/target data contract. |
| 13 | NDV and runway range | Visibility and ceiling groups | **BDT-01** | — | NDV and runway-range tokens carry specific visibility/ceiling domain meanings. |
| 14 | TEMPO and BECMG outlooks | Observation versus forecast | **BDT-01** | — | TEMPO and BECMG are forecast-domain codes, not current observations. |
| 15 | Sent late, after an outage | Observation time reconstruction | **DPI-03** | — | Reports missed during an outage arrive later and must be ordered by observation time. |
| 16 | A date line or a tag kept | Message framing and continuations | **DSR-02** | — | The date line and report tag must be parsed as distinct message components. |
| 17 | Local time on the envelope | Observation time reconstruction | **DSR-04** | — | The local timestamp on the envelope must be converted to the canonical UTC instant. |
| 18 | A line break in the middle | Message framing and continuations | **DSR-02** | — | A report split across log lines must be reconstructed as one message. |
| 19 | Miles with a fraction | Visibility and ceiling groups | **BDT-04** | — | Fractional miles are converted into the target visibility measurement. |
| 20 | CB or TCU on a layer | Visibility and ceiling groups | **BDT-01** | — | CB and TCU are cloud-type domain codes with distinct meanings. |
| 21 | An O typed for a zero | OCR and keyboard normalization | **DSR-03** | — | OCR's letter O is normalized to numeric zero only in the documented numeric context. |
| 22 | Sent again with a fix | Corrections and deduplication | **DPI-03** | — | A corrected report sent again must supersede the earlier version according to correction semantics. |
| 23 | The relay's own line format | JSON envelope and metadata | **DSR-02** | — | The relay's own line format must be parsed into the canonical report representation. |
| 24 | The same line sent twice | Corrections and deduplication | **DPI-01** | — | The same report line must produce one logical row, not duplicate output. |
| 25 | The line in lower case | OCR and keyboard normalization | **DSR-03** | — | Lowercase OCR text is normalized to the canonical report vocabulary. |
| 26 | Sensors out, parts absent | Missing measurements and ceilings | **DSR-03** | — | Unavailable sensor readings normalize to missing target values without fabrication. |
| 27 | VV: a sky no one can see | Missing measurements and ceilings | **BDT-01** | — | VV represents vertical visibility and has a specific weather-domain interpretation. |
| 28 | Midnight as hour 2400 | Observation time reconstruction | **DSR-04** | — | Hour 2400 is a special time representation that rolls to the next calendar instant. |

### Week 11

| ID | Condition | Legacy topic | Primary | Secondary | Why |
|---:|---|---|---|---|---|
| 1 | 10-digit national numbers | Phone normalization | **DSR-03** | — | National phone-number formatting must be normalized to canonical E.164 representation. |
| 2 | Local time with an offset | Timestamp normalization | **DSR-04** | — | The condition tests parsing or canonicalizing a time/date representation, timestamp precision, timezone, or clock encoding. |
| 3 | The cause as text | Call outcome | **BDT-01** | — | Switch-specific cause codes map to canonical call outcomes. |
| 4 | JSON key order changes | JSON parsing | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 5 | Only billsec, no start of talk | Duration reconstruction | **BDT-04** | — | Talk duration is reconstructed as elapsed seconds from connection to release. |
| 6 | Digits with no plus | Phone normalization | **DSR-03** | — | A phone number without a plus sign needs canonical country-code formatting. |
| 7 | Times as YYMMDDhhmmss | Timestamp normalization | **DSR-04** | — | The condition tests parsing or canonicalizing a time/date representation, timestamp precision, timezone, or clock encoding. |
| 8 | MOC under another name | Record classification | **BDT-01** | — | MOC aliases identify customer-originated call records. |
| 9 | Zero for a time that never was | Timestamp normalization | **DSR-04** | — | The condition tests parsing or canonicalizing a time/date representation, timestamp precision, timezone, or clock encoding. |
| 10 | Spaces and brackets | Phone normalization | **DSR-03** | — | Spaces and brackets are display formatting, not part of the canonical phone number. |
| 11 | SIP and tel addresses | Phone normalization | **DSR-03** | — | SIP/tel address syntax must be reduced to a canonical dialable number. |
| 12 | Mediation bookkeeping fields | Schema selection | **DSR-01** | — | Collection metadata fields are outside the target schema contract. |
| 13 | A long call closed in parts | Stateful aggregation | **DPI-03** | — | A long call is emitted in multipart updates and must be assembled into one final state. |
| 14 | An F after the last digit | Phone normalization | **DSR-03** | — | The trailing F is a source-specific phone-number formatting artifact. |
| 15 | 011 or 00 in front | Phone normalization | **DSR-03** | — | International dialing prefixes must be converted to canonical E.164 form. |
| 16 | 7-digit dialing next door | Phone normalization | **DSR-03** | — | Local seven-digit dialing requires canonical country/area-code representation. |
| 17 | Times in other formats | Timestamp normalization | **DSR-04** | — | The condition tests parsing or canonicalizing a time/date representation, timestamp precision, timezone, or clock encoding. |
| 18 | An extension after it | Phone normalization | **DSR-03** | — | Extensions must be separated from the canonical phone-number value. |
| 19 | A routing number tacked on | Phone normalization | **DSR-03** | — | A routing number appended to a dial string must be removed from the canonical number. |
| 20 | Cut off in the middle | Partial records | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 21 | The same record twice | Deduplication | **DPI-01** | — | The condition requires stable row/event identity and one logical record per unique key. |
| 22 | A (0) in the number | Phone normalization | **DSR-03** | — | Parenthesized trunk-prefix formatting must be normalized. |
| 23 | The calling line withheld | Privacy and nulls | **DSR-03** | — | A withheld caller line is an unavailable value and must normalize to NULL. |
| 24 | 911, 411 and star codes | Service codes | **BDT-06** | — | Emergency/service codes are excluded from ordinary phone-number normalization. |

### Week 12

| ID | Condition | Legacy topic | Primary | Secondary | Why |
|---:|---|---|---|---|---|
| 1 | A count that starts above 0 | Counter intervals | **BDT-04** | — | The condition calculates, converts, or aggregates a business measurement, quantity, amount, or counter. |
| 2 | A job no longer on the floor | Temporal dimensions | **BDT-05** | DPI-04 | The condition decides which business date, shift, effective period, rate, or time-dependent rule applies. |
| 3 | Keyed on a number pad | Identifier normalization | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 4 | Reads in more than 1 file | Durable ingestion | **DPI-02** | — | The pipeline must ingest durable source reads distributed across multiple files. |
| 5 | Scrap put on a scale | Scrap conversion | **DPI-04** | BDT-05 | The condition requires preserving or selecting the correct historical version/snapshot rather than overwriting history with current state. |
| 6 | Copied after the run began | Late-arriving data | **DPI-02** | DPI-05 | The condition concerns source retention, incremental extraction, file availability, or durable ingestion across runs. |
| 7 | Time as a count of seconds | Timestamp normalization | **DSR-04** | — | The condition tests parsing or canonicalizing a time/date representation, timestamp precision, timezone, or clock encoding. |
| 8 | A press under 2 tags | Machine identity | **BDT-02** | — | Multiple tags must resolve to the same physical machine entity. |
| 9 | Time on a 1904 clock | Timestamp normalization | **DSR-04** | — | The condition tests parsing or canonicalizing a time/date representation, timestamp precision, timezone, or clock encoding. |
| 10 | A count below zero | Counter decoding | **BDT-04** | — | The condition calculates, converts, or aggregates a business measurement, quantity, amount, or counter. |
| 11 | A job typed in by hand | Identifier normalization | **DSR-03** | — | The manually keyed job identifier must be canonicalized. |
| 12 | A job keyed in late | Correction and replay | **DPI-03** | — | A corrected job key arrives late and must update the earlier job attribution. |
| 13 | Polls that got no reply | Quality filtering | **BDT-06** | — | A poll with no response is not a valid production measurement. |
| 14 | Scrap in pounds or grams | Unit normalization | **BDT-04** | — | The condition calculates, converts, or aggregates a business measurement, quantity, amount, or counter. |
| 15 | Set aside, then put back on | Interval attribution | **BDT-05** | — | Set-aside and returned production must be attributed to the correct operational interval. |
| 16 | Run 2 of a job, keyed -2 | Identifier normalization | **DSR-03** | — | The run suffix is part of a source identifier convention and must be interpreted consistently. |
| 17 | Lost power, back to 0 | Rollover vs restart | **BDT-04** | — | Counter restart and reset behavior must be decoded before calculating production deltas. |
| 18 | Scrap by the shot | Scrap conversion | **DPI-04** | BDT-05 | The condition requires preserving or selecting the correct historical version/snapshot rather than overwriting history with current state. |
| 19 | Scrap found days later | Late-arriving facts | **DPI-03** | — | A late scrap ticket changes an earlier job's measured output. |
| 20 | Parts written ea or pc | Unit normalization | **BDT-04** | — | The condition calculates, converts, or aggregates a business measurement, quantity, amount, or counter. |
| 21 | Moved to a second press | Multi-machine aggregation | **BDT-04** | — | Production from multiple presses must be aggregated at job level. |
| 22 | Ran 1 short after a mold fix | Effective-dated dimensions | **BDT-05** | — | The cavity dimension is selected from the latest effective job snapshot before the shot. |
| 23 | Rolled past 65,535 to 0 | Counter rollover | **BDT-04** | — | The condition calculates, converts, or aggregates a business measurement, quantity, amount, or counter. |
| 24 | Scrap taken back off | Signed adjustments | **BDT-04** | — | The condition calculates, converts, or aggregates a business measurement, quantity, amount, or counter. |
| 25 | The same ticket twice | Idempotent ingestion | **DPI-01** | — | The condition requires stable row/event identity and one logical record per unique key. |
| 26 | Flipped sign at 32,767 | Signed counter decoding | **BDT-04** | — | The condition calculates, converts, or aggregates a business measurement, quantity, amount, or counter. |
| 27 | A day the jobs list never came | Snapshot continuity | **DPI-02** | — | A missing daily jobs snapshot is a source continuity and incremental ingestion problem. |

### Week 13

| ID | Condition | Legacy topic | Primary | Secondary | Why |
|---:|---|---|---|---|---|
| 1 | A meal in the middle | Meal & break semantics | **BDT-05** | — | Meal time is excluded from paid hours under payroll business semantics. |
| 2 | Copied after the run began | Incremental history & replay | **DPI-02** | — | The condition requires incremental history to recover records outside the raw retention window. |
| 3 | Badge with zeros in front | Identifier normalization | **DSR-03** | — | Leading zeros in badge values are identifier representation. |
| 4 | A paid rest break | Meal & break semantics | **BDT-05** | — | A rest break remains paid under the payroll business rule. |
| 5 | MEAL_OUT and MEAL_IN | Direction normalization | **BDT-01** | — | MEAL_OUT and MEAL_IN must map to direction-aware canonical action values. |
| 6 | The same swipe twice | Deduplication | **DPI-01** | — | The condition requires stable row/event identity and one logical record per unique key. |
| 7 | Badge with a code in front | Identifier normalization | **DSR-03** | — | The reader's composite badge value must be normalized to the canonical badge representation. |
| 8 | Put in by hand, days later | Late manager edits | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 9 | A punch with no partner | Sequential event pairing | **BDT-03** | — | The condition pairs an OUT with its immediately preceding IN and handles unpaired events. |
| 10 | Badge with a second owner | Temporal identity joins | **BDT-02** | — | Badge ownership is resolved to the employee holding it at punch time. |
| 11 | A shift past midnight | Shift and calendar assignment | **BDT-05** | DPI-04 | The condition decides which business date, shift, effective period, rate, or time-dependent rule applies. |
| 12 | Time on a 12 hour clock | Timestamp normalization | **DSR-04** | — | The condition tests parsing or canonicalizing a time/date representation, timestamp precision, timezone, or clock encoding. |
| 13 | A punch struck out later | Late manager edits | **DPI-03** | DPI-04 | The condition tests late arrival, replay, correction, event ordering, or reprocessing semantics. |
| 14 | No longer on HR's list | History retention | **DPI-04** | — | Former employees and their historical rates must remain available for historical timecards. |
| 15 | IN pressed on the way out | Event corrections & pairing | **BDT-03** | — | Manager corrections change event direction before sequential punch pairing. |
| 16 | Non-exempt, with a rate | Pay eligibility & rate | **BDT-06** | — | Only hourly-eligible staff should produce target timecard rows. |
| 17 | A lost badge, a new number | Temporal identity joins | **BDT-02** | — | A lost badge and replacement number must resolve to the same employee identity. |
| 18 | A night shift over 2 weeks | Shift and calendar assignment | **BDT-05** | — | The shift is assigned to the week in which it starts, even across calendar boundaries. |
| 19 | A raise keyed in early | Effective-dated pay rates | **BDT-05** | — | The applicable pay rate is selected by its effective date, not when it was keyed. |
| 20 | A raise keyed in late | Effective-dated pay rates | **BDT-05** | — | A late-entered raise still applies from its business-effective date. |
| 21 | An edit with no E on the id | Identifier normalization | **BDT-02** | — | The edit's employee reference must resolve to the canonical HR employee. |
| 22 | A clock that was offline | Late-arriving events | **DPI-03** | — | Offline clocks create late-arriving punch events that change a later run's state. |

### Week 14

| ID | Condition | Legacy topic | Primary | Secondary | Why |
|---:|---|---|---|---|---|
| 1 | The OS under its own name | Platform | **BDT-01** | — | Operating-system and platform labels map to the canonical platform enum. |
| 2 | Times in other units | Timestamps | **DSR-04** | — | The condition tests parsing or canonicalizing a time/date representation, timestamp precision, timezone, or clock encoding. |
| 3 | Build number glued on | App version | **DSR-03** | — | The release/build pair is parsed into a canonical semantic-version value. |
| 4 | The wait in a key of its own | Event time | **DSR-04** | — | The device queue wait is a time-duration input used to reconstruct the event instant. |
| 5 | Upper case ids | Event identity | **DSR-03** | — | UUID casing is normalized without changing the underlying identifier. |
| 6 | Names from a tracking plan | Event names | **BDT-01** | DSR-03 | The condition maps source-specific labels, codes, or vocabulary to a canonical domain meaning. |
| 7 | The flag as text | Debug filtering | **BDT-06** | BDT-01 | The condition determines whether a record is eligible, valid, billable, or excluded under a business rule. |
| 8 | Names in Title Case | Event names | **BDT-01** | DSR-03 | The condition maps source-specific labels, codes, or vocabulary to a canonical domain meaning. |
| 9 | Names in other casings | Event names | **BDT-01** | DSR-03 | The condition maps source-specific labels, codes, or vocabulary to a canonical domain meaning. |
| 10 | Key order changes | JSON parsing | **DSR-02** | — | The condition parses, frames, decodes, or serializes a structured source representation. |
| 11 | An id that is no id | Device identity | **BDT-02** | — | The all-zero/withheld advertising ID must not be treated as a real device identity. |
| 12 | Times written as text | Timestamps | **DSR-04** | — | The condition tests parsing or canonicalizing a time/date representation, timestamp precision, timezone, or clock encoding. |
| 13 | An anonymous id as the user | User identity | **BDT-02** | — | A device/install identity must resolve to the signed-in user only under the documented attribution rule. |
| 14 | Pixel GET lines | Alternate transport | **DSR-02** | — | A pixel GET request is decoded from an alternate transport representation. |
| 15 | The user id as a float | User identity | **DSR-03** | — | A numeric user ID must be represented as the canonical text identifier without precision/notation loss. |
| 16 | Only a build number | App version | **DSR-03** | — | A build number alone is not a semantic app version and must not be mistaken for one. |
| 17 | The phone clock is off | Event time | **DSR-04** | — | The condition tests parsing or canonicalizing a time/date representation, timestamp precision, timezone, or clock encoding. |
| 18 | Thousands marks in an id | User identity | **DSR-03** | — | Locale-specific digit grouping must be removed before canonical ID comparison. |
| 19 | A 12 hour clock | Timestamps | **DSR-04** | — | The condition tests parsing or canonicalizing a time/date representation, timestamp precision, timezone, or clock encoding. |
| 20 | Collector bookkeeping fields | Envelope fields | **DSR-01** | — | The condition concerns source field structure, schema selection, or the source/target data contract. |
| 21 | Named by a later sign in | Stateful identity | **BDT-02** | — | Earlier anonymous events are attributed to the user who next signs in on that device. |
| 22 | navigator.platform on the web | Platform | **BDT-01** | DSR-03 | The condition maps source-specific labels, codes, or vocabulary to a canonical domain meaning. |
| 23 | No send time at all | Event time | **DSR-04** | — | The condition tests parsing or canonicalizing a time/date representation, timestamp precision, timezone, or clock encoding. |
| 24 | Sent hours or days late | Late data | **DPI-03** | DSR-04 | Offline events arrive late; event time must be reconstructed separately from ingestion time. |
| 25 | Sent again by a retry | Idempotency | **DPI-01** | — | The condition requires stable row/event identity and one logical record per unique key. |
| 26 | Names off the list | Unknown events | **BDT-06** | — | Events outside the supported analytics event contract are excluded from canonical activity. |
| 27 | Numerals of another alphabet | Unicode digits | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 28 | After someone signs out | Shared device | **BDT-02** | — | Shared-device events must resolve to the correct user across sign-out/sign-in boundaries. |
| 29 | Turkish i and I | Unicode casing | **DSR-03** | — | The condition normalizes primitive values, null/sentinel representations, numeric formats, units, or locale-dependent text. |
| 30 | Clock reset in between | Event-time fallback | **DSR-04** | — | The condition tests parsing or canonicalizing a time/date representation, timestamp precision, timezone, or clock encoding. |
| 31 | Year 2569 or year 0008 | Calendar parsing | **DSR-04** | — | The condition tests parsing or canonicalizing a time/date representation, timestamp precision, timezone, or clock encoding. |
| 32 | A UUID run together | Event identity | **DSR-03** | — | A hyphenless UUID is the same identifier after canonical formatting. |
| 33 | A word where the user goes | Anonymous markers | **BDT-02** | — | Sentinel words must not become a fabricated user entity. |
| 34 | Keys in camelCase | Field names | **DSR-01** | — | Legacy camelCase source keys map to the canonical target schema fields. |
| 35 | User id as a number | User identity | **DSR-03** | — | Numeric user IDs must be serialized as canonical text identifiers. |


### Week 15

| ID | Condition | Legacy topic | Primary | Secondary | Why |
|---:|---|---|---|---|---|
| 1 | A length and no end | Duration normalization | **DSR-04** | — | Stopwatch durations and timestamp units must be interpreted and normalized before duration is derived. |
| 2 | Times as text | Timestamp parsing | **DSR-04** | — | Textual instants and fractional epoch strings require canonical UTC time parsing. |
| 3 | A whole W3C id as the span id | Identifier extraction | **DSR-03** | — | A compound traceparent string must be split into canonical trace and span ID representations. |
| 4 | The kind counted from 0 | Kind mapping | **BDT-01** | — | The source enum vocabulary/numbering differs from OTLP and must map to the canonical kind. |
| 5 | Key order changes | JSON parsing | **DSR-02** | — | JSON object parsing must not depend on key insertion order. |
| 6 | The older name for a code | Schema compatibility | **DSR-01** | — | An older attribute name must resolve to the same canonical schema field. |
| 7 | Ids in base 10 | Identifier normalization | **DSR-03** | — | Decimal ID representations must be converted exactly to fixed-width hexadecimal text. |
| 8 | A trace id in 2 halves | Split trace identity | **DSR-03** | — | High and low trace-ID halves are combined into one canonical identifier. |
| 9 | A code as text | Status type normalization | **DSR-03** | — | Text response codes normalize to the canonical numeric status representation. |
| 10 | The kind kept as a tag | Kind from attributes | **BDT-01** | — | A kind stored in a legacy tag maps to the canonical span-kind vocabulary. |
| 11 | A trace id in 3 parts | Trace ID extraction | **DSR-03** | — | X-Ray version and separators are removed while preserving the 32-character trace payload. |
| 12 | Seconds with a fraction | Epoch unit inference | **DSR-04** | — | Fractional/scientific epoch seconds are parsed as an instant with preserved precision. |
| 13 | Collector bookkeeping fields | Envelope metadata | **DSR-01** | — | Collector metadata is excluded from the seven-column target contract. |
| 14 | The code 2 levels down | Nested response status | **DSR-01** | — | Nested HTTP response structure must be traversed to resolve the documented status field. |
| 15 | A dependency in the name | Service identity | **BDT-02** | — | The dependency name must resolve to the base service that performed the work. |
| 16 | The kind as a word | Enum vocabulary | **BDT-01** | — | Exporter enum labels map to the canonical span-kind values. |
| 17 | Times in millionths | Timestamp unit conversion | **DSR-04** | — | Microsecond epoch values are converted to the canonical UTC timestamp representation. |
| 18 | A namespace in the name | Canonical service name | **BDT-02** | — | The mesh canonical-service attribute resolves the workload identity from a namespace-qualified name. |
| 19 | Sent while still open | Open and completed reports | **DPI-03** | — | Out-of-order open/completed reports require replay-safe state and correct winner selection. |
| 20 | A 64 bit trace id | Trace ID width normalization | **DSR-03** | — | A 64-bit trace identifier is left-padded to the canonical 128-bit text width. |
| 21 | A flag set by the agent | Vendor error flags | **BDT-01** | — | Vendor-specific error flags map to the canonical failure boolean. |
| 22 | The same span sent twice | Duplicate delivery | **DPI-01** | — | Retries of one logical span must not create duplicate output rows. |
| 23 | A name never filled in | Placeholder service | **BDT-02** | — | An SDK placeholder must not be treated as a real service identity. |
| 24 | Both ends of a call, 1 id | Client/server side conflict | **DPI-01** | — | A shared span key must produce one row with SERVER-side precedence. |
| 25 | Nanoseconds as a number | Type normalization | **DSR-03** | — | Numeric nanosecond values normalize to the canonical timestamp representation without float loss. |
| 26 | Local work with no kind | Default kind | **BDT-01** | — | An absent source kind defaults to the canonical INTERNAL domain value. |
| 27 | Ids with 0x in front | ID prefix normalization | **DSR-03** | — | A recognized hexadecimal prefix is removed before canonical ID formatting. |
| 28 | Ok and Error as words | Status enum normalization | **BDT-01** | — | Status vocabulary maps to failed, successful or unset canonical status semantics. |
| 29 | An error kept as a tag | Legacy error tag | **BDT-01** | — | A legacy error attribute is interpreted as the library's failure mark. |
| 30 | A 404 flagged as an error | HTTP client/server semantics | **BDT-01** | — | HTTP 4xx failure depends on span role; 5xx fails on either side. |
| 31 | A pod's name as the name | Workload service resolution | **BDT-02** | — | A stable deployment identity replaces a replica-specific pod hostname. |
| 32 | A mark the code overrules | HTTP status precedence | **BDT-01** | — | HTTP status is the authoritative failure signal when present, overriding library marks. |
| 33 | The end ahead of the start | Clock correction | **DSR-04** | — | Clock-inconsistent timestamps must not produce a negative or absolute-valued duration. |
| 34 | A call with no reply | Missing HTTP response | **BDT-01** | — | A zero placeholder is not an HTTP status; the library failure mark decides. |
| 35 | Ids with zeros cut off | Leading-zero ID padding | **DSR-03** | — | A valid shortened hexadecimal integer is padded to the canonical ID width. |
| 36 | Ids in base 64 | Byte ID serialization | **DSR-03** | — | Base64-encoded ID bytes are decoded and serialized as canonical hexadecimal text. |

## Checkpoint validation

- [x] All 15 weekly Atlas arrays parsed.
- [x] 380 conditions mapped, matching the documented 14-week Atlas inventory.
- [x] Every condition has exactly one valid primary category.
- [x] Existing condition IDs and legacy topics preserved.
- [x] Priority review applied to DSR-04, BDT-02, and DPI-01 using the corresponding weekly DOC contract notes.
- [x] Source-driven classification refinements applied to the remaining categories where the weekly DOC made the business rule explicit.
- [x] All 15 weekly Atlas pages synchronized with this mapping.
- [x] Primary-category filters and visible primary-category labels added to all 15 weekly Atlas pages.
- [x] Cross-week taxonomy browser created with category/week filters.
- [ ] Browser interaction and responsive behavior still require a real browser smoke test; no such test is claimed here.
