# Data Contract — Week 08: The Auction

> **Learning simulation — draft, not a producer-approved production agreement.** Documented requirements are derived from the supplied weekly brief. Proposed operating controls and open questions are explicitly labelled.

## 1. Contract metadata

| Attribute | Value |
|---|---|
| Contract ID | DC-W08-001 |
| Version / status | 1.0 / Draft |
| Challenge type | SQL/DAG |
| Producer | Source system owner (TBD; role inferred from brief) |
| Engineering owner | Data Engineering (TBD) |
| Consumer | Ad inventory / billing (as described in brief) |
| Physical platform | Not specified by brief |
| Approval | Not producer/consumer approved; learning contract |

## 2. Business purpose and data product

Build the advertiser inventory table of ads shown and their click/billing outcome.

**Producer → Engineering → Consumer:** the source system publishes the records/tables described below; Data Engineering validates, normalizes and applies the documented business semantics; the named consumer receives the target data product. Actual team names, escalation contacts and approval workflow remain TBD.

## 3. Source contract

ad_events: daily UTC-day log of serve/click/fraud verdicts copied next morning, last 3 nights (285,128 rows). accounts: nightly snapshot of open advertiser accounts, latest copy only (14,872 rows). ad_events documented fields: impression_id, event, event_time (UTC epoch microseconds), customer_id, detail, _loaded_at. accounts includes customer_id, time_zone (IANA), currency_code and account attributes per Week_8_DOC.

**Source interface expectations**
- Treat documented source fields and types as the interface baseline; source aliases/variants are accepted only where described in the brief.
- Preserve the distinction between source event time, source write/update time, landing/load time and DAG logical date.
- Source retention and delivery constraints are part of correctness; do not assume the full historical source is available at every run.
- Source ownership, schema-change notification channel and producer-side availability SLA are not specified; agree them before production use.

## 4. Target contract

**Target name:** ad_impressions

**Target grain:** One row per impression_id (one ad served).

| Field | Type | Nullability | Contract |
|---|---|---|---|
| impression_id | TEXT | KEY, NOT NULL | Exact 22-character ad-server ID |
| customer_id | TEXT | NOT NULL | Advertiser account, 10 digits without dashes |
| served_at | TIMESTAMP/TEXT | NOT NULL | UTC ISO 8601 seconds precision |
| served_date | TEXT | NOT NULL | Display day in account timezone |
| slot | ENUM/TEXT | NULL | top-1..top-4 or bottom-1..bottom-3 |
| clicked | BOOLEAN/INTEGER | NOT NULL | 1 if any click occurred, regardless of fraud verdict |
| billed_micros | INTEGER | NOT NULL | Sum of first two priced clicks; invalid latest verdict makes click bill 0 |

| impression_id | TEXT | KEY, NOT NULL | Exact 22-character ad-server ID |
| customer_id | TEXT | NOT NULL | Advertiser account, 10 digits without dashes |
| served_at | TIMESTAMP/TEXT | NOT NULL | UTC ISO 8601 seconds precision |
| served_date | TEXT | NOT NULL | Display day in account timezone |
| slot | ENUM/TEXT | NULL | top-1..top-4 or bottom-1..bottom-3 |
| clicked | BOOLEAN/INTEGER | NOT NULL | 1 if any click occurred, regardless of fraud verdict |
| billed_micros | INTEGER | NOT NULL | Sum of first two priced clicks; invalid latest verdict makes click bill 0 |

**Schema note:** the table above is the target schema. It must not be confused with the raw source schema. Preserve strict output types and exact formatting, even where the source uses a different representation.

## 5. Semantics and transformation rules

Exclude partner-site ads and adtest previews. Normalize account IDs to 10 digits, including dash/leading-zero variants. Convert event_time from epoch microseconds. Resolve served_date using account IANA timezone effective at serve time: latest account copy before event, otherwise first available copy. Normalize event names/slot aliases. Clicked is independent of billability. Bill first two clicks with price; latest fraud verdict invalidates the click charge. A verdict arriving after the click's month closes is accounted in the following month. Handle URL-encoded click IDs, repeat clicks, delayed fraud review, cross-data-center late files, replayed days and missing account snapshot.

## 6. Data quality, identity and failure handling

**Identity / deduplication**
- impression_id is exact target key. Serve event anchors row; clicks and verdicts enrich it. Click/fraud event precedence follows event time and latest verdict semantics; load time is not event time.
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

30 nightly runs 2026-10-09..2026-11-07 at 08:00 UTC; ad_events 3-night retention, accounts latest snapshot. SQL files each one SELECT; dag.yml declares dependencies. 512 MB / 10-minute caps. SLA not specified.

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






- What exact account snapshot timestamp and fraud-verdict ordering define the effective account timezone and latest verdict?





## 10. Contract validation checklist

- [ ] Source fields, types, grain and retention checked against `Week_8_DOC.md`.
- [ ] Target schema, key, nullability, enum values and formatting checked field-by-field.
- [ ] Business semantics and precedence checked against the brief.
- [ ] Event-time vs load-time / logical-date handling checked.
- [ ] Duplicate, retry, replay, late-arrival and correction behavior documented.
- [ ] Runtime, memory and schedule constraints copied only where explicitly documented.
- [ ] Assumptions, missing ownership and unspecified SLAs clearly labelled.
- [ ] Contract reviewed by producer, Data Engineering and consumer before production adoption.
