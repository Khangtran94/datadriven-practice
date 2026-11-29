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
analysis: complete
---

# Week 11 — The Switchboard: Detailed Code Analysis

**Your score:** 0.8485 · **Rank:** #5 of 8 · **Records recovered:** 796,578 / 811,936  
**Your submission:** `handler.py` · **Reference:** `gold_submit.py`  
**Scored:** 29 November 2026

This document compares the two checked-in implementations, not an imagined ideal solution. It explains what each implementation actually does, why the differences matter to the observed score, what should be changed first, and which README conditions remain unresolved even in the reference code.

Related guide: [GPT_Challenge_Overview.md](./GPT_Challenge_Overview.md) · Source contract: [README.md](./README.md) · [Week_11_DOC.md](./Week_11_DOC.md)

---

## 1. Executive diagnosis

The central weakness is not JSON parsing or the ability to emit a final table. Your handler already has a useful streaming shape: it buffers one compact state per `call_id`, returns no rows from `process()`, and emits one row per key from `finalize()`.

The biggest gaps are in the business interpretation of records:

1. It recognizes only the literal record type `MOC`, while the stream contains other names and representations for mobile-originated calls.
2. It normalizes ordinary phone strings, but not the wider set of telephone representations found in SIP, dial strings, extensions, routing metadata, and privacy cases.
3. It parses several timestamp formats, but has narrower format and timezone coverage than the reference.
4. It extracts numeric causes but does not map named Q.850 causes such as `USER_BUSY`.
5. It replaces a call's stored record with a selected later record instead of reconciling the fields from all parts of that call.

The reference implementation addresses much of this by separating extraction, normalization, and per-key state merging. It is not perfect: source inspection shows that it also does not implement every README condition, notably the `billsec`-only pickup reconstruction and some dial-string edge cases.

### Scorecard

| Output column | Correct | Wrong | Missed | Main diagnostic |
|---|---:|---:|---:|---|
| `callee` | 85% | 14,647 | 109,842 | Broad phone-format coverage is the largest opportunity |
| `outcome` | 87% | 88,852 | 15,358 | Named/text causes and record classification |
| `connected_at` | 88% | 28,225 | 71,289 | Timestamp variants and missing pickup interpretation |
| `talk_s` | 88% | 83,933 | 15,581 | Segment reconciliation and pickup/release arithmetic |
| `caller` | 90% | 0 | 79,351 | Missing records and unsupported caller representations |
| `call_id` | 98% | 0 | 15,358 | MOC filtering and call identity extraction |

The scorecard points to two different error types:

- **Missed values** often begin upstream: the row was not recognized as an MOC, the identifier was not found, or a value could not be parsed.
- **Wrong values** often come from interpretation: selecting the wrong phone digits, cause, connection time, or segment version.

Do not treat each column as an independent parser problem. One dropped MOC record can create misses in several output columns at once.

---

## 2. Understand the target grain before comparing code

The output grain is **one customer-originated call per exact `call_id`**. The input grain is a JSON record emitted by a switch. These are not necessarily the same thing.

A call may produce:

- one complete record;
- multiple records because a long call is closed in 15-minute parts;
- a replay of a record after a switch restart;
- records that arrive in an order different from their event times.

The required output is exactly six fields:

| Field | Contract |
|---|---|
| `call_id` | Exact call identifier; key; not null |
| `caller` | Nullable E.164 text |
| `callee` | Nullable E.164 text |
| `connected_at` | Nullable UTC timestamp, seconds precision |
| `talk_s` | Whole seconds from pickup to release; zero if never connected |
| `outcome` | `completed`, `busy`, `missed`, or `failed` |

The business precedence is important:

1. A usable connection time means the call was answered.
2. An answered call is `completed`, regardless of the release cause.
3. Only if the call was not answered does the cause determine `busy`, `missed`, or `failed`.
4. Talk time is measured from pickup to release, not setup to release.

This means a call is not safely finalized just because one input line has arrived. The handler must reconcile every relevant record for that key before emitting its final row.

---

## 3. High-level architecture: your handler vs reference

### Your implementation

`handler.py` follows this flow:

```text
raw JSON line
    |
    v
fast path: flat canonical JSON?
    | yes                         | no
    v                             v
_make_entry()                 _slow()
                                  |
                         repair / decode / salvage
                                  |
                         _canonicalize() each row
                                  |
                              _make_entry()
    |                             |
    +-------------+---------------+
                  v
             _store(entry)
                  |
          records[call_id] = tuple
          (one selected entry per key)
                  |
               finalize()
                  |
           one output row per key
```

The important behavior is in `_store()`: it decides which whole entry survives. It does not merge the individual business fields across parts.

### Reference implementation

`gold_submit.py` follows a more explicit normalize-and-aggregate flow:

```text
raw JSON line
    |
    v
_decode()
    |
    v
_fields()
  - identify MOC / aliases / wrappers
  - extract call id, parties, times, cause, timezone
    |
    v
_normalize each value
  - _phone()
  - _timestamp()
  - _cause()
    |
    v
merge into held[call_id]
  - preserve available phone values
  - earliest valid connection
  - latest valid release
  - cause state only while unanswered
    |
    v
finalize()
    |
    v
derive final outcome + talk seconds
    |
    v
one output row per call_id
```

The most important conceptual difference is:

- Your `_store()` chooses a **winning record**.
- Gold's `process()` updates a **call-level state**.

When one call is represented by multiple records, state reconciliation is the more appropriate model.

---

## 4. Priority 1 — MOC classification and field extraction

<badge color="danger">High impact</badge>

### Your current behavior

In `_make_entry()`:

```python
rt = src.get("record_type")
if not isinstance(rt, str) or rt.strip().upper() != "MOC":
    return None
```

This accepts only the literal value `MOC` (case-insensitive and with surrounding whitespace removed).

Your `_FIELD_ALIASES` map handles a useful but relatively small set of field-name aliases, for example:

- `recordType` → `record_type`
- `callId` → `call_id`
- `callerPhone` / `callingNumber` → `caller`
- `calleePhone` / `calledNumber` → `callee`
- `connectTime` / `connectedTime` → `connect_time`
- `releaseCause` / `causeCode` → `cause`

Nested dictionaries are flattened by `_flatten()`, and `_rows_from_value()` recognizes top-level lists under `rows`, `records`, `items`, and `calls`.

### Reference behavior

Gold's `_fields()` has a wider classification and extraction layer:

- MOC aliases such as `mo`, `moCall`, `moCallRecord`, `mobileOriginatedCall`, `originating`, `outbound`, and continuation/final variants;
- alternate type keys such as `cdrType`, `callType`, `recordKind`, `eventType`, `kind`;
- direction-based inference for outbound/originating calls;
- known wrappers such as `cdr`, `record`, `payload`, `data`, `event`, and `call`;
- grouped fields such as `parties`, `timing`, `timestamps`, and `details`;
- a broader alias list for call ID, caller, callee, connection time, release time, and cause.

### Example

```json
{
  "recordType": "mobileOriginatedCall",
  "callId": "CALL-1001",
  "parties": {
    "callingPartyNumber": "+14155550100",
    "calledPartyNumber": "+442079460018"
  }
}
```

**Your handler:** canonicalizes some field names, but the type value is not `MOC`, so `_make_entry()` rejects it.

**Gold:** recognizes the type alias and searches the known grouped fields.

### Why this matters

A rejected record cannot contribute any of the six output fields. This is consistent with the 15,358 missed `call_id` values and the same count of missed `outcome` values. A classification miss also propagates into caller, callee, time, and duration.

### Recommended change

Separate classification from entry construction:

1. Normalize type labels with one canonical key function.
2. Recognize the supported MOC aliases.
3. Resolve the record type from known type keys.
4. Use direction only when the type is missing or generic and the source contract supports that inference.
5. Extract fields from known wrappers and groups, rather than recursively treating every arbitrary nested object as equivalent.

Do not accept every record whose name contains `mo`: for example, `moSMSRecord` is not a voice call. Use an explicit allowlist and test negative examples.

---

## 5. Priority 2 — Phone-number normalization

<badge color="danger">Highest cell-level opportunity</badge>

The `callee` column has the lowest correctness at 85%, with 109,842 missed values and 14,647 wrong values.

### Your current behavior

Your normalizer has two stages.

First, `_normalize_phone()` accepts strings and integers, strips a leading `tel:`, and only permits characters matching:

```python
_PHONE_CHARS_RE = re.compile(r"^\+?[0-9\s()./-]+$")
```

It removes presentation characters and preserves an optional leading plus.

Second, `_apply_phone_business_rules()`:

- removes international exit prefixes `011` and `00`;
- converts a 10-digit number without a plus to `+1`;
- treats longer digit strings without a plus as international;
- rejects very short values and numbers whose first country-code digit is zero;
- enforces the 15-digit E.164 maximum.

This is a reasonable baseline for simple formatted numbers. The limitation is that the first stage rejects many valid source representations before the business rules can run.

### Reference behavior

Gold's `_phone()` adds several normalization layers:

1. Supports structured phone dictionaries and country-code fields.
2. Accepts integer and integer-valued float inputs.
3. Extracts a URI from a display-name form such as `"Office" <sip:+...>`.
4. Handles `sip:`, `sips:`, and `tel:` forms.
5. Removes URI host, query, and semicolon parameters.
6. Decodes selected percent-encoded phone characters.
7. Removes extensions and pause suffixes.
8. Handles dialed outside-line prefixes and selected feature codes.
9. Handles international exit prefixes and parenthesized trunk notation.
10. Returns compact integer digits internally, adding the plus sign only when creating the final row.

### Important examples

| Source value | Expected treatment |
|---|---|
| `(415) 555-0100` | `+14155550100` |
| `+44 (0)20 7946 0018` | `+442079460018` |
| `tel:+1-415-555-0100` | `+14155550100` |
| `sip:+14155550100@pbx.example;user=phone` | Extract the user number, not digits from the host |
| `+1 415 555 0100 x204` | Remove the extension |
| `+1 415 555 0100;npdi;rn=2125550100` | Keep the dialed number, not the routing number |
| `anonymous` | `NULL` |
| `911` | `NULL` |

### Gaps in your code

- SIP addresses fail the initial character whitelist.
- `tel:` with URI parameters or extensions can still fail the whitelist after the prefix is removed.
- `(0)` is reduced to digits, so the trunk zero is retained when it should be removed for many international forms.
- Extensions and routing parameters are not separated from the public number.
- A trailing BCD filler `F` is rejected.
- Display-name and percent-encoded URI forms are rejected.
- Seven-digit local dialing cannot be completed using the caller's area code.

### Important correction: gold is not a complete implementation of every phone condition

The reference handles many more cases, but its checked-in `_phone()` does not visibly strip a trailing BCD `F` filler, and it does not reconstruct a seven-digit local number using the caller's area code. Those conditions should not be described as fully solved by gold.

### Recommended change

Use a staged parser, not a single “remove all non-digits” regex:

```text
raw value
   |
   +--> structured dict? -> extract number + country code
   |
   +--> display-name / URI? -> isolate URI user part
   |
   +--> strip URI query / host / routing parameters
   |
   +--> remove extension / pause / BCD filler
   |
   +--> normalize international exit and trunk prefixes
   |
   +--> apply national numbering rule
   |
   +--> validate E.164 length and country-code shape
   |
   v
E.164 string or NULL
```

Keep the raw value available during parsing. Do not blindly strip all digits from a SIP URI: the host and routing parameters can contain digits that are not part of the called number.

---

## 6. Priority 3 — Timestamp parsing and timezone semantics

### Your current behavior

Your `_parse_timestamp()` supports:

- epoch strings with 10, 13, 16, or 19 integer digits;
- ISO-like timestamps accepted by `datetime.fromisoformat()`;
- a special space-separated timestamp with an hour-only offset;
- compact 12-digit timestamps with an explicit `±HHMM` or `±HH:MM` offset;
- conversion of aware timestamps to UTC.

For a timestamp without timezone information, your code does:

```python
return ts.replace(tzinfo=_UTC)
```

That assumes the timestamp was already UTC.

### Reference behavior

Gold's `_timestamp()` additionally supports:

- 12- and 14-digit compact timestamps;
- fractional seconds in compact forms;
- epoch values in seconds, milliseconds, microseconds, and nanoseconds;
- explicit UTC/GMT suffixes;
- a timezone supplied separately on the record;
- a default zone for a timestamp without its own offset;
- common missing and no-pickup sentinels such as `0`, `never`, `unanswered`, and `0000-00-00...`.

Gold stores timestamps as integer microseconds from the epoch while processing. It formats the UTC string only in `finalize()`.

### Example: explicit offset

```text
Source: 261101180028-0600
Local:  2026-11-01 18:00:28 at UTC-06:00
UTC:    2026-11-02 00:00:28Z
```

The offset is part of the instant. Simply attaching UTC to the local clock reading would shift the event by six hours.

### Example: zone supplied separately

```json
{
  "connect_time": "2026-11-02 00:00:28",
  "utc_offset": "-0600"
}
```

Your parser treats the naive timestamp as UTC. Gold attempts to use the row's timezone as the default zone.

### Score interpretation

The README reports 17.9% of the stream under “Local time with an offset”, recovered at 76%, and 4.6% under “Times in other formats”, recovered at 87%. The 38.1% compact timestamp condition was handled at 92%.

This suggests your compact timestamp path is substantially more successful than the broader local-time and alternate-format paths. It would be inaccurate to say your parser cannot handle compact timestamps at all: it does handle the 12-digit form when the offset is present.

### Recommended change

- Normalize timezone metadata before parsing timestamps.
- Parse explicit offsets as authoritative.
- Apply the row-level timezone only when the timestamp itself is naive.
- Distinguish a missing/no-pickup sentinel from an invalid timestamp.
- Normalize all parsed instants to integer microseconds or another consistent numeric unit.
- Format only once, at finalization.

Avoid treating every naive timestamp as UTC unless the source contract explicitly guarantees that it is UTC.

---

## 7. Priority 4 — Cause normalization and outcome mapping

### Your current behavior

`_normalize_cause()` handles numeric values and extracts digits from text. It removes the `Q.850` label before looking for a `cause` number, which avoids the common mistake of reading `850` as the cause.

For example, the `cause=17` portion of `Q.850;cause=17` can be recovered.

However, a named value such as `USER_BUSY` contains no numeric code. Your helper returns `None`, which causes the final outcome to become `failed`.

### Reference behavior

Gold's `_cause()` handles numeric codes, common textual labels, hexadecimal values, and a named-cause map. Examples include:

| Cause text | Numeric cause | Outcome if not connected |
|---|---:|---|
| `USER_BUSY` | 17 | `busy` |
| `NORMAL_CLEARING` | 16 | `missed` |
| `NO_USER_RESPONDING` | 18 | `missed` |
| `NO_ANSWER` | 19 | `missed` |

Both implementations apply the correct high-level precedence once a valid connection is known: a connected call is `completed`, regardless of its release cause.

### Recommended change

Use an explicit, normalized name-to-code map. Normalize punctuation and case before lookup, and parse labelled numeric forms with anchored patterns.

Do not use “first digits anywhere in the string” as the only fallback. It can accidentally extract digits from a protocol label, diagnostic text, or unrelated metadata.

Keep cause interpretation separate from outcome derivation:

```python
if connected_at is not None:
    outcome = "completed"
elif cause == 17:
    outcome = "busy"
elif cause in (16, 18, 19):
    outcome = "missed"
else:
    outcome = "failed"
```

---

## 8. Priority 5 — Multi-part calls, replay safety, and state merging

<badge color="danger">Major architectural gap</badge>

This is the most important difference in the two handlers.

### Your current `_store()`

Your stored tuple is:

```python
(full, release_epoch, caller, callee, connected_at, talk_s, outcome)
```

The update logic is effectively:

- keep a fully parsed record over a salvaged/truncated record;
- when the parse-quality flag is equal, reject a record with an older release time;
- otherwise replace the entire tuple for that `call_id`.

This is a “choose one record” strategy.

### Why that fails for multipart calls

Imagine one call split into two records:

| Part | Connect | Release | Meaning |
|---|---|---|---|
| A | 10:00:00 | 10:15:00 | First 15-minute part |
| B | 10:00:00 | 10:30:00 | Later closing part |

If part B is selected, the result may look correct in this simple example. But consider a later part that omits the original connection time:

| Part | Connect | Release |
|---|---|---|
| A | 10:00:00 | 10:15:00 |
| B | NULL | 10:30:00 |

Your handler replaces part A with part B. The final result loses the pickup time and can incorrectly mark the call as unanswered.

The opposite arrival order also matters. A delayed earlier part must not overwrite a later release, but its earlier connection time may still be the value needed for the final row.

### Reference behavior

Gold stores compact state per `call_id` and merges the fields:

```python
connected = _earlier(old_connected, connected)
released = _later(old_released, released)
```

It also carries forward previously known caller/callee numbers when a later record has no usable number. Cause state is retained only while the call is still unanswered; once a connection is known, the cause no longer controls the outcome.

This is a better model for multipart records because the final call row is reconstructed from multiple source observations.

### Replay and idempotency

A replay is not the same as a new call segment.

For the same exact segment arriving twice:

- a simple min/max merge of timestamps is naturally stable;
- adding durations is not stable and can double-count;
- blindly replacing a whole row can make the result depend on which duplicate arrives last.

Gold's min/max merge is idempotent for the time extrema: replaying the same connect and release does not change those values.

However, a robust implementation should also be explicit about which fields are first-non-null, last-non-null, or selected by event time. The selection rule should be deterministic and documented.

### Recommended state model

Conceptually keep:

```text
call_id ->
    caller             (best valid non-null value)
    callee             (best valid non-null value)
    earliest_connect   (minimum valid pickup instant)
    latest_release     (maximum valid release instant)
    best_no_pickup_cause (only if no connection is known)
    uncertain_time     (if source indicates a connection but time is unusable)
```

Then derive `connected_at`, `talk_s`, and `outcome` once in `finalize()`.

Do not store a precomputed `talk_s` from each segment and add it. For a call split into parts, compute the final elapsed time from the reconciled pickup and release instants, unless the source contract defines a different billing rule.

### One caveat

The README says “the last row for a key is the row scored”. That describes the evaluator's duplicate-key behavior; it does not mean the best implementation should emit one row for every input record. The required output grain is still one row per call ID. Deferring output until `finalize()` is a sound way to meet that requirement.

---

## 9. Priority 6 — The billsec-only condition

The README explicitly describes a legacy source where the record has:

- call start;
- call end / release;
- total duration;
- `billsec`, the seconds from pickup to hangup;
- but no direct pickup timestamp.

The correct reconstruction is:

[
\text{connect\_time} = \text{release\_time} - \text{billsec}
]

Neither checked-in implementation currently extracts a `billsec` field in its call-field selection and uses it to derive the missing pickup time.

- Your `_make_entry()` only reads `connect_time` and `release_time`.
- Gold's `_fields()` returns connection and release fields, but does not include `billsec` in its returned tuple or derive a connection time from it.

The README reports this condition at 6.0% of the stream and only 46% recovered. This is a real remaining opportunity; do not assume copying gold alone will solve it.

### Recommended change

Add a billable-seconds alias family to extraction. When the direct connect timestamp is absent but both release and a valid billsec value are present:

1. parse release into a normalized instant;
2. parse billsec as a non-negative numeric duration;
3. derive connect = release − billsec;
4. validate the derived instant;
5. mark the connection as present and outcome as completed.

Do not derive pickup from total call duration: that duration includes ringing. Also distinguish a true billsec value of zero from a missing or malformed value.

---

## 10. Other source and schema differences

### JSON recovery

Your handler has a useful robustness advantage:

- fast path for a flat canonical record;
- nested JSON-string decoding;
- repair of line breaks inside strings;
- extraction of complete objects from a damaged line;
- salvage of complete fields from a truncated tail;
- preference for a fully parsed record over a salvaged record.

Gold's `_decode()` is simpler: it decodes JSON, optionally decodes one JSON-string wrapper, and expects a dictionary.

Keep your recovery path. It is a genuine capability, provided salvage is conservative. A salvaged field should not be allowed to overwrite a complete record simply because its timestamp appears newer.

### Field alias resolution

Your `_canonicalize()` recursively flattens dictionaries and chooses a deterministic candidate for each canonical field. Gold resolves aliases from a controlled set of wrappers and groups.

The trade-off:

- recursive flattening is flexible;
- controlled extraction is safer when unrelated nested objects contain fields with the same leaf name.

For example, two nested objects may both contain a key named `id`. A generic recursive flatten can create ambiguity about which ID is the call identifier. Prefer known paths and wrapper context for identity-critical fields.

### Call ID preservation

Your handler converts integer IDs to strings and strips surrounding whitespace:

```python
if isinstance(cid, int) and not isinstance(cid, bool):
    cid = str(cid)
cid = cid.strip()
```

Gold requires a string and preserves the original string value after checking that it is not blank.

The README says the identifier is exact and must not be type-converted. For strict contract compliance, preserve the original source value only if it is already a valid string. Do not silently normalize meaningful whitespace or convert numeric IDs unless the task's actual source contract explicitly allows it.

### Strict output schema

Both handlers explicitly construct the six target keys, which is good. Neither copies arbitrary source fields into the output. This prevents `collected_at`, file names, sequence markers, and other mediation metadata from leaking into billing.

Continue to validate:

- exact key set;
- exact types;
- nullability;
- one output row per `call_id`;
- outcome membership in the allowed enum.

---

## 11. Performance and memory design

The task processes one million JSON lines under a 512 MB memory limit and a 10-minute runtime cap.

### Your implementation

Strengths:

- stores only one tuple per call ID rather than retaining every raw line;
- stores a release epoch as an integer for comparison;
- uses a fast path for canonical flat JSON;
- returns an empty list from each `process()` call;
- pops records during `finalize()`, reducing retained state as output rows are built.

Potential costs:

- stores normalized timestamp strings and Python tuples for every unique key;
- recursively flattens nested records when the fast path is unavailable;
- performs character-by-character repair and salvage work on non-canonical lines;
- catches every exception in `process()`, which protects the run but can hide systematic parser failures during local testing.

### Reference implementation

Gold uses compact integer representations:

- phone digits are held as integers;
- timestamps are held as integer microseconds;
- paired values are packed into integers;
- `_utc_text()` is cached;
- selected timezone parsing is cached;
- `finalize()` pops entries and periodically shrinks the dictionary.

This is a deliberate optimization for a high-cardinality stream.

### Recommendation

Correctness should come before micro-optimization. First fix classification, field extraction, phone/time/cause parsing, and state merging. Then profile memory and runtime on the sample or a representative synthetic stream.

A compact state is useful, but do not make the state encoding so opaque that its merge rules become difficult to verify.

For development, count and inspect exceptions instead of silently swallowing all of them. The production handler can remain defensive once the failure modes are understood.

---

## 12. Prioritized implementation roadmap

| Order | Change | Why first | Expected affected columns |
|---:|---|---|---|
| 1 | MOC aliases, direction, wrappers, field aliases | Prevent entire valid calls from being dropped | All six |
| 2 | Call-level merge state | Reconstruct multipart calls and preserve pickup/release | `connected_at`, `talk_s`, `outcome`, parties |
| 3 | Phone parser for SIP/tel, extension, routing, trunk, filler | Largest observed column gap is `callee` | `caller`, `callee` |
| 4 | Named cause mapping | Convert textual release causes to the right outcome | `outcome` |
| 5 | Timezone metadata and alternate timestamp formats | Recover the correct instant, not merely a parseable string | `connected_at`, `talk_s` |
| 6 | `billsec` pickup reconstruction | Addresses an explicitly weak 6% condition | `connected_at`, `talk_s`, `outcome` |
| 7 | Strict call ID preservation and edge validation | Protect exact-key semantics | `call_id` |
| 8 | Performance profiling and compact state | Improve work-per-record after correctness | Runtime / ranking |

Do not implement all changes at once. Add one family, run the condition tests, and compare both row-level output and per-column correctness.

---

## 13. Validation matrix

These tests should be added before changing the production handler. Expected results below follow the README contract.

| Test | Input variation | Expected invariant |
|---|---|---|
| MOC alias | `moCallRecord`, `mobileOriginatedCall` | Valid call is retained |
| Negative record type | `moSMSRecord` | No call row |
| Nested wrapper | `payload.record` with call fields | Correct fields extracted |
| Key order | Same JSON keys in different orders | Identical output |
| 10-digit national | `4155550100` | `+14155550100` |
| SIP URI | `sip:+14155550100@host;user=phone` | Host digits are not included |
| Extension | Number followed by `x204` | Extension excluded |
| Routing number | Number followed by `;rn=...` | Routing number excluded |
| Privacy | `anonymous` | Caller is null |
| Service code | `911` | Phone is null |
| Compact offset time | `261101180028-0600` | UTC is `2026-11-02T00:00:28Z` |
| Naive local time + row offset | Local timestamp and `utc_offset=-0600` | Offset is applied |
| Zero connect sentinel | `connect_time=0` | Not interpreted as Unix epoch pickup |
| Named cause | `USER_BUSY`, no connect | Outcome is `busy` |
| Q.850 cause | `Q.850;cause=17`, no connect | Outcome is `busy` |
| Connected + abnormal cause | Connect present, cause 16 | Outcome remains `completed` |
| Multipart out of order | Later release arrives before earlier pickup segment | Earliest pickup and latest release survive |
| Duplicate replay | Same part arrives twice | No extra output row or added talk time |
| Billsec-only | Release + billsec, no connect | Connect derived as release minus billsec |
| Truncated JSON | Incomplete trailing record | Salvage does not overwrite a complete record |
| Exact schema | Extra source metadata present | Output still has exactly six keys |

### Essential aggregation property tests

For a call with two segments A and B, verify that these input orders produce the same final business row:

- A then B;
- B then A;
- A then A then B;
- B then A then B.

This tests order independence and replay idempotency. If the source defines a meaningful sequence/version rule for conflicting values, include that rule in the merge policy rather than assuming min/max is always correct.

---

## 14. What to preserve from your handler

The correct next step is not to discard your work and copy the reference wholesale.

Keep these parts:

1. **Deferred output:** `process()` returns no rows and `finalize()` emits the reconciled table. This naturally supports one row per key.
2. **One state per call ID:** this is the right memory model for a one-million-line stream.
3. **Fast path:** canonical flat records should avoid the expensive recovery pipeline.
4. **Conservative malformed-line recovery:** complete records should be preferred over salvaged fragments.
5. **Explicit target projection:** construct only the six required output fields.
6. **Defensive parsing:** malformed source values should not terminate the whole stream.

Change the parts that encode incomplete business assumptions: exact-MOC-only classification, narrow phone parsing, limited cause names, timestamp defaults, and whole-record replacement.

---

## 15. Final assessment

Your handler has a sound outer execution structure and useful defensive JSON handling. The main weakness is that the internal business model is still too close to “one input line equals one call record”. Week 11 requires a more complete model: one call can have multiple observations, multiple representations, and repeated delivery.

The highest-value lesson is:

> Normalize each source observation, merge observations by the business key, and only then derive the final business row.

The reference demonstrates that pattern and provides broader parsers. It should be treated as a strong implementation reference, not as a perfect specification: the README conditions for billsec-only pickup and certain phone dial-string cases still need independent implementation and tests.

**Recommended next action:** implement the MOC classifier and per-call merge state first, then expand phone normalization. Those changes address the most structural sources of missed and incorrect rows without sacrificing your existing streaming and recovery design.
