# DATA CONTRACT — Week 15: The Span

> **Learning simulation — draft, not a producer-approved production agreement.** Documented requirements are taken from the supplied weekly brief. Proposed controls and open questions are explicitly labelled.

## 1. Status, provenance, and classification

| Item | Value |
|---|---|
| Status | Draft learning simulation |
| Version | 1.0 |
| Challenge | Week 15 — The Span |
| Challenge type | Python streaming handler (confirmed from the brief and `handler.py`) |
| Canonical source | `Week_15_DOC.md` |
| Corroborating source | `README.md`, `handler.py`, `gold_submit.py` |
| Source volume | 1,000,000 ordered input lines; 10 documented sample records |
| Target table name | Not specified in the brief |

Evidence labels used below:

- **Documented requirement** — stated explicitly in `Week_15_DOC.md`.
- **Derived contract rule** — a direct operational interpretation needed to implement a documented requirement, without adding a new business rule.
- **Proposed operating policy** — a suggested team control, not a challenge requirement.
- **Assumption** — a provisional interpretation that needs confirmation.
- **Open question** — information the producer/consumer must clarify.

## 2. Purpose and interface

**Documented requirement:** Convert a shared stream of span JSON records from multiple tracing libraries into a normalized record set used to measure service latency and failures. Emit exactly one output row per span ID. The handler interface is:

- Call `process(raw)` once for each input line, in stream order.
- Call `finalize()` once after the final line.
- The runtime invokes this as a Python 3.12 program using only the standard library, without network or file access.

**Producer / consumer roles (role labels only; names are not supplied):**

- Source producer: tracing libraries, service-side adapters, and the shared log stream (specific accountable owner: TBD).
- Data processing: Python streaming handler (accountable owner: TBD).
- Consumer: reliability team / normalized span output (specific downstream system and owner: TBD).

## 3. Source data contract

### 3.1 Source object and grain

| Attribute | Contract |
|---|---|
| Source object | Shared log stream |
| Source record grain | One independently landed stream record; one JSON object per line |
| Full input size | 1,000,000 lines |
| Sample size | 10 records |
| Ordering | The stream is supplied in order; preserve invocation order |
| Retention | Not specified |
| Delivery cadence / trigger | Not specified |
| Delivery behavior | The brief describes repeated reports and timed-out batches being resent; duplicate delivery is therefore an explicit source condition |

**Documented requirement:** The input may contain records from multiple tracing-library generations and adapters. Logs and metrics share the pipeline, and health checks are present but are not traffic.

### 3.2 Documented source fields

These are source fields, not the normalized target schema.

| Field | Documented type | Documented meaning / constraints |
|---|---|---|
| `trace_id` | string | 32 hexadecimal characters |
| `span_id` | string | 16 hexadecimal characters |
| `parent_span_id` | string or null | Parent span identifier |
| `service` | string | Service name |
| `name` | string | Span name |
| `kind` | integer | OTLP span kind: 1 INTERNAL, 2 SERVER, 3 CLIENT, 4 PRODUCER, 5 CONSUMER |
| `start_time` | string | Unix time in nanoseconds |
| `end_time` | string | Unix time in nanoseconds |
| `status_code` | integer | OTLP status: 0 unset, 1 ok, 2 error |
| `attributes` | object | Span attributes |
| `library` | string | Tracing library identifier |

**Open question — source type inconsistency:** The field table declares `start_time` and `end_time` as strings, while the supplied sample records show these values as JSON numbers. The canonical brief does not resolve whether both JSON representations are formally valid. Do not silently narrow or broaden the producer contract; confirm with the source producer.

**Open question — source schema evolution:** The brief says multiple library generations/adapters are active but does not define a versioned envelope, schema registry, compatibility policy, or complete set of accepted source aliases.

### 3.3 Source limitations and observed variants

The accompanying `README.md` describes challenge-data conditions including partial/open span reports, alternate timestamp and duration encodings, multiple identifier encodings, legacy attribute names, nested status attributes, kind values expressed as words/tags, collector metadata, health checks, retries, and both call sides sharing an ID.

These descriptions are useful corroborating evidence and test-design context. They are not a license to invent additional canonical source fields or silently replace an explicit requirement in `Week_15_DOC.md`. Where a variant's exact parsing or precedence is not specified by the canonical brief, record it as an implementation question rather than a new producer guarantee.

## 4. Target data contract

### 4.1 Target identity and grain

| Attribute | Contract |
|---|---|
| Physical target name | Not specified |
| Record grain | One normalized row per span ID |
| Key | `span_id` |
| Key nullability | Not null |
| Expected sample rows | 10 |
| Duplicate output rows | Not allowed; duplicate keys / second rows are penalized |

**Documented requirement:** The key is the exactly matched span ID value after it has been validated/normalized to the target representation. Do not use `trace_id`, `parent_span_id`, service, or a composite key as a substitute.

### 4.2 Exact target schema

The target must contain exactly these seven columns and no extras.

| Column | Target type / representation | Nullable? | Documented rule |
|---|---|---:|---|
| `span_id` | text | No | Exactly 16 lowercase hexadecimal characters; key; one row per exactly matched span ID |
| `trace_id` | text | Yes | 32 lowercase hexadecimal characters; a 64-bit trace ID is left-padded with zeros; null if no usable source value |
| `service` | text | Yes | Service that did the work; null if no usable source value |
| `kind` | enum | Yes | One of SERVER, CLIENT, INTERNAL, PRODUCER, CONSUMER; if the library states no kind, use INTERNAL; otherwise an unrecognized value is null |
| `started_at` | timestamp | Yes | UTC; truncate to whole seconds, never round; ISO 8601 UTC with seconds precision |
| `duration_ms` | numeric in the output description; string representation specified | Yes | Elapsed milliseconds represented as a string with exactly 3 decimal places |
| `error` | bool | No | HTTP status takes precedence; 5xx fail, and 4xx fail on a CLIENT; without HTTP status, the library's own failure mark decides |

**Open question — duration type:** The target schema calls `duration_ms` numeric but also explicitly requires a string with exactly three decimal places. The sample output uses values such as `11.600`. Preserve the three-decimal representation in the challenge output; confirm whether the downstream physical column should be numeric or text before implementing a production table.

**Derived contract rule:** Nullability is per the target schema above. In particular, `span_id` and `error` must always have values for emitted rows; the other five fields may be null where the brief permits it.

## 5. Semantics and transformation rules

### 5.1 Identifiers

- **Documented requirement:** A valid target `span_id` is a 16-character lowercase hexadecimal string and is the output key. Numbers and objects are not valid target values.
- **Documented requirement:** A valid target `trace_id` is a 32-character lowercase hexadecimal string. A 64-bit trace ID is left-padded with zeros to 32 characters. Numbers and objects are not valid target values.
- **Open question:** The README describes alternate encodings (including decimal, base64, prefixed, shortened, and composite identifiers). The canonical DOC does not define a complete conversion matrix or collision policy for all such encodings. Confirm accepted source encodings and conversion rules with the challenge producer before treating them as contractual.

### 5.2 Span kind

**Documented requirement:** Map OTLP integer kinds as follows:

| Source kind | Target kind |
|---:|---|
| 1 | INTERNAL |
| 2 | SERVER |
| 3 | CLIENT |
| 4 | PRODUCER |
| 5 | CONSUMER |

If the library states no kind, target `INTERNAL`. Anything else is null.

**Open question:** The README mentions legacy/tag/string forms and library-specific zero-based enumerations. The DOC does not define a universal mapping for every such representation. Do not infer a mapping for undocumented values.

### 5.3 Timestamps and duration

- **Documented requirement:** `started_at` is UTC, ISO 8601 with seconds precision. Truncate fractional seconds; do not round.
- **Documented requirement:** `duration_ms` is elapsed time from start to end, rendered with exactly three decimal places.
- **Documented requirement:** Some libraries report a stopwatch duration without an end timestamp.
- **Open question:** The DOC does not specify how to calculate duration for every stopwatch representation or how to reconcile inconsistent units across source libraries.
- **Open question:** The DOC does not state a fallback for negative elapsed time (for example, when end precedes start). The README describes this as an observed condition, but does not establish a canonical output policy for it.

### 5.4 Service

**Documented requirement:** The value represents the service that did the work. If no usable source value exists, output null.

**Open question:** The DOC does not define precedence among conflicting service candidates (for example, service name, resource metadata, deployment metadata, or dependency name). Do not invent a universal fallback or winner order.

### 5.5 Failure semantics

**Documented requirement:**

1. If an HTTP response status is present, it takes precedence.
2. Any 5xx status means `error = true`.
3. A 4xx status means `error = true` for a CLIENT span.
4. Without HTTP status, use the library's own failure mark.
5. `error` is non-nullable.

**Open question:** The DOC does not fully specify how to identify HTTP status across all nested/legacy attribute layouts, how to treat non-numeric/unparseable HTTP values, or how to resolve contradictory status signals when the HTTP status is absent. The README gives examples of such source variations but is not a complete precedence specification.

### 5.6 Exclusions

**Documented requirement:** Health checks are not traffic and produce no output row.

**Open question:** The canonical DOC does not provide a complete authoritative list of health-check names, paths, flags, or metadata indicators. Agree the detection vocabulary with the producer; do not assume every record containing a health-like word is a health check.

## 6. Identity, deduplication, replay, and ordering

### 6.1 Required output uniqueness

**Documented requirement:** Exactly one output row per span ID. Duplicate keys, missing keys, extra rows, and second rows for the same key are penalized.

### 6.2 Repeated reports and retry behavior

**Documented requirement:**

- A span may be reported when it starts and again when it ends.
- A batch may be resent after a timeout.
- A span reported again after it ends replaces its earlier report.
- If both sides of a call log the same span ID, keep the SERVER side.
- The brief says the last row for a key is the one scored.

**Derived contract rule:** The handler must retain enough per-span state to avoid emitting duplicate target rows and to allow a later report to affect the chosen row until that span is safely finalized. The process must tolerate duplicate delivery without producing a second output row.

**Open question — precedence collision:** The DOC establishes both SERVER-side preference and replacement by a later post-end report, but does not define every collision between those rules (for example, a later CLIENT report after an earlier SERVER report, or two different completed SERVER reports). Do not implement a general “latest always wins” or “SERVER always wins” rule beyond the explicit cases without clarification.

**Open question — replay horizon:** The DOC does not specify a maximum delay between the first and replacement report, a watermark, or a safe eviction point. Any bounded state/window is an implementation strategy, not a documented business guarantee.

### 6.3 Late arrivals

**Documented requirement:** Input lines are supplied in order; reports may represent a start and a later end, and batches may be retried.

**Open question:** No event-time watermark, maximum lateness, out-of-order delivery guarantee, or replay horizon is documented. The fact that lines are supplied in order does not establish that source event times are monotonic.

## 7. Data quality and failure behavior

| Check | Required behavior / status |
|---|---|
| Target column set | Exactly seven named columns; no extras (**Documented requirement**) |
| Target key | `span_id` non-null, 16 lowercase hex; one row per key (**Documented requirement**) |
| Trace ID | Nullable; when present, 32 lowercase hex (**Documented requirement**) |
| Kind | Nullable enum from the five allowed values (**Documented requirement**) |
| Started time | Nullable UTC ISO 8601, whole-second truncation (**Documented requirement**) |
| Duration | Nullable, exactly three decimal places as a string representation (**Documented requirement**) |
| Error | Non-null boolean (**Documented requirement**) |
| Health checks | Excluded (**Documented requirement**) |
| Sample reconciliation | 10 input records must yield the 10 expected rows shown in Section 2 of the DOC (**Documented requirement**) |
| Duplicate/replay | Must not produce multiple output rows for one key (**Derived contract rule**) |
| Malformed JSON / missing key | Exact reject, quarantine, or skip behavior is not specified (**Open question**) |
| Exceptions | Any exception ends the run; already emitted rows still count (**Documented requirement**) |
| Quarantine / dead-letter store | Not specified; runtime also forbids file and network access (**Open question**) |

**Proposed operating policy:** Add local tests for malformed records, missing/invalid identifiers, null values, duplicate deliveries, start-only reports, completed reports, both-side reports, HTTP status precedence, and finalization. Keep this test suite separate from the formal requirements until producer/consumer agreement is reached.

## 8. Operational contract

### 8.1 Execution constraints

| Item | Constraint |
|---|---|
| Runtime | Python 3.12 |
| Dependencies | Standard library only |
| Network access | Prohibited |
| File access | Prohibited |
| Input size | 1,000,000 ordered lines |
| Memory budget | 512 MB |
| Runtime cap | 10 minutes for the full stream |
| Invocation | `process(raw)` once per line, then `finalize()` after the last line |
| Exception behavior | Any exception ends the run; rows already emitted still count |

These are **Documented requirements** from the challenge brief.

### 8.2 Service levels and ownership

- Freshness SLA: Not specified in brief; to be agreed with producer/consumer.
- Availability target: Not specified in brief; to be agreed with producer/consumer.
- Alerting threshold / notification time: Not specified in brief; to be agreed with producer/consumer.
- Source system owner: TBD.
- Data Engineering owner: TBD.
- Downstream consumer owner: TBD.

No production SLA, named owner, on-call rotation, or monitoring platform is implied by the challenge runtime.

### 8.3 Proposed operating controls

The following are **Proposed operating policies**, not challenge requirements:

- Measure processing duration, peak retained state, emitted row count, duplicate-key count, malformed-record count, and exception count in a real deployment.
- Alert on failed runs and unexpected output-count/key-uniqueness regressions after agreeing thresholds with consumers.
- Keep raw input or rejected-record samples only in a separately approved production environment; the challenge execution itself prohibits file and network access.
- Do not choose a state eviction horizon until the producer has documented the maximum report/retry delay.

## 9. Change management

**Proposed operating policy (not documented by the brief):**

- Treat changes to target columns, key semantics, nullability, enum values, timestamp units/time zone, duration precision, error semantics, and SERVER/retry precedence as breaking changes requiring consumer review.
- Treat additional source aliases or optional metadata as potentially compatible only after tests prove they cannot change existing normalized values.
- Version the contract and communicate changes before deployment; agree a migration window and compatibility period with the consumer.
- Maintain regression fixtures for the 10 documented sample rows and each subsequently approved edge case.

## 10. Assumptions and open questions

| ID | Type | Question / assumption |
|---|---|---|
| Q1 | Open question | Are `start_time` and `end_time` formally strings, numbers, or both? The DOC field types and sample values differ. |
| Q2 | Open question | Is `duration_ms` physically numeric or text? The schema says numeric while the required output representation is a three-decimal string. |
| Q3 | Open question | What is the complete accepted mapping for legacy kinds, zero-based kinds, and kind tags? |
| Q4 | Open question | What source encodings are officially accepted for span and trace IDs, and how should ambiguous/colliding encodings be handled? |
| Q5 | Open question | What is the precedence when SERVER preference conflicts with a later report/retry from the other side? |
| Q6 | Open question | What is the maximum time/replay horizon before a span can safely be finalized and forgotten? |
| Q7 | Open question | Which exact source fields and nested paths define HTTP status, library failure marks, and service identity? |
| Q8 | Open question | What should happen to malformed JSON, records without a usable span ID, invalid timestamps, and contradictory fields? |
| Q9 | Open question | What is the authoritative health-check detection rule/list? |
| Q10 | Open question | What are the physical target name, storage type for each field, and downstream owner? |

No producer/consumer names, physical platform, SLA, additional target fields, or undocumented winner precedence have been assumed.

## 11. Validation checklist

- [x] Read the complete canonical `Week_15_DOC.md`.
- [x] Read the complete weekly `README.md`.
- [x] Inspect the actual Python starter `handler.py` and submitted reference `gold_submit.py` to confirm the streaming lifecycle and implementation context.
- [x] Confirm Python streaming classification from `process(raw)`, `finalize()`, Python 3.12, and the runtime restrictions.
- [x] Keep source schema separate from the seven-column target schema.
- [x] Record target grain and key exactly as specified.
- [x] Record nullability, allowed kind values, timestamp precision/time zone, duration representation, and error precedence.
- [x] Cover health-check exclusion, duplicate/retry behavior, SERVER-side preference, and start/end reports.
- [x] Identify source/target type contradictions and unspecified winner/replay behavior as open questions rather than inventing rules.
- [x] Record memory, runtime, import, network, file, invocation, and exception constraints.
- [x] Confirm the target folder did not already contain `DATA_CONTRACT.md` before creation.
- [ ] Producer/consumer approval of open questions (not available in this learning simulation).
