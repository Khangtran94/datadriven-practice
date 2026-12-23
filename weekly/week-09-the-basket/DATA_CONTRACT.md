# Data Contract — Week 09: The Basket

> **Learning simulation — draft, not a producer-approved production agreement.** Documented requirements are derived from the supplied weekly brief. Proposed operating controls and open questions are explicitly labelled.

## 1. Contract metadata

| Attribute | Value |
|---|---|
| Contract ID | DC-W09-001 |
| Version / status | 1.0 / Draft |
| Challenge type | SQL/DAG |
| Producer | Source system owner (TBD; role inferred from brief) |
| Engineering owner | Data Engineering (TBD) |
| Consumer | Finance (as described in brief) |
| Physical platform | Not specified by brief |
| Approval | Not producer/consumer approved; learning contract |

## 2. Business purpose and data product

Calculate finance's final order charges from order lifecycle events, shopper scans and store prices.

**Producer → Engineering → Consumer:** the source system publishes the records/tables described below; Data Engineering validates, normalizes and applies the documented business semantics; the named consumer receives the target data product. Actual team names, escalation contacts and approval workflow remain TBD.

## 3. Source contract

order_events: live order/tip change table, only last 6 hours (42,594 rows). scans: daily UTC file of item scans, copied next morning, last 3 nights (223,859 rows). prices: nightly whole store price-list snapshot, latest only (33,555 rows). See Week_9_DOC for exact source schemas.

**Source interface expectations**
- Treat documented source fields and types as the interface baseline; source aliases/variants are accepted only where described in the brief.
- Preserve the distinction between source event time, source write/update time, landing/load time and DAG logical date.
- Source retention and delivery constraints are part of correctness; do not assume the full historical source is available at every run.
- Source ownership, schema-change notification channel and producer-side availability SLA are not specified; agree them before production use.

## 4. Target contract

**Target name:** order_charges

**Target grain:** One row per order_id; support-deleted orders are omitted.

| Field | Type | Nullability | Contract |
|---|---|---|---|
| order_id | TEXT | KEY, NOT NULL | Exact 8-digit order number |
| status | ENUM | NOT NULL | delivered or cancelled |
| delivered_at | TIMESTAMP/TEXT | NULL | Delivery instant in UTC, ISO seconds |
| items | INTEGER | NOT NULL | Count each item; each weighed item counts as 1 |
| subtotal | NUMERIC | NOT NULL | Price in force when ordered; weighted items multiply weight × price, rounded cents |
| tip | NUMERIC | NOT NULL | Customer's last-set tip in dollars, 2 decimals |

| order_id | TEXT | KEY, NOT NULL | Exact 8-digit order number |
| status | ENUM | NOT NULL | delivered or cancelled |
| delivered_at | TIMESTAMP/TEXT | NULL | Delivery instant in UTC, ISO seconds |
| items | INTEGER | NOT NULL | Count each item; each weighed item counts as 1 |
| subtotal | NUMERIC | NOT NULL | Price in force when ordered; weighted items multiply weight × price, rounded cents |
| tip | NUMERIC | NOT NULL | Customer's last-set tip in dollars, 2 decimals |

**Schema note:** the table above is the target schema. It must not be confused with the raw source schema. Preserve strict output types and exact formatting, even where the source uses a different representation.

## 5. Semantics and transformation rules

Resolve order lifecycle events (placed, delivered, cancelled, reinstated, deleted, tip_changed and replacement decisions) with event-time semantics. Cancelled and not reinstated orders have zero items/subtotal/tip and NULL delivered_at. A reinstated order is not cancelled. Use price list latest copy loaded before order placement; if absent then first listed price. Count each item once; handle pound items from old qty and new weight_lb formats, scales in ounces, labels whose code encodes cents, 2-for-$5 offers, returns/removed scans, replacement approval/decline, and scan-day replay (replay replaces first-sent version, not adds). Delivery can arrive late. Tip is last-set value. Normalize IDs, timestamps, event words, NULL markers and currencies.

## 6. Data quality, identity and failure handling

**Identity / deduplication**
- order_id target key. event_id identifies order events; scan identity from scan ID. Replay of same scan day replaces its original rows; never double count. Do not rely on raw retention alone to recover all order events.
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

30 nightly runs 2026-10-16..2026-11-14 at 06:00 UTC. order_events 6h, scans 3 nights, prices latest snapshot. dag.yml + one SELECT per task. ~300k raw rows, 512 MB / 10-minute caps. SLA not specified.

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







- What is the exact scan identity and event precedence for all shopper-app versions?




## 10. Contract validation checklist

- [ ] Source fields, types, grain and retention checked against `Week_9_DOC.md`.
- [ ] Target schema, key, nullability, enum values and formatting checked field-by-field.
- [ ] Business semantics and precedence checked against the brief.
- [ ] Event-time vs load-time / logical-date handling checked.
- [ ] Duplicate, retry, replay, late-arrival and correction behavior documented.
- [ ] Runtime, memory and schedule constraints copied only where explicitly documented.
- [ ] Assumptions, missing ownership and unspecified SLAs clearly labelled.
- [ ] Contract reviewed by producer, Data Engineering and consumer before production adoption.
