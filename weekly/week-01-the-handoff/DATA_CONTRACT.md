# Data Contract — Week 01: The Handoff

> **Learning simulation — draft, not a producer-approved production agreement.** Documented requirements are derived from the supplied weekly brief. Proposed operating controls and open questions are explicitly labelled.

## 1. Contract metadata

| Attribute | Value |
|---|---|
| Contract ID | DC-W01-001 |
| Version / status | 1.0 / Draft |
| Challenge type | Python streaming |
| Producer | Source system owner (TBD; role inferred from brief) |
| Engineering owner | Data Engineering (TBD) |
| Consumer | Finance (as described in brief) |
| Physical platform | Not specified by brief |
| Approval | Not producer/consumer approved; learning contract |

## 2. Business purpose and data product

Recover the legacy CRM customer export into one finance-ready normalized customer row per exact customer key.

**Producer → Engineering → Consumer:** the source system publishes the records/tables described below; Data Engineering validates, normalizes and applies the documented business semantics; the named consumer receives the target data product. Actual team names, escalation contacts and approval workflow remain TBD.

## 3. Source contract

One JSON object per customer from a six-year legacy CRM JSON-lines stream (1,000,000 lines; 10 sample). Source field names/locations vary across rewrites and regional exporters. Documented fields: customer_id (string), email (string), signup_ts (string in canonical form), plan (string), seats (integer), mrr (number). Export extras such as ingested_at and source are bookkeeping. Retention is not specified.

**Source interface expectations**
- Treat documented source fields and types as the interface baseline; source aliases/variants are accepted only where described in the brief.
- Preserve the distinction between source event time, source write/update time, landing/load time and DAG logical date.
- Source retention and delivery constraints are part of correctness; do not assume the full historical source is available at every run.
- Source ownership, schema-change notification channel and producer-side availability SLA are not specified; agree them before production use.

## 4. Target contract

**Target name:** normalized_customers

**Target grain:** One output row per normalized customer_id.

| Field | Type | Nullability | Contract |
|---|---|---|---|
| customer_id | TEXT | KEY, NOT NULL | Trimmed uppercase C-#######; exact string identity |
| email | TEXT | NULL | Lowercase trimmed usable address only |
| signup_at | TIMESTAMP/TEXT | NULL | ISO 8601 UTC, seconds precision |
| plan | ENUM/TEXT | NULL | free, pro, team, enterprise only |
| seats | INTEGER | NULL | Whole number; source numeric type only |
| mrr_usd | NUMERIC/TEXT | NULL | USD/month, exactly 2 decimal places as a string |

| customer_id | TEXT | KEY, NOT NULL | Trimmed uppercase C-#######; exact string identity |
| email | TEXT | NULL | Lowercase trimmed usable address only |
| signup_at | TIMESTAMP/TEXT | NULL | ISO 8601 UTC, seconds precision |
| plan | ENUM/TEXT | NULL | free, pro, team, enterprise only |
| seats | INTEGER | NULL | Whole number; source numeric type only |
| mrr_usd | NUMERIC/TEXT | NULL | USD/month, exactly 2 decimal places as a string |

**Schema note:** the table above is the target schema. It must not be confused with the raw source schema. Preserve strict output types and exact formatting, even where the source uses a different representation.

## 5. Semantics and transformation rules

Normalize customer_id by trim + uppercase and validate C-#######. Normalize email to lowercase trimmed address; unusable values become NULL. Normalize plan casing and allow only the four documented values. Accept seats only when the source value is a whole-number numeric type (not a numeric string). Parse signup timestamps across documented formats/epoch units; ambiguous US dates are month-first and zone-less values are UTC. Normalize MRR to a two-decimal USD string. Ignore exporter bookkeeping. The feed may contain broken/truncated JSON, nested/flattened and localized keys, null sentinels, duplicate/retried records and old plan aliases. Every line represents a real customer, but repeated customer keys must not create duplicate output.

## 6. Data quality, identity and failure handling

**Identity / deduplication**
- customer_id is the exact target key after trim/uppercase normalization. The brief requires one row per key but does not define conflict precedence for different versions of the same customer; agree a deterministic source-authoritative winner before production.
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

Handler.process(raw) is called once per line in source order; finalize() may emit held rows. Python 3.12, documented standard library only, 1,000,000 lines, 10-minute runtime cap. No calendar DAG or source retention SLA is specified.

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
- What is the authoritative precedence when multiple valid records for one customer_id contain conflicting customer attributes?











## 10. Contract validation checklist

- [ ] Source fields, types, grain and retention checked against `Week_1_DOC.md`.
- [ ] Target schema, key, nullability, enum values and formatting checked field-by-field.
- [ ] Business semantics and precedence checked against the brief.
- [ ] Event-time vs load-time / logical-date handling checked.
- [ ] Duplicate, retry, replay, late-arrival and correction behavior documented.
- [ ] Runtime, memory and schedule constraints copied only where explicitly documented.
- [ ] Assumptions, missing ownership and unspecified SLAs clearly labelled.
- [ ] Contract reviewed by producer, Data Engineering and consumer before production adoption.
