# Data Contract — Week 11: The Switchboard

> **Learning simulation — draft, not a producer-approved production agreement.** Documented requirements are derived from the supplied weekly brief. Proposed operating controls and open questions are explicitly labelled.

## 1. Contract metadata

| Attribute | Value |
|---|---|
| Contract ID | DC-W11-001 |
| Version / status | 1.0 / Draft |
| Challenge type | Python streaming |
| Producer | Source system owner (TBD; role inferred from brief) |
| Engineering owner | Data Engineering (TBD) |
| Consumer | Telecom billing (as described in brief) |
| Physical platform | Not specified by brief |
| Approval | Not producer/consumer approved; learning contract |

## 2. Business purpose and data product

Normalize customer-placed telephone call records for billing.

**Producer → Engineering → Consumer:** the source system publishes the records/tables described below; Data Engineering validates, normalizes and applies the documented business semantics; the named consumer receives the target data product. Actual team names, escalation contacts and approval workflow remain TBD.

## 3. Source contract

One-million-line JSON collection stream of switch records, 10 sample. Network has two switch software generations and multiple carrier formats; restarts may resend files. Documented fields: record_type, call_id, switch, caller, callee, setup_time, connect_time, release_time, cause. collected_at and mediation metadata are bookkeeping.

**Source interface expectations**
- Treat documented source fields and types as the interface baseline; source aliases/variants are accepted only where described in the brief.
- Preserve the distinction between source event time, source write/update time, landing/load time and DAG logical date.
- Source retention and delivery constraints are part of correctness; do not assume the full historical source is available at every run.
- Source ownership, schema-change notification channel and producer-side availability SLA are not specified; agree them before production use.

## 4. Target contract

**Target name:** call_records

**Target grain:** One row per customer-placed call (MOC), keyed by call_id.

| Field | Type | Nullability | Contract |
|---|---|---|---|
| call_id | TEXT | KEY, NOT NULL | Exact switch call ID |
| caller | TEXT | NULL | E.164 + followed by digits only |
| callee | TEXT | NULL | E.164 + followed by digits only |
| connected_at | TIMESTAMP/TEXT | NULL | UTC ISO 8601 seconds |
| talk_s | INTEGER | NULL | Whole seconds from pickup to release; 0 if never connected |
| outcome | ENUM | NOT NULL | completed, busy, missed, failed |

| call_id | TEXT | KEY, NOT NULL | Exact switch call ID |
| caller | TEXT | NULL | E.164 + followed by digits only |
| callee | TEXT | NULL | E.164 + followed by digits only |
| connected_at | TIMESTAMP/TEXT | NULL | UTC ISO 8601 seconds |
| talk_s | INTEGER | NULL | Whole seconds from pickup to release; 0 if never connected |
| outcome | ENUM | NOT NULL | completed, busy, missed, failed |

**Schema note:** the table above is the target schema. It must not be confused with the raw source schema. Preserve strict output types and exact formatting, even where the source uses a different representation.

## 5. Semantics and transformation rules

Emit only record_type MOC. Normalize caller/callee to E.164; a number with no country code is US; service codes are NULL. Handle national/international dialing prefixes, punctuation, brackets, SIP/tel addresses, withheld caller and extension/routing suffixes. Normalize timestamps from ISO and YYMMDDhhmmss with offsets to UTC. If connected, outcome=completed regardless of cause. If not connected: cause 17=busy; 16/18/19=missed; otherwise failed. connected_at NULL and talk_s=0 when no pickup. Older switches may close long calls in parts; derive talk seconds from connected/release semantics and do not treat partial closure as separate call. Restarted switch files may be duplicated.

## 6. Data quality, identity and failure handling

**Identity / deduplication**
- call_id exact key. Duplicate/repeated call records do not create multiple rows; last row for key is scored. Partial long-call records need deterministic consolidation.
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

process(raw) for 1,000,000 lines in order, then finalize(). Python 3.12, standard library only, no network/files, 512 MB and 10-minute caps. No source retention or freshness SLA specified.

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












## 10. Contract validation checklist

- [ ] Source fields, types, grain and retention checked against `Week_11_DOC.md`.
- [ ] Target schema, key, nullability, enum values and formatting checked field-by-field.
- [ ] Business semantics and precedence checked against the brief.
- [ ] Event-time vs load-time / logical-date handling checked.
- [ ] Duplicate, retry, replay, late-arrival and correction behavior documented.
- [ ] Runtime, memory and schedule constraints copied only where explicitly documented.
- [ ] Assumptions, missing ownership and unspecified SLAs clearly labelled.
- [ ] Contract reviewed by producer, Data Engineering and consumer before production adoption.
