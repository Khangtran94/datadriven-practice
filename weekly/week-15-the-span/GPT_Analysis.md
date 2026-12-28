# Week 15 — The Span: Submission Analysis

## Result and evidence

The README reports **0.8747**, rank **#4 of 16**, 811,521 recovered records out of 864,431 scored records, and 2,911 unmatched rows (5,822 points). It reports 477 statements and 6.4x median work per record. These are repository-reported results; this review did not rerun the hidden grader.

The user's `handler.py` is 620 lines; the reference `gold_submit.py` is 1,223 lines. The gap is not simply code length. The reference recognizes additional tracing protocols, more identifier/time representations, library-specific semantics, and a more conservative reconciliation lifecycle.

## Impact-ranked findings

| Priority | Finding | Evidence | Likely impact |
|---|---|---|---|
| P0 | W3C traceparent is not decomposed into span and trace IDs | `hex_id()` accepts only 16/32 hex digits after separator removal; a traceparent contains version + 32 + 16 + flags | Directly explains the 0% condition “A whole W3C id as the span id” |
| P0 | .NET ActivityKind numbering is treated as OTLP numbering | `KIND_MAP` maps 1..5 as OTLP; no library field is collected to identify .NET numbering | Directly explains 0% “The kind counted from 0”; shifts SERVER/CLIENT/etc |
| P0 | Finished SERVER records are emitted immediately and permanently closed | `_take()` rank 7 branch adds the ID to `done`; later records are ignored | Conflicts with last-row-wins and retry/late delivery; can lose a later replacement |
| P1 | Stopwatch duration and text time parsing are incomplete | `epoch_ns()`, `text_time_ns()`, `duration_ns()`; README reports 75% for no-end duration and 40% for text times | Largest condition shares; causes missing or incorrect started_at/duration_ms |
| P1 | Split/vendor trace IDs and service identity are not fully resolved | No high/low trace slots; service fallback omits `_dd.base_service` and mesh canonical service | Trace ID and service column errors |
| P1 | Old/nested response-code variants are not uniformly extracted | `_fields()` has a limited nested HTTP flattening path; aliases do not retain all vendor/library context | Error correctness and service-specific variants |
| P1 | Status success does not explicitly override an error tag | `_is_error()` only recognizes positive error marks; status OK continues to inspect `error` tag | False positives where an explicit success mark coexists with a stale/legacy error tag |
| P2 | Eviction can finalize a still-open span | When `waiting` exceeds WINDOW, the first inserted ID is removed without checking `ended` | Long-running spans may be closed before their completion report |
| P2 | The `done` set grows with every finalized key | Every rank-7 or evicted ID is retained; no bounded cleanup | Memory grows with total distinct spans, not only active state |
| P2 | Service/kind/error interpretation is less library-aware than reference | `handler.py` does not capture `library`; reference derives OpenCensus/gRPC traits and annotation semantics | Edge cases across legacy libraries remain unsupported |

## 1. Identifier extraction: W3C traceparent

**Evidence:** `handler.py` lines 88–120 (`hex_id`) strips `0x`, dashes and colons, then accepts only 16 or 32 hex characters (with a narrow short-ID padding case). A W3C traceparent is shaped like:

```text
00-4bf92f3577b34da6a3ce929d0e0e4736-00f067aa0ba902b7-01
```

Removing separators leaves 52 hex characters, not a 16- or 32-character ID. The parser therefore returns `None`, and the record cannot be keyed.

**Reference:** `gold_submit.py` lines 163–300 explicitly handles W3C traceparent and X-Ray forms in `_id_text()` / `_id()`.

**Before — current behavior:**

```python
h = s.lower()
h = h[2:] if h.startswith("0x") else h.replace("-", "").replace(":", "")
if HEX.fullmatch(h) and len(h) in (16, size):
    out = h
else:
    return None
```

**After — targeted correction:**

```python
TRACEPARENT = re.compile(
    r"^[0-9a-fA-F]{2}-([0-9a-fA-F]{32})-([0-9a-fA-F]{16})-[0-9a-fA-F]{2}$"
)

def traceparent_parts(value):
    if not isinstance(value, str):
        return None
    match = TRACEPARENT.fullmatch(value.strip())
    if not match:
        return None
    trace_id, span_id = match.groups()
    return trace_id.lower(), span_id.lower()
```

Apply this before generic ID normalization. When the whole traceparent is supplied in the span-ID field, use its third component as `span_id` and its first component as `trace_id`. Do not feed the whole value to generic hex padding.

**Validation:** valid traceparent; invalid version/flags; all-zero trace or span; uppercase; malformed delimiter count. The output must have 32 and 16 lowercase hex characters respectively.

## 2. Kind numbering: .NET ActivityKind versus OTLP

**Evidence:** `handler.py` lines 10–12 maps `"1"` to INTERNAL, `"2"` to SERVER, and so on. The challenge README says one producer serializes .NET ActivityKind, where INTERNAL=0, SERVER=1, CLIENT=2, PRODUCER=3, CONSUMER=4. The documented OTLP numbering is INTERNAL=1, SERVER=2, CLIENT=3, PRODUCER=4, CONSUMER=5. The same integer cannot be interpreted correctly without source/library context.

**Reference:** `gold_submit.py` captures the library name and derives an OpenCensus / legacy-library trait before calling `_kind()` (lines 1046–1054 and the kind normalization near 964–968).

**Before — current mapping:**

```python
KIND_MAP = {
    "1": "INTERNAL", "2": "SERVER", "3": "CLIENT",
    "4": "PRODUCER", "5": "CONSUMER",
}
```

**After — separate mappings, selected by source metadata:**

```python
OTLP_KIND = {
    1: "INTERNAL", 2: "SERVER", 3: "CLIENT",
    4: "PRODUCER", 5: "CONSUMER",
}
DOTNET_ACTIVITY_KIND = {
    0: "INTERNAL", 1: "SERVER", 2: "CLIENT",
    3: "PRODUCER", 4: "CONSUMER",
}

def normalize_kind(raw, library):
    if isinstance(raw, bool):
        return None
    if isinstance(raw, int):
        if is_dotnet_activity_library(library):
            return DOTNET_ACTIVITY_KIND.get(raw)
        return OTLP_KIND.get(raw)
    return normalize_kind_name(raw)
```

`is_dotnet_activity_library()` must be based on the actual library/source field, not inferred from the integer alone. Add the library field to extraction and preserve it until kind normalization is complete.

**Validation:** for each source family, test every supported numeric value plus 0, 5, negative, null, and an unknown string.

## 3. Reconciliation: rank 7 is not proof that no later report exists

**Evidence:** `handler.py` lines 381–401 ranks SERVER + whole line + ended as 7. It immediately emits that row and adds the key to `done`. Lines 338–340 then ignore every later record for a key in `done`.

The DOC says the last row for a key is the one scored; a later completed report replaces an earlier report; retries can arrive; and both sides of a call can share one span ID. A locally “best so far” report is not necessarily the last report in stream order. The implementation must preserve the contract's final winner until the point at which the stream guarantees it can no longer be replaced.

**Reference:** `gold_submit.py` stores a packed candidate, tracks replacement/retry state, and evicts only ended spans from its FIFO window. See `_store()`, `_fill()`, and `_evict()` (lines 1143–1198).

**Before — current behavior:**

```python
if rank == 7:
    self.waiting.pop(sid, None)
    self.done.add(sid)
    out.append(self._row(sid, state))
    return
```

**After — safer lifecycle principle:**

```python
# Keep the best candidate in state. Do not mark the key final
# merely because this report is complete and from the SERVER side.
old = self.waiting.get(sid)
if old is None or should_replace(new_state, old):
    self.waiting[sid] = merge_missing_fields(new_state, old)

# Emit only when the stream contract / bounded-window policy
# makes a later replacement impossible, or in finalize().
```

The comparison must be explicit and derived from the contract: SERVER wins over CLIENT; a completed report wins over an open report; within equal precedence, the later report replaces the earlier one. A retry of the exact same report must not erase fields already recovered from its counterpart. Do not copy the reference's internal ranking blindly; document the precedence relation and test it.

**Validation:** SERVER completed → later retry; SERVER completed → later richer SERVER report; CLIENT then SERVER; SERVER then CLIENT; open report delivered after completion; exact duplicate; two different completed reports with the same key.

## 4. Stopwatch durations and text timestamps

The README reports 34% of the stream as “A length and no end” with 75% recovered, and “Times as text” with only 40% recovered. These are the largest observed weaknesses by source share.

**Evidence:** `epoch_ns()` (lines 161–225) accepts numeric epoch values and a limited ISO/HTTP-date parser. `duration_ns()` (lines 227–268) supports several explicit units and formats, but generic durations depend on the inferred start unit. The handler does not retain the library identifier, so it cannot reliably apply library-specific time-unit conventions when a source omits an explicit unit.

**Reference:** `gold_submit.py` separates numeric parsing, text timestamp parsing, instant unit detection and duration parsing in `_instant()`, `_text_ns()`, `_unit_ns()` and `_duration()` (lines 302–504); `_times()` combines start/end/stopwatch values and library-specific tick units (1056–1084).

**Before — current combination:**

```python
start, start_unit = epoch_ns(value.get("start"))
end, _ = epoch_ns(value.get("end"))
dur = duration_ns(*fields["duration"][:2], start_unit) if "duration" in fields else None
if end is not None and start is not None:
    dur = end - start if end >= start else None
elif start is None and end is not None and dur is not None:
    start = end - dur
```

**After — normalize all inputs to integer nanoseconds, then derive once:**

```python
start_ns, start_unit = parse_instant(start_raw, library, field_name="start")
end_ns, _ = parse_instant(end_raw, library, field_name="end")
watch_ns = parse_duration(duration_raw, duration_key, start_unit, library)

if start_ns is not None and end_ns is not None:
    elapsed_ns = end_ns - start_ns if end_ns >= start_ns else None
elif start_ns is not None:
    elapsed_ns = watch_ns
elif end_ns is not None and watch_ns is not None:
    start_ns = end_ns - watch_ns
    elapsed_ns = watch_ns
else:
    elapsed_ns = None
```

Do not treat a negative end-start interval as a positive duration. Keep the raw source/library context until unit inference is complete. For a start+duration record, preserve the start even though no end exists.

**Validation:** integer nanoseconds; microseconds; milliseconds; fractional seconds including scientific notation; ISO text with Z and offsets; protobuf-style seconds text; Go duration text; start+duration without end; end+duration without start; invalid/negative duration; end earlier than start.

## 5. Trace IDs split into halves and service-name resolution

**Evidence:** the README reports 79% for “A trace id in 2 halves” and 71% for “A dependency in the name.” The handler has only a single `trace_id` alias and calls `hex_id(value.get("trace_id"), 32)`; it has no high/low trace slots. Service resolution uses the direct service field or `servicename` attribute, then lowercases it. It does not inspect the vendor's `_dd.base_service` or the mesh canonical-service attribute described in the README.

**Reference:** the reference explicitly collects `trace_hi`, `trace_lo`, `@tid`, nested resource service metadata and vendor service attributes (top-level map and `_trace()`, `_nested_service()`).

**Recommended change:** add separate canonical slots for `trace_id`, `trace_hi`, `trace_lo`, and vendor high-half tags. Combine high and low halves only after each is validated to its expected width. For service, apply a documented precedence chain: explicit service name → resource/service.name → vendor base service → mesh canonical service → safe fallback. Do not blindly split a dependency name on hyphens; service names may legitimately contain hyphens.

**Validation:** low half only (left padded); high+low; 128-bit direct ID; vendor tag plus decimal low half; dependency suffix; canonical service attribute; missing/placeholder service.

## 6. Error precedence: explicit success must be respected

**Evidence:** `_is_error()` (lines 490–508) returns true for selected error status values, then checks the legacy `error` attribute. It does not return false immediately for an explicit OK status. Thus a record with an explicit success status and a stale `error=true` tag can be classified as failed.

**Reference:** `_error()` uses `_status_mark()` to distinguish failed, explicitly fine, and hidden HTTP status; an explicit status decision is considered before fallback flags.

**Recommended change:** normalize HTTP status first and apply the task rule; if no HTTP status exists, parse the library status into three states (failed / explicitly successful / unspecified). Only consult legacy flags when the status is unspecified. Keep the special 4xx rule: fail CLIENT, not SERVER.

**Validation:** HTTP 404 CLIENT=true; HTTP 404 SERVER=false; HTTP 503 both=true; explicit OK plus error tag=false; explicit ERROR without HTTP=true; unset status plus error=true; unset status plus error=false.

## 7. Bounded state and eviction

**Evidence:** `waiting` is bounded by `WINDOW`, but when it exceeds the limit the code evicts the first inserted item without checking whether its duration is known. It also adds every evicted/emitted key to `done` and never removes it. The first behavior can discard a still-open span before its completion arrives; the second makes the deduplication set grow with total unique keys.

**Reference:** `_evict()` checks the ended bit before emitting; open spans remain held. The reference also separates its FIFO bookkeeping from held rows. This is a useful design reference, not proof that its exact state strategy is the only valid one.

**Recommended change:** define the maximum number/age of open spans separately from completed candidates. Evict only when the contract permits finalization; if the stream has no bounded lateness guarantee, no finite eviction policy can guarantee correct last-row-wins for arbitrary late duplicates. Make this trade-off explicit. Avoid retaining every historical key forever unless memory measurements prove it fits. Any bounded tombstone strategy must still preserve duplicate suppression for the required replay horizon.

**Validation:** more than WINDOW active spans; an open span older than many completed spans; completion after the threshold; duplicate after eviction; 1M distinct keys; high-cardinality service names.

## Other review notes

- **Old HTTP attribute name:** preserve both `http.status_code` and `http.response.status_code`; add source-key fixtures to prove nested and flat forms converge.
- **Code as text:** string response codes must be parsed without treating arbitrary text prefixes as numeric status.
- **Kind as a tag / kind as a word:** normalize enum names and vendor tag names separately from integer mappings.
- **Service namespace:** `tax.shop` is not necessarily a different service from `tax`; use the canonical mesh attribute as the identity source.
- **Health checks:** current exclusions are heuristic. Keep them narrow and test that ordinary routes containing “health” as a substring are not dropped.
- **Output formatting:** preserve the exact seven target keys, nullability, lowercase fixed-width IDs, UTC whole-second truncation, three-decimal duration string and boolean error.

## Contract-derived validation checklist

- [ ] Every sample input yields exactly the ten documented rows.
- [ ] Every output dict has exactly seven target keys and correct Python types.
- [ ] Each non-null ID has the required lowercase fixed width.
- [ ] W3C traceparent, X-Ray, decimal, bytes, base64, split-half and leading-zero ID fixtures pass.
- [ ] Every documented kind representation maps correctly, including .NET numeric enums.
- [ ] ISO, epoch, scientific notation, duration text, ns/us/ms and offset timestamps normalize to UTC.
- [ ] Start+duration without end produces the correct duration and start.
- [ ] Same-key retries, open/complete updates, SERVER/CLIENT conflicts and late records obey winner semantics.
- [ ] HTTP 4xx/5xx and explicit status/error flags obey precedence.
- [ ] Health checks are excluded; logs and metrics do not become spans.
- [ ] More than WINDOW records do not silently discard a still-open span.
- [ ] One-million-record test remains within 512 MB and 10 minutes.

## Execution status

This is a static code review against the repository README, DOC, submitted handler and reference solution. No local Python runtime test, one-million-row benchmark, memory profile, or hidden-data rerun was performed during this review. The checklist above is recommended validation, not a claim of executed tests.
