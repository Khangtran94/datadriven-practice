# Data Contract — Week 06: The Dwell

> **Learning simulation — draft, not a producer-approved production agreement.** Documented requirements are derived from the supplied weekly brief. Proposed operating controls and open questions are explicitly labelled.

## 1. Contract metadata

| Attribute | Value |
|---|---|
| Contract ID | DC-W06-001 |
| Version / status | 1.0 / Draft |
| Challenge type | SQL/DAG |
| Producer | Source system owner (TBD; role inferred from brief) |
| Engineering owner | Data Engineering (TBD) |
| Consumer | Terminal billing (as described in brief) |
| Physical platform | Not specified by brief |
| Approval | Not producer/consumer approved; learning contract |

## 2. Business purpose and data product

Calculate storage charges for each container visit at a port terminal.

**Producer → Engineering → Consumer:** the source system publishes the records/tables described below; Data Engineering validates, normalizes and applies the documented business semantics; the named consumer receives the target data product. Actual team names, escalation contacts and approval workflow remain TBD.

## 3. Source contract

unit_visit: visit change log, last 7 nights. tariff_rate: full initial load then changed rates, last 2 nights. line_operator: full nightly shipping-line snapshot, latest copy only. Full-table rows 290,765 / 24 / 9,213. Visit fields include visit_gkey, unit_nbr, line_scac, visit_state, tariff_cd, days_chg, dsch_time, gate_out_time, last_upd_time, remarks, _batch_id, _restated_day, _loaded_at.

**Source interface expectations**
- Treat documented source fields and types as the interface baseline; source aliases/variants are accepted only where described in the brief.
- Preserve the distinction between source event time, source write/update time, landing/load time and DAG logical date.
- Source retention and delivery constraints are part of correctness; do not assume the full historical source is available at every run.
- Source ownership, schema-change notification channel and producer-side availability SLA are not specified; agree them before production use.

## 4. Target contract

**Target name:** storage_charges

**Target grain:** One row per visit_gkey.

| Field | Type | Nullability | Contract |
|---|---|---|---|
| visit_gkey | TEXT | KEY, NOT NULL | Exact visit identity, not numeric |
| unit_nbr | TEXT | NULL | ISO 6346, uppercase no spaces |
| visit_state | ENUM | NULL | discharged, held, gated_out, transshipped |
| gate_out_time | TIMESTAMP/TEXT | NULL | ISO 8601 UTC seconds precision |
| booking_ref | TEXT | NULL | Last booking_ref from remarks JSON |
| storage_usd | NUMERIC | NOT NULL | Sum of daily storage charges at effective rates |
| storage_in_period_usd | NUMERIC | NOT NULL | Portion charged up to close |
| bill_to | TEXT | NULL | Uppercase bill_to for line on terminal day of discharge |

| visit_gkey | TEXT | KEY, NOT NULL | Exact visit identity, not numeric |
| unit_nbr | TEXT | NULL | ISO 6346, uppercase no spaces |
| visit_state | ENUM | NULL | discharged, held, gated_out, transshipped |
| gate_out_time | TIMESTAMP/TEXT | NULL | ISO 8601 UTC seconds precision |
| booking_ref | TEXT | NULL | Last booking_ref from remarks JSON |
| storage_usd | NUMERIC | NOT NULL | Sum of daily storage charges at effective rates |
| storage_in_period_usd | NUMERIC | NOT NULL | Portion charged up to close |
| bill_to | TEXT | NULL | Uppercase bill_to for line on terminal day of discharge |

**Schema note:** the table above is the target schema. It must not be confused with the raw source schema. Preserve strict output types and exact formatting, even where the source uses a different representation.

## 5. Semantics and transformation rules

Exclude test shipping lines. Normalize container number, line codes, visit state, NULL markers and timezone-bearing timestamps. Terminal business day is 06:00–06:00 at UTC+8. Apply tariff rate from its effective day until the next rate starts; same-day re-delivery replaces earlier rate. Accumulate days_chg at the rate in force each day and split amount at period close. Resolve bill_to using line operator record on discharge day. Handle late holds/waivers, restated days, manual re-runs, empty/in-flight loads, partial-column updates from multiple systems, latest state and JSON remarks truncated to 40 chars.

## 6. Data quality, identity and failure handling

**Identity / deduplication**
- visit_gkey is target key. Deduplicate repeated batch rows and merge partial change-log records using source update/restatement semantics; do not assume newest row is complete.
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

30 nightly DAG runs 2026-09-25..2026-10-24 at 03:00 UTC; target period ends 2026-10-19. unit_visit retains 7 nights, tariff_rate 2 nights, line_operator latest snapshot. 512 MB / 10-minute caps. Freshness/alert SLA TBD.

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




- What is the exact merge precedence for partial unit_visit changes from the three systems?







## 10. Contract validation checklist

- [ ] Source fields, types, grain and retention checked against `Week_6_DOC.md`.
- [ ] Target schema, key, nullability, enum values and formatting checked field-by-field.
- [ ] Business semantics and precedence checked against the brief.
- [ ] Event-time vs load-time / logical-date handling checked.
- [ ] Duplicate, retry, replay, late-arrival and correction behavior documented.
- [ ] Runtime, memory and schedule constraints copied only where explicitly documented.
- [ ] Assumptions, missing ownership and unspecified SLAs clearly labelled.
- [ ] Contract reviewed by producer, Data Engineering and consumer before production adoption.
