# Problem Atlas — Condition Taxonomy

**Status:** v1.0 — rolled out across Weeks 01–15  
**Scope:** Cross-week taxonomy for all 416 documented conditions across 15 Python, SQL and DAG challenges  
**Purpose:** Classify the engineering problem tested by a condition, not the programming language or SQL feature used to implement it.

The taxonomy has been applied to all 416 documented conditions across Weeks 01–15. The corresponding `Week_X_DOC.md` files remain the source of truth for challenge requirements; the taxonomy is a classification layer and does not change those requirements.

---

## 1. Classification model

Every learning condition should receive:

- **One primary category** — the category that best describes the main failure mode the condition tests.
- **Zero or more secondary tags** — useful when the condition genuinely crosses category boundaries.
- **A concise condition label** — phrased as the problem to solve, not merely the SQL/Python function used.

Do not force a condition into a category based only on its implementation. For example, a timestamp may be parsed with Python or SQL, but the classification depends on whether the challenge tests timestamp representation, a business-time rule, or late-arriving processing.

### Three top-level groups

| Group ID | Group | Core question |
|---|---|---|
| DSR | Data Structure & Representation | Can the source values and schema be interpreted and represented correctly? |
| BDT | Business Logic & Data Transformation | Does the transformation preserve the meaning and rules of the business domain? |
| DPI | Data Processing & Integrity | Does the pipeline produce complete, unique, reproducible and historically correct data across runs and changing inputs? |

---

## 1A. Data preparation priority

The following is the preferred **processing order** when a condition requires multiple dependent steps. It is not a rule that every condition must be classified into the first category.

1. **DSR-04 — Time Representation:** parse source timestamps, identify units and offsets, normalize precision, and convert to the canonical timezone (normally UTC) before using the instant in downstream logic.
2. **BDT-02 — Identity & Entity Resolution:** resolve source identifiers to the correct real-world entity, including aliases, merged identities, anonymous-to-known attribution, and time-dependent ownership when the condition's main question is *who does this record belong to?*
3. **DPI-01 — Identity Keys & Deduplication:** establish the row-level identity/unique key and enforce one-row-per-key behavior after canonical values and entity identity are understood.
4. **Remaining transformation and processing rules:** apply domain mapping, relational composition, temporal business rules, eligibility, aggregation, incremental/replay behavior, and history preservation as required.

### Priority is not classification

- A timestamp parse/conversion condition remains **DSR-04**, even if its output is later used by a business rule.
- A badge-to-employee or anonymous-user-to-account resolution condition is **BDT-02**, even if a unique key is used to implement it.
- A repeated row condition is **DPI-01** when the tested requirement is duplicate identity / one-row-per-key. Use **DPI-03** when the tested requirement is replay, late arrival, ordering, or reprocessing semantics. Use both only when the brief states two independently testable requirements.
- If a condition tests a business date, effective period, shift assignment, or rate applicability, classify the business decision as **BDT-05**; add DSR-04 only if timestamp representation is a separate requirement.

---

## 2. Category definitions

### DSR — Data Structure & Representation

Use this group when the main challenge is interpreting source structure or converting values into the required canonical representation.

| Category ID | Category | Include when the condition tests | Examples |
|---|---|---|---|
| DSR-01 | Schema & Type Contracts | Field presence, schema shape, strict types, nullability, unexpected or optional fields | JSON field absent vs null; TEXT vs INTEGER; nullable target columns |
| DSR-02 | Parsing & Serialization | Decoding or parsing a source representation or transport format | JSONL parsing; timestamp string parsing; web pixel / query-string event payload parsing |
| DSR-03 | Value Normalization | Canonical formatting of identifiers, strings, enums-as-values, phone numbers, casing, whitespace, numeric text | Lowercase UUIDs; E.164 phone formatting; trim and null-marker cleanup |
| DSR-04 | Time Representation | Interpreting timestamp formats, units, offsets, precision and timezone conversion without adding a business-time rule | Unix seconds vs microseconds; ISO 8601 offsets; UTC conversion; seconds precision |

**Boundary rule:** If the hard part is deciding *which business date, week, rate or event instant applies*, classify it under BDT temporal logic. Use DSR-04 as a secondary tag only when timestamp parsing/conversion is also independently required.

### BDT — Business Logic & Data Transformation

Use this group when the main challenge is applying domain meaning, business rules or relational transformations.

| Category ID | Category | Include when the condition tests | Examples |
|---|---|---|---|
| BDT-01 | Domain Mapping & Classification | Translating source codes, statuses or event labels into business-defined values | Call cause to outcome; event aliases to canonical event names; punch direction aliases |
| BDT-02 | Identity & Entity Resolution | Determining which real-world entity a record belongs to | Anonymous event to signed-in user; badge to employee at punch time |
| BDT-03 | Relational Composition | Combining entities or records using relationships and temporal lookup rules | Joining events to account metadata; joining punch facts to staff history |
| BDT-04 | Aggregation & Measurement | Calculating business measures over rows or groups | Click billing totals; worked hours; overtime; daily or weekly metrics |
| BDT-05 | Temporal Business Rules | Applying time-dependent domain rules after timestamps are understood | Account-local served date; rate effective on week start; shift/week assignment; delayed fraud verdict's billing month |
| BDT-06 | Eligibility & Exclusion | Deciding whether a record or entity belongs in the business output | Excluding debug events, partner-site ads, ad previews, non-MOC calls or salaried staff |

### DPI — Data Processing & Integrity

Use this group when the main challenge concerns keys, duplicates, completeness, ordering, repeatability or preservation of changes across pipeline runs.

| Category ID | Category | Include when the condition tests | Examples |
|---|---|---|---|
| DPI-01 | Identity Keys & Deduplication | Enforcing row identity and one-row-per-key behavior | Duplicate event IDs; repeated call IDs; duplicate impression IDs; choosing historical-row unique keys |
| DPI-02 | Incremental Processing & Retention | Building correct results from rolling inputs, snapshots, incremental models or bounded source retention | Three-night raw retention; nightly incremental history tasks; latest-only staff snapshot |
| DPI-03 | Late Arrival, Replay & Ordering | Handling delayed delivery, retries, out-of-order events or source-order constraints | Device uploads delayed up to seven days; switch restart replays; late fraud verdicts; punches delivered after network recovery |
| DPI-04 | History & Change Preservation | Preserving source changes over time so later transformations can reconstruct prior state | Punch/edit history; staff rate history; badge reassignment; snapshot-to-history ingestion |
| DPI-05 | Completeness & Referential Integrity | Ensuring required related records are available and unresolved records are handled correctly | Missing punch partners; event attribution awaiting a sign-in; unmatched entity references |

**Boundary rule:** A business rule may depend on late-arriving data without being primarily a processing problem. Assign the primary category according to the condition's central question, then add a secondary DPI or BDT tag. For example, "which user owns an anonymous event?" is primarily BDT-02; "how long must the pipeline retain an anonymous event while waiting for sign-in?" is primarily DPI-03/DPI-05.

---

## 3. Classification rules

### Normalization-first processing priority

For learning and solution design, use this default order before applying downstream business rules:

1. **DSR — Data Structure & Representation:** validate schema/types, parse source representations, normalize values and standardize time. DSR-04 is especially important for timestamp units, offsets, precision and canonical timezone; DSR-01 through DSR-03 cover the other structural and value-format requirements.
2. **BDT-02 — Identity & Entity Resolution:** establish which real-world entity each usable identifier refers to, including temporal identity resolution when the source documents it.
3. **DPI-01 — Identity Keys & Deduplication:** establish row-level identity, enforce the documented uniqueness rule and resolve duplicate records.
4. **Business interpretation:** apply domain mappings, eligibility, temporal business rules, joins and calculations using the normalized and identified data.

This is a **default processing priority**, not a rule that every condition must be forced into these categories or that every pipeline must execute these steps in a rigid sequence. Source parsing and basic value normalization may be prerequisites; some identity and deduplication decisions may be interdependent. Preserve the condition's true primary category, and use secondary tags where appropriate.

The guiding principle is: **standardize the full source representation first (DSR-01–DSR-04, with special attention to time); establish real-world entity identity next (BDT-02); establish row identity and deduplicate after that (DPI-01); then apply downstream business meaning.** If a business rule reveals a need to revise an earlier normalization or identity decision, document that dependency rather than hiding it inside the business transformation.

1. **Classify the condition, not the challenge.** A single challenge will normally span several categories.
2. **Choose one primary category.** Ask: "If this condition fails, what is the main kind of correctness that is broken?"
3. **Use secondary tags sparingly.** Add them only when a second category represents a real, independently useful learning dimension.
4. **Do not classify by tool.** JOIN, CTE, window function, Python dictionary, regex and datetime are implementation techniques, not taxonomy categories.
5. **Separate representation from meaning.** Parsing an offset timestamp is DSR-04; choosing the account-local business date is BDT-05.
6. **Separate deduplication from replay mechanics.** One row per key is DPI-01; handling a source replay or out-of-order delivery is DPI-03.
7. **Separate history ingestion from historical business interpretation.** Preserving raw changes is DPI-04; deciding which rate or employee was valid at an event time is BDT-02/BDT-05.
8. **Keep contract-only conditions.** A condition required by the brief may be classified even when the small documented sample does not contain a triggering record. Mark its provenance as CONTRACT RULE in the Atlas.
9. **Do not infer hidden-data behavior.** The taxonomy describes documented requirements and known challenge notes, not unobserved production cases.
10. **Keep the taxonomy extensible.** Add a category only when repeated conditions cannot be represented cleanly by the existing definitions. Do not create a category for a one-off implementation detail.

---

## 4. Pilot classification

The following pilot maps documented challenge requirements to the taxonomy. These are condition-level classifications, not a claim that every edge case appears in the small sample.

### Week 14 — The Tap (Python)

| Documented condition | Primary category | Secondary tags | Why |
|---|---|---|---|
| Strict JSON field types and missing/null distinctions | DSR-01 | DSR-02 | The contract distinguishes source shape and JSON values. |
| Collector records arrive as JSON lines; web may report through a 1-pixel image | DSR-02 | DSR-01 | The source representation/transport must be interpreted without changing the output contract. |
| Lowercase event IDs in the required UUID format | DSR-03 | DPI-01 | Canonical formatting is required for exact event-key matching; row uniqueness is a separate DPI-01 concern. |
| Lowercase device IDs and reject IDs that cannot identify one install | DSR-03 | BDT-02, DPI-05 | Normalize the identifier's representation, then resolve whether it identifies one device entity; unusable IDs become null. |
| Event-name aliases mapped to the allowed snake-case enum | BDT-01 | DSR-03 | The central task is mapping source labels to domain-approved event names. |
| Collector time less device wait; fallback to collector time | BDT-05 | DSR-04, DPI-03 | Event-time meaning depends on send/wait behavior; timestamps also require correct representation. |
| Anonymous event attributed to the next sign-in on its device | BDT-02 | DPI-03, DPI-05 | The central task is identity resolution; delayed arrival/availability can affect whether attribution is possible. |
| Development-build/debug events excluded | BDT-06 | — | These events are not eligible business activity. |
| Duplicate SDK event IDs represent retries | DPI-01 | DPI-03 | One event identity must survive repeated delivery. |
| SDK can hold an event for up to seven days | DPI-03 | DPI-02 | The source explicitly documents delayed delivery and a bounded resend window. |
| Device ID must identify one install; unusable IDs become null | BDT-02 | DSR-03, DPI-05 | The main question is whether the identifier resolves to a unique device entity. |

### Week 11 — The Switchboard (Python)

| Documented condition | Primary category | Secondary tags | Why |
|---|---|---|---|
| JSONL fields, absent fields, JSON null and collection extras | DSR-01 | DSR-02 | Correct interpretation of the input contract is central. |
| Caller/callee normalized to usable E.164; service codes become null | DSR-03 | BDT-06 | Canonical phone representation is primary; non-phone service codes are not valid phone entities. |
| Call timestamps with different offsets/formats normalized to UTC | DSR-04 | — | The requirement is timestamp interpretation and canonical representation. |
| Cause codes and connection state mapped to completed/busy/missed/failed | BDT-01 | BDT-05 | Outcome is a domain classification with explicit precedence rules. |
| Talk duration from connect to release; zero when never connected | BDT-04 | BDT-05 | The target is a derived business measure with a no-connection rule. |
| Emit only customer-placed MOC records | BDT-06 | — | Record eligibility is the central rule. |
| Exact call_id identity and one row per call | DPI-01 | — | The key and uniqueness contract define row integrity. |
| Switch restart can resend prior files; last row for a key is scored | DPI-03 | DPI-01 | Replay behavior affects which version of a keyed record survives. |
| Older switches close long calls every 15 minutes | BDT-05 | DPI-03 | The challenge note describes domain record segmentation; ordering/repeated records may also matter, but the DOC does not specify a reconstruction algorithm. |

### Week 8 — The Auction (SQL + DAG)

| Documented condition | Primary category | Secondary tags | Why |
|---|---|---|---|
| Event timestamps stored as microseconds since epoch | DSR-04 | DSR-01 | The timestamp unit and representation must be interpreted correctly. |
| Event rows contain serve/click/invalid/valid types with overloaded detail | DSR-01 | BDT-01 | Source shape is unusual; event meaning determines how detail is interpreted. |
| Customer IDs appear with and without dashes across ad events; the account snapshot uses dashes and the target requires 10 digits without dashes | DSR-03 | BDT-03 | Canonicalize the account identifier before relating the impression to its account; the documented target representation is explicit. |
| Account-local served date and month | BDT-05 | DSR-04 | The business date depends on the account's timezone, not simply UTC date. |
| Use latest account copy before the ad, otherwise first copy | BDT-03 | BDT-05, DPI-04 | The transformation requires a temporal lookup against snapshot history. |
| Clicked flag remains true even if the latest fraud verdict makes the click unbillable | BDT-01 | BDT-05 | Two target measures intentionally have different business semantics. |
| Bill first two priced clicks; invalid latest verdict makes a click worth zero | BDT-04 | BDT-05, BDT-01 | Billing is an ordered aggregation governed by verdict state. |
| Fraud verdict after month close counts in the following month | BDT-05 | DPI-03 | The key issue is business-period assignment for a delayed verdict. |
| Exclude partner-site ads and adtest previews | BDT-06 | — | These impressions are outside the target's eligible population. |
| Duplicate impression rows must not create duplicate target keys | DPI-01 | — | The target explicitly requires one row per impression ID. |
| Three-night event retention, latest-only account snapshot and 30 nightly runs | DPI-02 | DPI-04, DPI-03 | The DAG must work with rolling event inputs and changing snapshots across scheduled runs. |
| Different data-center shipping schedules and copy-job patches | DPI-03 | DPI-02 | The brief warns about delivery timing and changing landed inputs; exact hidden cases are not specified. |

### Week 13 — The Timecard (SQL + DAG)

| Documented condition | Primary category | Secondary tags | Why |
|---|---|---|---|
| Multiple punch timestamp formats normalized to a common UTC instant | DSR-04 | DSR-02 | Timestamp strings require robust parsing and normalization. |
| Trim whitespace and normalize common null markers | DSR-03 | DSR-01 | Raw values must be converted to a canonical representation while respecting null semantics. |
| Raw action, direction, timestamp and pay type retained in *_raw fields | DPI-04 | DSR-01 | The history layer preserves original values alongside normalized values. |
| Normalize explicit action/direction/pay-type aliases | BDT-01 | DSR-03 | Source vocabulary is mapped to domain values; unknown values remain null as documented. |
| Badge reuse resolved to the employee holding the badge when swiped | BDT-02 | BDT-05, DPI-04 | Identity depends on the historical badge assignment at punch time. |
| Punches and edits retained as history from three-night rolling inputs | DPI-04 | DPI-02, DPI-03 | The pipeline must preserve events beyond raw retention and tolerate delayed corrections. |
| Staff latest-only snapshots converted into staff history | DPI-04 | DPI-02 | Snapshot changes must be retained to support historical lookup. |
| Manager-added punches count; manager-deleted punches are removed | BDT-01 | DPI-04 | Edit actions change the business punch set; history preserves the source changes. |
| Pair each OUT with the immediately preceding IN; count unpaired punches | BDT-04 | BDT-05, DPI-05 | Pairing and unresolved punches determine payable time and completeness. |
| MEAL is unpaid and BREAK is paid | BDT-01 | BDT-04 | Punch types have different payroll meaning. |
| Shift boundary, shift-start day/week and Sunday-Saturday week | BDT-05 | BDT-04 | Temporal domain rules determine which shift and reporting period receive the hours. |
| Overtime above 40 hours per week; round hours to two decimals | BDT-04 | BDT-05 | These are weekly payroll calculations and precision rules. |
| Rate effective on the first day of the week, regardless of when raise was keyed | BDT-05 | BDT-03, DPI-04 | The correct rate is selected by effective date from preserved staff history. |
| Only hourly staff receive target rows | BDT-06 | — | Eligibility for payroll output is explicitly restricted. |
| History tables use stable IDs and incremental tasks | DPI-01 | DPI-02 | Historical rows need stable identity and incremental upsert behavior. |

---

## 5. What the pilot tells us

The three-group model can classify both Python and SQL/DAG requirements without creating separate taxonomies for each language.

The agreed design priority is normalization-first: standardize time representation (DSR-04), resolve real-world identity (BDT-02), establish row keys and deduplicate (DPI-01), and then apply business interpretation. This is a preferred reasoning and processing order, not a forced taxonomy label or an inflexible execution dependency.

The most useful distinction is not "Python vs SQL", but:

- **Representation:** Is the source value structurally or syntactically understood?
- **Business meaning:** Is the right entity, state, calculation or time-dependent business rule applied?
- **Processing integrity:** Does the result remain correct across duplicates, retries, retention windows, snapshots and historical changes?

The pilot also shows that time-related conditions should not all be grouped together:
- Timestamp parsing, units and UTC conversion → DSR-04.
- Business date, shift/week assignment and effective rate → BDT-05.
- Late delivery, replay and retained history → DPI-02/DPI-03/DPI-04.

Similarly, identity is not one single problem:
- Canonicalizing an ID's text representation → DSR-03.
- Resolving an ID to a real-world person/device/account → BDT-02.
- Enforcing one row per key → DPI-01.

### Boundary rules applied during rollout

1. **DPI-04 vs BDT-05:** History preservation is a pipeline responsibility; interpreting which historical value applies at a business instant is a downstream domain rule.
2. **DPI-03 vs BDT-02:** Delayed sign-in/event arrival may affect anonymous attribution, but identity resolution remains the primary condition when the question is "who owns this event?"
3. **DPI-01 vs DPI-03:** Duplicate key handling and replay handling are related but distinct; classify the key constraint as DPI-01 and delivery/replay behavior as DPI-03.
4. **DSR-03 vs BDT-01:** Formatting a value is normalization; mapping a source concept into a business enum is domain mapping.

---

## 6. Rollout and maintenance

The v1.0 taxonomy is now applied to all 416 conditions across the 15 weekly Atlas pages.

- Every condition has one primary category and zero or more secondary tags.
- Existing week-local condition IDs and legacy topics are preserved.
- Each weekly Atlas provides a primary-category filter and visible category label while retaining its legacy topic filter and search.
- The cross-week browser at [CONDITION_TAXONOMY.html](CONDITION_TAXONOMY.html) supports search and filtering by category and week.
- The root homepage links to the cross-week browser.
- The six-stage learning structure in `ATLAS_CONTENT_STANDARD.md` remains unchanged.

For future weeks, classify from the official brief and `Week_X_DOC.md`, preserve the source contract, and add the new condition metadata to the shared mapping and Atlas browser. Do not create a new category for a one-off implementation detail. Treat later corrections as new Git commits so earlier checkpoints remain available.

## 7. Source documents used

- [Week 1 — The Handoff DOC](week-01-the-handoff/Week_1_DOC.md)
- [Week 2 — The Manifest DOC](week-02-the-manifest/Week_2_DOC.md)
- [Week 3 — The Register DOC](week-03-the-register/Week_3_DOC.md)
- [Week 4 — The Interface DOC](week-04-the-interface/Week_4_DOC.md)
- [Week 5 — The Close DOC](week-05-the-close/Week_5_DOC.md)
- [Week 6 — The Dwell DOC](week-06-the-dwell/Week_6_DOC.md)
- [Week 7 — The Timetable DOC](week-07-the-timetable/Week_7_DOC.md)
- [Week 8 — The Auction DOC](week-08-the-auction/Week_8_DOC.md)
- [Week 9 — The Basket DOC](week-09-the-basket/Week_9_DOC.md)
- [Week 10 — The Ceiling DOC](week-10-the-ceiling/Week_10_DOC.md)
- [Week 11 — The Switchboard DOC](week-11-the-switchboard/Week_11_DOC.md)
- [Week 12 — The Shot DOC](week-12-the-shot/Week_12_DOC.md)
- [Week 13 — The Timecard DOC](week-13-the-timecard/Week_13_DOC.md)
- [Week 14 — The Tap DOC](week-14-the-tap/Week_14_DOC.md)
- [Week 15 — The Span DOC](week-15-the-span/Week_15_DOC.md)
- [Atlas content standard](ATLAS_CONTENT_STANDARD.md)
- [Complete 416-condition mapping](CONDITION_TAXONOMY_MAP.md)
