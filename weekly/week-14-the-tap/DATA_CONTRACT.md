# Data Contract — Week 14: The Tap

> **Learning simulation — draft, not a producer-approved production agreement.** Documented requirements are derived from the supplied weekly brief. Proposed operating controls and open questions are explicitly labelled.

## 1. Contract metadata

| Attribute | Value |
|---|---|
| Contract ID | DC-W14-001 |
| Version / status | 1.0 / Draft |
| Challenge type | Python streaming |
| Producer | Source system owner (TBD; role inferred from brief) |
| Engineering owner | Data Engineering (TBD) |
| Consumer | Product analytics (as described in brief) |
| Physical platform | Not specified by brief |
| Approval | Not producer/consumer approved; learning contract |

## 2. Business purpose and data product

Normalize app analytics events across iOS, Android and web into a clean event-level dataset.

**Producer → Engineering → Consumer:** the source system publishes the records/tables described below; Data Engineering validates, normalizes and applies the documented business semantics; the named consumer receives the target data product. Actual team names, escalation contacts and approval workflow remain TBD.

## 3. Source contract

Collector JSON-lines stream, 1,000,000 records / 10 sample. Documented fields: event_id (string), event (string), user_id (string or null), device_id (string), platform (string), app_version (string), sdk (string), debug (boolean), client_ts (integer), sent_at (integer), received_at (string). Collector extras such as _batch, ip_country and collector are bookkeeping.

**Source interface expectations**
- Treat documented source fields and types as the interface baseline; source aliases/variants are accepted only where described in the brief.
- Preserve the distinction between source event time, source write/update time, landing/load time and DAG logical date.
- Source retention and delivery constraints are part of correctness; do not assume the full historical source is available at every run.
- Source ownership, schema-change notification channel and producer-side availability SLA are not specified; agree them before production use.

## 4. Target contract

**Target name:** app_events

**Target grain:** One row per valid event_id from the stream; duplicate SDK IDs are retries of the same event.

| Field | Type | Nullability | Contract |
|---|---|---|---|
| event_id | TEXT | KEY, NOT NULL | Lowercase hyphenated SDK UUID |
| event_name | ENUM/TEXT | NULL | app_open, screen_view, search, sign_up, sign_in, sign_out, add_to_cart, purchase |
| event_time | TIMESTAMP/TEXT | NOT NULL | UTC ISO seconds; collector time minus device queue wait, else collector time |
| user_id | TEXT | NULL | Signed-in user ID as text |
| device_id | TEXT | NULL | Lowercase stable install identifier; unusable IDs NULL |
| platform | ENUM/TEXT | NOT NULL | ios, android, web |
| app_version | TEXT | NULL | major.minor.patch release, no build-only value |

| event_id | TEXT | KEY, NOT NULL | Lowercase hyphenated SDK UUID |
| event_name | ENUM/TEXT | NULL | app_open, screen_view, search, sign_up, sign_in, sign_out, add_to_cart, purchase |
| event_time | TIMESTAMP/TEXT | NOT NULL | UTC ISO seconds; collector time minus device queue wait, else collector time |
| user_id | TEXT | NULL | Signed-in user ID as text |
| device_id | TEXT | NULL | Lowercase stable install identifier; unusable IDs NULL |
| platform | ENUM/TEXT | NOT NULL | ios, android, web |
| app_version | TEXT | NULL | major.minor.patch release, no build-only value |

**Schema note:** the table above is the target schema. It must not be confused with the raw source schema. Preserve strict output types and exact formatting, even where the source uses a different representation.

## 5. Semantics and transformation rules

Normalize event_id and device_id to lowercase canonical forms. Normalize OS/platform aliases to ios/android/web. Map event names and tracking-plan aliases to exact snake-case enum; unsupported values become NULL. Parse event timestamps from seconds, milliseconds, fractional seconds or text. Event time is collector received_at minus queue wait when usable; otherwise received_at, not raw device client_ts (device clock may be wrong). Normalize app version by separating release from build number; build-only values do not identify release. user_id must be text; numeric/object IDs are invalid. An event with no user belongs to the next sign-in on that device. Exclude development/debug activity and 1-pixel web GET traffic. Handle sign-in identity transition, shared family tablets, anonymous IDs, clock resets, retries and late offline uploads (up to 7 days).

## 6. Data quality, identity and failure handling

**Identity / deduplication**
- event_id is exact event identity. Duplicate SDK event IDs are retry copies, not distinct events. Device identity is an install identifier, not a user identity.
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

process(raw) once per line in order, then finalize(). Python 3.12, standard library only, 1,000,000 lines, 512 MB / 10-minute caps. No source retention or freshness SLA specified.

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










- What is the exact queue-wait field/alias map, and what precise session boundary determines which next sign-in claims an anonymous event?

## 10. Contract validation checklist

- [ ] Source fields, types, grain and retention checked against `Week_14_DOC.md`.
- [ ] Target schema, key, nullability, enum values and formatting checked field-by-field.
- [ ] Business semantics and precedence checked against the brief.
- [ ] Event-time vs load-time / logical-date handling checked.
- [ ] Duplicate, retry, replay, late-arrival and correction behavior documented.
- [ ] Runtime, memory and schedule constraints copied only where explicitly documented.
- [ ] Assumptions, missing ownership and unspecified SLAs clearly labelled.
- [ ] Contract reviewed by producer, Data Engineering and consumer before production adoption.
