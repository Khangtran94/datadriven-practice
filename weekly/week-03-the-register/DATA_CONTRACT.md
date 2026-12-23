# Data Contract — Week 03: The Register

> **Learning simulation — draft, not a producer-approved production agreement.** Documented requirements are derived from the supplied weekly brief. Proposed operating controls and open questions are explicitly labelled.

## 1. Contract metadata

| Attribute | Value |
|---|---|
| Contract ID | DC-W03-001 |
| Version / status | 1.0 / Draft |
| Challenge type | Python streaming |
| Producer | Source system owner (TBD; role inferred from brief) |
| Engineering owner | Data Engineering (TBD) |
| Consumer | Utility billing (as described in brief) |
| Physical platform | Not specified by brief |
| Approval | Not producer/consumer approved; learning contract |

## 2. Business purpose and data product

Produce billing-grade half-hour smart-meter usage and cumulative register readings.

**Producer → Engineering → Consumer:** the source system publishes the records/tables described below; Data Engineering validates, normalizes and applies the documented business semantics; the named consumer receives the target data product. Actual team names, escalation contacts and approval workflow remain TBD.

## 3. Source contract

JSON-lines smart-meter feed, 1,000,000 lines / 10 sample, one report per half-hour from three meter makers. Documented fields: meter_id, interval_end, kwh, register, quality. Extra collector/head-end metadata may be present. Feed includes CDC envelopes, late readings and retransmitted batches. Retention not specified.

**Source interface expectations**
- Treat documented source fields and types as the interface baseline; source aliases/variants are accepted only where described in the brief.
- Preserve the distinction between source event time, source write/update time, landing/load time and DAG logical date.
- Source retention and delivery constraints are part of correctness; do not assume the full historical source is available at every run.
- Source ownership, schema-change notification channel and producer-side availability SLA are not specified; agree them before production use.

## 4. Target contract

**Target name:** meter_readings

**Target grain:** One row per (meter_id, interval_end) 30-minute interval.

| Field | Type | Nullability | Contract |
|---|---|---|---|
| meter_id | TEXT | KEY, NOT NULL | Uppercase trimmed M-####### |
| interval_end | TEXT/TIMESTAMP | KEY, NOT NULL | UTC ISO 8601 timestamp at interval end |
| usage_kwh | NUMERIC/TEXT | NULL | kWh string with exactly 3 decimals |
| register_kwh | NUMERIC/TEXT | NULL | Cumulative kWh string with exactly 3 decimals |
| quality | ENUM/TEXT | NULL | actual or estimated |

| meter_id | TEXT | KEY, NOT NULL | Uppercase trimmed M-####### |
| interval_end | TEXT/TIMESTAMP | KEY, NOT NULL | UTC ISO 8601 timestamp at interval end |
| usage_kwh | NUMERIC/TEXT | NULL | kWh string with exactly 3 decimals |
| register_kwh | NUMERIC/TEXT | NULL | Cumulative kWh string with exactly 3 decimals |
| quality | ENUM/TEXT | NULL | actual or estimated |

**Schema note:** the table above is the target schema. It must not be confused with the raw source schema. Preserve strict output types and exact formatting, even where the source uses a different representation.

## 5. Semantics and transformation rules

Normalize meter ID. Convert interval_end from Unix seconds or ISO UTC; interpret maker-specific CDT/CST local timestamps with explicit zone labels, preserving the distinct repeated fall-back hour. Normalize start-stamped intervals to interval end. Convert Wh to kWh and format both numeric outputs to three decimals. Normalize A to actual and E/estimate to estimated; actual beats estimated for the same key. Reconcile cumulative register vs usage where relevant. Support fill-in estimates followed by real reads, CDC corrections, late delivery and whole-batch retries; ignore head-end bookkeeping.

## 6. Data quality, identity and failure handling

**Identity / deduplication**
- Composite key (meter_id, interval_end). Actual reading has documented precedence over estimated for the same interval. Other correction winner precedence must follow source change-event semantics; unresolved cases are open questions.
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

Streaming process/finalize; Python 3.12, standard library only, 1,000,000 lines, 512 MB and 10-minute caps. No calendar DAG or retention SLA specified.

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

- How are non-DST local meter timestamps without a reliable CDT/CST indicator disambiguated?










## 10. Contract validation checklist

- [ ] Source fields, types, grain and retention checked against `Week_3_DOC.md`.
- [ ] Target schema, key, nullability, enum values and formatting checked field-by-field.
- [ ] Business semantics and precedence checked against the brief.
- [ ] Event-time vs load-time / logical-date handling checked.
- [ ] Duplicate, retry, replay, late-arrival and correction behavior documented.
- [ ] Runtime, memory and schedule constraints copied only where explicitly documented.
- [ ] Assumptions, missing ownership and unspecified SLAs clearly labelled.
- [ ] Contract reviewed by producer, Data Engineering and consumer before production adoption.
