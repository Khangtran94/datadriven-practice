---
week: 11
folder: week-11-the-switchboard
title: The Switchboard
format: python
domain: Telecommunications / Call-detail records (CDR)
difficulty: 4
yoe_problem: 4-6
yoe_you: 3-5
yoe_gold: 5-7
confidence_you: medium
score: 0.8485
rank: 5/8
analysis: pending approval
---

# Week 11: The Switchboard — Challenge Overview

Python streaming handler · score 0.8485 · rank #5 of 8 · analysis: [GPT_Analysis.md](./GPT_Analysis.md)

## 1. The problem in one paragraph

A phone company bills customers from call-detail records (CDRs) written by the switches that carry their calls. The network has grown through acquisitions, so two generations of circuit and IP switches produce different representations of the same business event. A collector writes the records as JSON lines, and billing needs exactly one normalized row per customer-originated call. The handler must recover caller and callee numbers, the actual pickup time in UTC, billable talk duration, and the call outcome—even when phone numbers are dial strings or SIP URIs, timestamps use local offsets or compact formats, causes arrive as text, long calls are split into parts, and switches replay files after a restart.

## 2. Domain and operational context

**Domain: telecommunications operations, mediation, and billing.**

A call-detail record is the network's account of a call handled by a switch. It carries the call identity, the calling and called parties, setup/connect/release times, and a release cause. Mediation collects records from different switch families and converts them into a consistent billing representation.

The business distinction between setup, connection, and release is essential:

- **Setup:** the customer placed the call; ringing may begin.
- **Connect:** the called party picked up. This starts billable talk time.
- **Release:** the call ended.
- **Release cause:** why the switch closed the call. It does not override the fact that a call completed if a connection already occurred.

The pipeline must preserve business meaning while normalizing transport formats. A plausible-looking phone number or timestamp is not necessarily a valid one.

## 3. Input and output contract

### Input

- One million JSON lines, processed in source order.
- Each valid customer-originated call is represented by an MOC (mobile-originated call) record.
- Older circuit switches use compact timestamps such as `YYMMDDhhmmss-0600` and may omit the leading plus from international phone digits.
- Newer SIP/SBC records commonly use ISO 8601 timestamps and formatted E.164 numbers.
- Cause values may be numeric, Q.850/SIP Reason text, or standard cause names.
- A long call may be closed into multiple 15-minute records.
- A switch restart can replay previously collected files, so repeated records are expected.

The documented source fields include `record_type`, `call_id`, `switch`, `caller`, `callee`, `setup_time`, `connect_time`, `release_time`, and `cause`. Collection metadata such as `collected_at`, file names, and sequence numbers is not part of the billing output.

### Output

Exactly one row per `call_id`, with exactly six fields:

| Field | Meaning | Required representation |
|---|---|---|
| `call_id` | Exact switch call identifier | Text, key, not null |
| `caller` | Calling party | Nullable E.164 text: leading `+`, then digits |
| `callee` | Called party | Nullable E.164 text: leading `+`, then digits |
| `connected_at` | Time the called party picked up | Nullable UTC ISO 8601 timestamp, seconds precision |
| `talk_s` | Elapsed time from pickup to release | Nullable integer seconds |
| `outcome` | Final call outcome | Non-null enum: `completed`, `busy`, `missed`, `failed` |

### Business rules

1. Emit one row for each customer-placed call (MOC), regardless of which switch handled it.
2. Preserve `call_id` exactly and emit only one row per key.
3. Normalize usable caller/callee values to E.164. A 10-digit number without a country code is US; a short service code such as `911` is not an E.164 number and becomes null.
4. Convert offset-aware and compact local switch timestamps to UTC.
5. `connected_at` is null when nobody picked up.
6. `talk_s` is whole elapsed seconds from connect to release; it is zero when no connection occurred.
7. If a call connected, outcome is `completed` regardless of release cause.
8. If it never connected: cause 17 means `busy`; causes 16, 18, and 19 mean `missed`; all other or unusable causes mean `failed`.
9. Ignore collection bookkeeping fields in the output.
10. Merge long-call parts and replayed records so the final output has one row per call ID. The last row for a key is the row scored.

## 4. What makes the input difficult

The README lists 24 conditions. The most consequential families are:

1. **Phone-number normalization:** 10-digit US national numbers (17.9%); international digits without a plus (38.1%); formatted spaces/brackets (17.7%); SIP/tel URIs (6.4%); extensions, routing parameters, international exit prefixes, and privacy markers.
2. **Timestamp normalization:** local switch time with offsets (17.9%); compact `YYMMDDhhmmss` timestamps (38.1%); zero sentinels (10.2%); epoch seconds/milliseconds, fractional ISO and HTTP Date formats (4.6%).
3. **Cause and outcome interpretation:** cause values may be text such as `Q.850;cause=17` or names such as `USER_BUSY` (18.4%). Connection state takes precedence over the release cause.
4. **Record identity and stream state:** a call may be split into 15-minute parts (18.3%); repeated records/replays account for 3.0%; records can arrive out of order.
5. **Schema and record classification:** JSON key order changes (30.0%); MOC can appear under standard names such as `moCallRecord` or `mobileOriginatedCall` (3.9%); collection metadata must not leak into the target schema (10.0%).

The condition percentages overlap: one record may simultaneously have a legacy timestamp, a formatted number, and a textual cause. They should not be added as if they were mutually exclusive partitions.

## 5. Data-engineering concepts exercised

| Concept | Why it matters here |
|---|---|
| Streaming state and finalization | Parts and replays mean a call may not be ready to emit when its first line arrives |
| Business-key aggregation | `call_id` defines the output grain, independent of switch, file, or sequence |
| Idempotency and deduplication | Replayed files and repeated segments must not create extra rows or double-count talk time |
| Out-of-order event handling | Earliest pickup and latest release may arrive in separate records |
| Semi-structured JSON normalization | Key order, aliases, nested wrappers, and malformed envelopes affect field extraction |
| Phone-number canonicalization | National, international, URI, service-code, and privacy representations have different rules |
| Time-zone normalization | Local switch time must be converted to the correct UTC instant |
| Event-time arithmetic | Talk time begins at pickup, not setup; missing pickup is a distinct business state |
| Domain-code interpretation | Q.850/SIP causes must map to billing outcomes without overriding connection state |
| Exact schema enforcement | Output key set, nullability, and strict types are part of the score |

## 6. Difficulty and experience-equivalent estimate

| Artifact | Estimated level | Heuristic experience-equivalent range | Rationale |
|---|---|---:|---|
| Problem requirements | Hard (4/5) | 4–6 years | Multiple source dialects, strict billing semantics, compact timestamps, and stateful call reconstruction |
| Current `handler.py` | Intermediate–Hard | 3–5 years | Strong JSON recovery, field aliases, and broad parsing; some source variants and state-merging semantics remain narrower than the reference |
| Reference `gold_submit.py` | Advanced | 5–7 years | Compact per-call state, explicit format handling, cause precedence, and deferred one-row-per-key emission |

These are heuristic estimates of the problem and visible implementation patterns, not a measurement of anyone's actual employment history or seniority. Confidence is medium because the hidden stream is unavailable for independent inspection.

## 7. Common implementation traps

- Treating every input line as a complete call and emitting it immediately.
- Summing durations of replayed 15-minute segments, which can double-count talk time.
- Using setup time as pickup time when only `billsec` is available.
- Treating a textual `Q.850` label's digits as the cause code (extracting 850 instead of 17).
- Prepending `+1` to every number without a plus, including international numbers.
- Stripping every non-digit from a SIP URI and accidentally including digits from its host or routing parameters.
- Keeping extensions, international exit prefixes, service codes, or privacy labels as if they were public E.164 numbers.
- Parsing a local timestamp as UTC without applying its explicit offset.
- Treating zero connect time as a real Unix epoch.
- Mapping a connected call to `failed` because its release cause is abnormal.
- Copying the full source object and leaking collection metadata into the six-column target.
- Using an unbounded list of all historical candidates when a compact per-call aggregate is sufficient.

## 8. Learning path

1. **Start with the billing contract.** Write down the six output fields, nullability, strict types, and one-row-per-`call_id` grain.
2. **Separate setup, connect, and release.** Work through examples where a call rings, is answered, or is never answered.
3. **Normalize phone values in layers.** Extract the actual number from the source representation, remove presentation syntax, apply national/international rules, and validate E.164.
4. **Normalize timestamps before comparing them.** Parse the source offset or epoch unit, convert to UTC, and only then merge timestamps.
5. **Model repeated call records as state updates.** Keep the earliest valid connection, latest release, stable party numbers, and the correct no-pickup cause.
6. **Make merging idempotent.** Reprocessing the same segment must not add its duration again.
7. **Defer output until the key is reconciled.** Use `finalize()` to emit one final row per call ID when the task contract requires it.
8. **Validate by condition and by output column.** The overall score can hide weak recovery in a high-frequency phone or cause format.

## 9. Interview questions

1. Why is `call_id` the business key, and why should `switch`, file name, or sequence number not be part of it?
2. How do you merge multiple call segments when the earliest connect and latest release can arrive out of order?
3. Why is merging with `min(connect_time)` and `max(release_time)` not enough to make duplicate segments idempotent?
4. Why does a valid connect time take precedence over Q.850 release cause?
5. How would you parse `Q.850;cause=17` without accidentally reading 850 as the cause?
6. How do you distinguish a 10-digit US national number from an international number stored without a plus?
7. How should `261101180028-0600` be converted to UTC?
8. What state is sufficient to reconstruct a long call without retaining every raw input record?
9. How would you test that a replayed segment cannot increase talk time twice?
10. What invariants would you assert before emitting the final six-column row?

## 10. Companion analysis

See [GPT_Analysis.md](./GPT_Analysis.md) for the code-level comparison between `handler.py` and `gold_submit.py`, the scorecard, prioritized findings, recommended changes, and validation scenarios.
