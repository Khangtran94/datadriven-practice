# Data Contract — Week 04: The Interface

> **Learning simulation — draft, not a producer-approved production agreement.** Documented requirements are derived from the supplied weekly brief. Proposed operating controls and open questions are explicitly labelled.

## 1. Contract metadata

| Attribute | Value |
|---|---|
| Contract ID | DC-W04-001 |
| Version / status | 1.0 / Draft |
| Challenge type | Python streaming |
| Producer | Source system owner (TBD; role inferred from brief) |
| Engineering owner | Data Engineering (TBD) |
| Consumer | Laboratory quality (as described in brief) |
| Physical platform | Not specified by brief |
| Approval | Not producer/consumer approved; learning contract |

## 2. Business purpose and data product

Normalize production HL7 laboratory results into one quality-review row per accession and test.

**Producer → Engineering → Consumer:** the source system publishes the records/tables described below; Data Engineering validates, normalizes and applies the documented business semantics; the named consumer receives the target data product. Actual team names, escalation contacts and approval workflow remain TBD.

## 3. Source contract

JSON-lines interface-engine log (1,000,000 lines / 10 sample) wrapping HL7 v2.5.1 ORU^R01 messages. Wrapper fields: received_at (UTC log time), connection (lis-results/reflab-results), message (HL7 text with CR-separated segments). Log also contains acknowledgements, notes, test traffic, retransmissions, framing and truncated lines.

**Source interface expectations**
- Treat documented source fields and types as the interface baseline; source aliases/variants are accepted only where described in the brief.
- Preserve the distinction between source event time, source write/update time, landing/load time and DAG logical date.
- Source retention and delivery constraints are part of correctness; do not assume the full historical source is available at every run.
- Source ownership, schema-change notification channel and producer-side availability SLA are not specified; agree them before production use.

## 4. Target contract

**Target name:** lab_results

**Target grain:** One row per (accession, test).

| Field | Type | Nullability | Contract |
|---|---|---|---|
| accession | TEXT | KEY, NOT NULL | First OBR-3 component, uppercase trimmed |
| test | ENUM/TEXT | KEY, NOT NULL | glucose, sodium, potassium, creatinine, hemoglobin, wbc |
| patient_id | TEXT | NULL | 8-digit HOSP MR number |
| value | NUMERIC/TEXT | NULL | Lab value string, exactly 2 decimals |
| unit | TEXT | NULL | mg/dL, mmol/L, g/dL, 10*3/uL |
| observed_at | TIMESTAMP/TEXT | NULL | OBR-7 collection time, UTC seconds precision |
| status | ENUM/TEXT | NULL | final, preliminary, corrected |

| accession | TEXT | KEY, NOT NULL | First OBR-3 component, uppercase trimmed |
| test | ENUM/TEXT | KEY, NOT NULL | glucose, sodium, potassium, creatinine, hemoglobin, wbc |
| patient_id | TEXT | NULL | 8-digit HOSP MR number |
| value | NUMERIC/TEXT | NULL | Lab value string, exactly 2 decimals |
| unit | TEXT | NULL | mg/dL, mmol/L, g/dL, 10*3/uL |
| observed_at | TIMESTAMP/TEXT | NULL | OBR-7 collection time, UTC seconds precision |
| status | ENUM/TEXT | NULL | final, preliminary, corrected |

**Schema note:** the table above is the target schema. It must not be confused with the raw source schema. Preserve strict output types and exact formatting, even where the source uses a different representation.

## 5. Semantics and transformation rules

Parse only production messages (MSH-11=P) and ORU^R01 result content. Extract accession from OBR-3 first component. Map supported LOINC/local test codes. Resolve patient MRNs from PID-3/PID-2; MRG merge retires old MRN in favor of surviving PID. Normalize numeric values to 2 decimals; below/above reportable range, posted-in-error W and unusable values become NULL. Normalize bench units (K/uL to 10*3/uL; mEq/L to mmol/L). Convert OBR-7 to UTC using hospital Eastern and reference-lab Central zone. Status from OBX-11, else OBR-25; precedence corrected > final > W > preliminary, with U semantics as documented. Ignore acknowledgements, notes, test traffic, engine metadata and incomplete messages. Handle doubled escaping and MLLP framing.

## 6. Data quality, identity and failure handling

**Identity / deduplication**
- Composite key (accession, test). Corrections/revisions update the same logical result; later status precedence is documented. Do not emit the same key from both process() and finalize().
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

Streaming process/finalize; Python 3.12, standard library only, 1,000,000 lines, 512 MB and 10-minute caps. No source retention or freshness SLA specified.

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


- What is the complete, approved crosswalk of local lab test codes and MRN issuer namespaces?









## 10. Contract validation checklist

- [ ] Source fields, types, grain and retention checked against `Week_4_DOC.md`.
- [ ] Target schema, key, nullability, enum values and formatting checked field-by-field.
- [ ] Business semantics and precedence checked against the brief.
- [ ] Event-time vs load-time / logical-date handling checked.
- [ ] Duplicate, retry, replay, late-arrival and correction behavior documented.
- [ ] Runtime, memory and schedule constraints copied only where explicitly documented.
- [ ] Assumptions, missing ownership and unspecified SLAs clearly labelled.
- [ ] Contract reviewed by producer, Data Engineering and consumer before production adoption.
