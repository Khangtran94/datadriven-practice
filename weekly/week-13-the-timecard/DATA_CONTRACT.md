# Data Contract — Week 13: The Timecard

> **Learning simulation — draft, not a producer-approved production agreement.** Documented requirements are derived from the supplied weekly brief. Proposed operating controls and open questions are explicitly labelled.

## 1. Contract metadata

| Attribute | Value |
|---|---|
| Contract ID | DC-W13-001 |
| Version / status | 1.0 / Draft |
| Challenge type | SQL/DAG |
| Producer | Source system owner (TBD; role inferred from brief) |
| Engineering owner | Data Engineering (TBD) |
| Consumer | Payroll (as described in brief) |
| Physical platform | Not specified by brief |
| Approval | Not producer/consumer approved; learning contract |

## 2. Business purpose and data product

Produce weekly payroll summaries from clock punches, manager corrections and HR staff snapshots.

**Producer → Engineering → Consumer:** the source system publishes the records/tables described below; Data Engineering validates, normalizes and applies the documented business semantics; the named consumer receives the target data product. Actual team names, escalation contacts and approval workflow remain TBD.

## 3. Source contract

punches: daily badge swipe log copied next morning, last 3 nights (36,657 rows). timecard_edits: daily manager add/delete punch log, last 3 nights (960 rows). staff: nightly HR snapshot, latest copy only (12,400 rows).

**Source interface expectations**
- Treat documented source fields and types as the interface baseline; source aliases/variants are accepted only where described in the brief.
- Preserve the distinction between source event time, source write/update time, landing/load time and DAG logical date.
- Source retention and delivery constraints are part of correctness; do not assume the full historical source is available at every run.
- Source ownership, schema-change notification channel and producer-side availability SLA are not specified; agree them before production use.

## 4. Target contract

**Target name:** timecards

**Target grain:** One row per (employee_id, week_start), hourly staff only.

| Field | Type | Nullability | Contract |
|---|---|---|---|
| employee_id | TEXT | KEY, NOT NULL | Hourly employee holding badge at swipe time |
| week_start | TEXT | KEY, NOT NULL | Sunday start date (YYYY-MM-DD) |
| days_worked | INTEGER | NOT NULL | Days with a shift that has paid hours |
| hours_worked | NUMERIC | NOT NULL | Paid hours, 2 decimals |
| overtime_hours | NUMERIC | NOT NULL | Weekly hours above 40, 2 decimals |
| unpaired_punches | INTEGER | NOT NULL | Punches without partner after corrections |
| hourly_rate | NUMERIC | NOT NULL | Rate effective on week's first day |

| employee_id | TEXT | KEY, NOT NULL | Hourly employee holding badge at swipe time |
| week_start | TEXT | KEY, NOT NULL | Sunday start date (YYYY-MM-DD) |
| days_worked | INTEGER | NOT NULL | Days with a shift that has paid hours |
| hours_worked | NUMERIC | NOT NULL | Paid hours, 2 decimals |
| overtime_hours | NUMERIC | NOT NULL | Weekly hours above 40, 2 decimals |
| unpaired_punches | INTEGER | NOT NULL | Punches without partner after corrections |
| hourly_rate | NUMERIC | NOT NULL | Rate effective on week's first day |

**Schema note:** the table above is the target schema. It must not be confused with the raw source schema. Preserve strict output types and exact formatting, even where the source uses a different representation.

## 5. Semantics and transformation rules

Use punch_id as swipe identity and edit_id for manager corrections. Manager-added punch behaves like swipe; deleted punch is removed from history. Resolve badge ownership as of swipe timestamp because HR can reissue returned badges. Only hourly/non-exempt staff rows. Normalize badge padding/prefixes and clock action variants; MEAL_OUT/IN are unpaid, BREAK_OUT/IN are paid. Pair OUT with immediately preceding IN; unpaired punches add no hours. Shift belongs to week/day it starts; weeks Sunday–Saturday UTC; shift crossing midnight stays with start week. IN >3h after prior OUT starts new shift. A worked day requires paid hours. Overtime is weekly hours above 40. Apply rate_from effective on Sunday regardless of when raise keyed. Handle offline clocks, late files/edits, deleted punches, badge reassignment and staff absent from current snapshot using historical ownership.

## 6. Data quality, identity and failure handling

**Identity / deduplication**
- Target composite key (employee_id, week_start). Punch source key punch_id; edit identity edit_id. Badge is not a durable employee key. Staff-history identity and merge key must be separately validated against DOC/source; don't infer SCD2 solely from snapshots.
- Enforce target uniqueness at the documented grain before publishing.
- Retries and replays must be idempotent: processing the same source delivery again must not create additional business rows.
- Where the brief does not define a conflict winner, record it as an open question rather than inventing one.

**Minimum validation**
- Required keys are present, correctly typed and conform to their documented format.
- Nullable fields use NULL only when the source has no usable value or the brief explicitly requires it.
- Enum, numeric precision, timestamp timezone and output type rules are enforced.
- Row counts and key-level reconciliation are checked against accepted source records and expected business grain.
- Invalid, malformed or incomplete records are counted and routed to a reject/quarantine path where the implementation platform supports it; do not silently discard without observability.

**Failure policy (proposed)**
- Fail the affected task or quarantine the affected record according to severity; alert the Data Engineering owner.
- Preserve enough source metadata to replay a quarantined record safely.
- Never publish a partially validated target as complete without an explicit consumer-facing status.

## 7. Operational contract

28 nightly runs 2026-11-15..2026-12-12 at 06:00 UTC. punches/timecard_edits retain 3 nights; staff latest snapshot. Starter DAG has punches_history, timecard_edits_history, staff_history feeding timecards. About 50k raw rows, 512 MB / 10-minute caps. Freshness SLA not specified.

**Production SLA:** Not specified in the brief. Agree freshness, availability, incident response, alerting thresholds, recovery time and backfill policy with producer and consumer before treating this as a production contract.

**Ownership fields to complete before production:** named producer owner, named consumer owner, Data Engineering on-call/contact, support hours, escalation channel and data classification/access policy.

## 8. Change management (proposed policy)

| Change | Compatibility | Required action |
|---|---|---|
| Add nullable target field | Usually backward-compatible | Version/minor release; notify consumers and update tests |
| Add a new enum value | Potentially breaking | Review consumer handling before release |
| Rename/remove field or change type | Breaking | New major contract version and migration window |
| Change grain, key, timezone, unit or business meaning | Breaking | Consumer approval, backfill/reconciliation plan and major version |
| Change source delivery/retention or correction semantics | Operationally breaking | Reassess completeness, replay strategy and DAG schedule |

Producer should announce breaking changes before deployment; Data Engineering assesses impact; consumers validate migration. The notice period and deprecation window are **TBD**, not promised by the challenge brief.

## 9. Assumptions and open questions

- This document is a production-style exercise based on a challenge brief, not evidence that a real company has approved these terms.
- Physical database/table locations, security classification, named owners, support contacts, availability SLA and incident process are not supplied.
- Any unresolved winner precedence, source-field ambiguity or history-retention gap must be agreed with the producer/consumer before production enforcement.









- Confirm the historical staff identity strategy for badge reuse and the authoritative staff-history key; a latest snapshot alone cannot prove past badge ownership.


## 10. Contract validation checklist

- [ ] Source fields, types, grain and retention checked against `Week_13_DOC.md`.
- [ ] Target schema, key, nullability, enum values and formatting checked field-by-field.
- [ ] Business semantics and precedence checked against the brief.
- [ ] Event-time vs load-time / logical-date handling checked.
- [ ] Duplicate, retry, replay, late-arrival and correction behavior documented.
- [ ] Runtime, memory and schedule constraints copied only where explicitly documented.
- [ ] Assumptions, missing ownership and unspecified SLAs clearly labelled.
- [ ] Contract reviewed by producer, Data Engineering and consumer before production adoption.
