# Data Contract — Week 12: The Shot

> **Learning simulation — draft, not a producer-approved production agreement.** Documented requirements are derived from the supplied weekly brief. Proposed operating controls and open questions are explicitly labelled.

## 1. Contract metadata

| Attribute | Value |
|---|---|
| Contract ID | DC-W12-001 |
| Version / status | 1.0 / Draft |
| Challenge type | SQL/DAG |
| Producer | Source system owner (TBD; role inferred from brief) |
| Engineering owner | Data Engineering (TBD) |
| Consumer | Production planning (as described in brief) |
| Physical platform | Not specified by brief |
| Approval | Not producer/consumer approved; learning contract |

## 2. Business purpose and data product

Aggregate production job output, machine shots, cavities, runtime and scrap for planning.

**Producer → Engineering → Consumer:** the source system publishes the records/tables described below; Data Engineering validates, normalizes and applies the documented business semantics; the named consumer receives the target data product. Actual team names, escalation contacts and approval workflow remain TBD.

## 3. Source contract

shot_counts: machine counter reads every 2 hours and on job change, daily UTC files, last 3 nights (61,909 rows). scrap_tickets: operator scrap booking log, daily UTC files, last 3 nights (9,410 rows). jobs: nightly snapshot of jobs on floor, latest copy only (28,683 rows).

**Source interface expectations**
- Treat documented source fields and types as the interface baseline; source aliases/variants are accepted only where described in the brief.
- Preserve the distinction between source event time, source write/update time, landing/load time and DAG logical date.
- Source retention and delivery constraints are part of correctness; do not assume the full historical source is available at every run.
- Source ownership, schema-change notification channel and producer-side availability SLA are not specified; agree them before production use.

## 4. Target contract

**Target name:** job_output

**Target grain:** One row per production job. Exclude mold tryouts and jobs with no read.

| Field | Type | Nullability | Contract |
|---|---|---|---|
| job | TEXT | KEY, NOT NULL | Exact production job number |
| part | TEXT | NULL | Part number |
| shots | INTEGER | NOT NULL | Counter distance across machines where job ran |
| parts_made | INTEGER | NOT NULL | Shots × cavities active for each shot |
| scrap_parts | INTEGER | NOT NULL | Scrap parts net of reversals; zero when none |
| started_at | TIMESTAMP/TEXT | NOT NULL | First job read UTC ISO seconds |
| run_hours | NUMERIC | NOT NULL | Elapsed time between qualifying reads, 2 decimals |

| job | TEXT | KEY, NOT NULL | Exact production job number |
| part | TEXT | NULL | Part number |
| shots | INTEGER | NOT NULL | Counter distance across machines where job ran |
| parts_made | INTEGER | NOT NULL | Shots × cavities active for each shot |
| scrap_parts | INTEGER | NOT NULL | Scrap parts net of reversals; zero when none |
| started_at | TIMESTAMP/TEXT | NOT NULL | First job read UTC ISO seconds |
| run_hours | NUMERIC | NOT NULL | Elapsed time between qualifying reads, 2 decimals |

**Schema note:** the table above is the target schema. It must not be confused with the raw source schema. Preserve strict output types and exact formatting, even where the source uses a different representation.

## 5. Semantics and transformation rules

Count counter differences only between consecutive reads on the same machine with same job. Handle counter starting above zero, 16-bit wraparound, controller reset/power loss, no-response reads, duplicate/reloaded files, late job corrections and job moving between presses. Multiply each shot increment by cavity count from latest jobs snapshot taken before that shot. Run hours use qualifying same-machine/same-job read intervals. Normalize jobs typed via number pads and job suffixes. Scrap tickets may be pieces or kg; convert kg to whole parts using part weight grams; negative quantities reverse scrap; account for later reclassification, put-back and duplicate tickets. Reconcile net scrap.

## 6. Data quality, identity and failure handling

**Identity / deduplication**
- Target key job. Source read identity combines machine + read_at and job assignment; ticket identity from ticket key. Same job can run on multiple machines; aggregate across machines without double counting.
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

30 nightly runs 2026-11-06..2026-12-05 at 06:00 UTC. shot_counts and scrap_tickets last 3 nights; jobs latest snapshot. 512 MB / 10-minute full-schedule caps. Freshness/alert SLA not specified.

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








- What are the exact job snapshot fields for cavity count and part weight, and how are counter resets distinguished from wraparound?



## 10. Contract validation checklist

- [ ] Source fields, types, grain and retention checked against `Week_12_DOC.md`.
- [ ] Target schema, key, nullability, enum values and formatting checked field-by-field.
- [ ] Business semantics and precedence checked against the brief.
- [ ] Event-time vs load-time / logical-date handling checked.
- [ ] Duplicate, retry, replay, late-arrival and correction behavior documented.
- [ ] Runtime, memory and schedule constraints copied only where explicitly documented.
- [ ] Assumptions, missing ownership and unspecified SLAs clearly labelled.
- [ ] Contract reviewed by producer, Data Engineering and consumer before production adoption.
