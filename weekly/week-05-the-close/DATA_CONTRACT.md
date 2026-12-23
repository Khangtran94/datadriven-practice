# Data Contract — Week 05: The Close

> **Learning simulation — draft, not a producer-approved production agreement.** Documented requirements are derived from the supplied weekly brief. Proposed operating controls and open questions are explicitly labelled.

## 1. Contract metadata

| Attribute | Value |
|---|---|
| Contract ID | DC-W05-001 |
| Version / status | 1.0 / Draft |
| Challenge type | SQL/DAG |
| Producer | Source system owner (TBD; role inferred from brief) |
| Engineering owner | Data Engineering (TBD) |
| Consumer | Finance (as described in brief) |
| Physical platform | Not specified by brief |
| Approval | Not producer/consumer approved; learning contract |

## 2. Business purpose and data product

Build a finance-ready payment close table from short-retention nightly raw copies.

**Producer → Engineering → Consumer:** the source system publishes the records/tables described below; Data Engineering validates, normalizes and applies the documented business semantics; the named consumer receives the target data product. Actual team names, escalation contacts and approval workflow remain TBD.

## 3. Source contract

raw_payments: nightly payment change log, last 7 nights. raw_fx_rates: daily published FX rate per currency/business day, last 2 nights. raw_merchants: full merchant snapshot, latest copy only. Source inventory: 281,166 / 350 / 18,487 full-table rows respectively. Payment fields include payment_id, merchant_id, amount, currency, status, settled, created_at, captured_at, updated_at, metadata, _batch_id, _correction_for, _loaded_at; FX and merchant details follow Week_5_DOC.

**Source interface expectations**
- Treat documented source fields and types as the interface baseline; source aliases/variants are accepted only where described in the brief.
- Preserve the distinction between source event time, source write/update time, landing/load time and DAG logical date.
- Source retention and delivery constraints are part of correctness; do not assume the full historical source is available at every run.
- Source ownership, schema-change notification channel and producer-side availability SLA are not specified; agree them before production use.

## 4. Target contract

**Target name:** fct_payments

**Target grain:** One row per payment_id.

| Field | Type | Nullability | Contract |
|---|---|---|---|
| payment_id | TEXT | KEY, NOT NULL | Exact unique payment identity |
| status | ENUM | NULL | authorized, captured, failed, voided, disputed |
| amount_usd | NUMERIC | NULL | USD amount, 2 decimals |
| settled_usd | NUMERIC | NOT NULL | Total settled amount in USD, 2 decimals |
| settled_in_period_usd | NUMERIC | NOT NULL | Settlement attributable to close period, USD, 2 decimals |
| captured_at | TIMESTAMP/TEXT | NULL | ISO 8601 UTC seconds precision; NULL if never captured |
| order_ref | TEXT | NULL | Last known order_ref from metadata |
| merchant_country | TEXT | NULL | Uppercase country on payment creation date |

| payment_id | TEXT | KEY, NOT NULL | Exact unique payment identity |
| status | ENUM | NULL | authorized, captured, failed, voided, disputed |
| amount_usd | NUMERIC | NULL | USD amount, 2 decimals |
| settled_usd | NUMERIC | NOT NULL | Total settled amount in USD, 2 decimals |
| settled_in_period_usd | NUMERIC | NOT NULL | Settlement attributable to close period, USD, 2 decimals |
| captured_at | TIMESTAMP/TEXT | NULL | ISO 8601 UTC seconds precision; NULL if never captured |
| order_ref | TEXT | NULL | Last known order_ref from metadata |
| merchant_country | TEXT | NULL | Uppercase country on payment creation date |

**Schema note:** the table above is the target schema. It must not be confused with the raw source schema. Preserve strict output types and exact formatting, even where the source uses a different representation.

## 5. Semantics and transformation rules

Exclude test merchants. Normalize processor-specific status words to allowed enum. Convert currency minor units using ISO 4217 currency decimal scales; use FX rate for UTC creation date, or latest earlier rate if that day has no rate. Rate re-delivery for the same day replaces prior rate. Compute total settled and portion settled within close period separately. Resolve merchant country as of payment creation date. Preserve text IDs/leading zeros and parse timestamps (zone-less interpreted UTC). Handle changed/replayed payment rows, late state changes, corrections/restatements, missing/empty/in-flight nightly copies and text NULL markers. Metadata landing is limited to 40 characters.

## 6. Data quality, identity and failure handling

**Identity / deduplication**
- payment_id. Duplicate copies/replays are not separate payments. Source precedence for corrections uses correction/batch and update semantics; do not rely only on latest load timestamp without validating restatement rules.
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

30 nightly DAG runs 2026-09-18..2026-10-17 at 03:00 UTC; target close through 2026-10-12. Per-run visibility constrained by raw retention. 512 MB / 10-minute full-schedule caps. Freshness/alert SLA not specified.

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



- What exact FX table fields and payment correction ordering are authoritative when restated batches overlap?








## 10. Contract validation checklist

- [ ] Source fields, types, grain and retention checked against `Week_5_DOC.md`.
- [ ] Target schema, key, nullability, enum values and formatting checked field-by-field.
- [ ] Business semantics and precedence checked against the brief.
- [ ] Event-time vs load-time / logical-date handling checked.
- [ ] Duplicate, retry, replay, late-arrival and correction behavior documented.
- [ ] Runtime, memory and schedule constraints copied only where explicitly documented.
- [ ] Assumptions, missing ownership and unspecified SLAs clearly labelled.
- [ ] Contract reviewed by producer, Data Engineering and consumer before production adoption.
