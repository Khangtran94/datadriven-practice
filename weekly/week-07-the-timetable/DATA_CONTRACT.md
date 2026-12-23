# Data Contract — Week 07: The Timetable

> **Learning simulation — draft, not a producer-approved production agreement.** Documented requirements are derived from the supplied weekly brief. Proposed operating controls and open questions are explicitly labelled.

## 1. Contract metadata

| Attribute | Value |
|---|---|
| Contract ID | DC-W07-001 |
| Version / status | 1.0 / Draft |
| Challenge type | SQL/DAG |
| Producer | Source system owner (TBD; role inferred from brief) |
| Engineering owner | Data Engineering (TBD) |
| Consumer | Service planning (as described in brief) |
| Physical platform | Not specified by brief |
| Approval | Not producer/consumer approved; learning contract |

## 2. Business purpose and data product

Create one operational actuals record per bus/rail trip for service planning.

**Producer → Engineering → Consumer:** the source system publishes the records/tables described below; Data Engineering validates, normalizes and applies the documented business semantics; the named consumer receives the target data product. Actual team names, escalation contacts and approval workflow remain TBD.

## 3. Source contract

trip_updates: daily log of vehicle start/end/cancel reports, one file per calendar day, last 5 nights (248,460 rows). trips: complete timetable version published about weekly, last 7 nights (51,541 rows). trip_updates fields: update_id, trip_id, start_date (YYYYMMDD), route_id, vehicle_id, event_type, schedule_relationship, event_time, feed, _batch_id, _loaded_at. trips schema is defined in Week_7_DOC.

**Source interface expectations**
- Treat documented source fields and types as the interface baseline; source aliases/variants are accepted only where described in the brief.
- Preserve the distinction between source event time, source write/update time, landing/load time and DAG logical date.
- Source retention and delivery constraints are part of correctness; do not assume the full historical source is available at every run.
- Source ownership, schema-change notification channel and producer-side availability SLA are not specified; agree them before production use.

## 4. Target contract

**Target name:** trip_actuals

**Target grain:** One row per (trip_id, service_date).

| Field | Type | Nullability | Contract |
|---|---|---|---|
| trip_id | TEXT | KEY, NOT NULL | Timetable ID or feed ID for extra trip |
| service_date | TEXT | KEY, NOT NULL | YYYY-MM-DD service day |
| route_id | TEXT | NULL | Timetable route or feed route for extra trip |
| scheduled_start | TIMESTAMP/TEXT | NULL | First scheduled departure, UTC seconds precision |
| actual_start | TIMESTAMP/TEXT | NULL | First vehicle-reported start, UTC seconds precision |
| delay_s | INTEGER | NULL | Actual minus scheduled in whole seconds |
| status | ENUM | NULL | completed, started, cancelled |
| vehicle_id | TEXT | NULL | Digits-only fleet number |
| unscheduled | BOOLEAN/INTEGER | NOT NULL | 1 when not listed in timetable version in force |

| trip_id | TEXT | KEY, NOT NULL | Timetable ID or feed ID for extra trip |
| service_date | TEXT | KEY, NOT NULL | YYYY-MM-DD service day |
| route_id | TEXT | NULL | Timetable route or feed route for extra trip |
| scheduled_start | TIMESTAMP/TEXT | NULL | First scheduled departure, UTC seconds precision |
| actual_start | TIMESTAMP/TEXT | NULL | First vehicle-reported start, UTC seconds precision |
| delay_s | INTEGER | NULL | Actual minus scheduled in whole seconds |
| status | ENUM | NULL | completed, started, cancelled |
| vehicle_id | TEXT | NULL | Digits-only fleet number |
| unscheduled | BOOLEAN/INTEGER | NOT NULL | 1 when not listed in timetable version in force |

**Schema note:** the table above is the target schema. It must not be confused with the raw source schema. Preserve strict output types and exact formatting, even where the source uses a different representation.

## 5. Semantics and transformation rules

Normalize trip IDs, service dates, fleet numbers, routes, status and timestamp formats. Agency clock is UTC-7 year-round. Timetable versions apply from their start date until next version. Times after 24:00 belong to previous day. Combine start/end/cancel updates; delayed end reports and relief vehicle handoffs must not overwrite the first-start vehicle. Extra trips are identified from feed; timetable-missing trips have null scheduled_start. Trips with no start/end/cancel report do not appear. Handle repeated daily files, older rows in newer files, schedule retimes, rail/bus feed differences and export-run start timestamps.

## 6. Data quality, identity and failure handling

**Identity / deduplication**
- Composite key (trip_id, service_date). Update event identity is update_id; repeated file rows are duplicates. Timetable version is selected by effective service date.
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

30 nightly runs 2026-10-02..2026-10-31 at 13:00 UTC. trip_updates retention 5 nights, trips 7 nights. 512 MB / 10-minute full-schedule caps. Freshness SLA not specified.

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





- What is the complete timetable schema/version identifier and how is a relief-vehicle handoff represented?






## 10. Contract validation checklist

- [ ] Source fields, types, grain and retention checked against `Week_7_DOC.md`.
- [ ] Target schema, key, nullability, enum values and formatting checked field-by-field.
- [ ] Business semantics and precedence checked against the brief.
- [ ] Event-time vs load-time / logical-date handling checked.
- [ ] Duplicate, retry, replay, late-arrival and correction behavior documented.
- [ ] Runtime, memory and schedule constraints copied only where explicitly documented.
- [ ] Assumptions, missing ownership and unspecified SLAs clearly labelled.
- [ ] Contract reviewed by producer, Data Engineering and consumer before production adoption.
