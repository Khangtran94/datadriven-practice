# Week 15 – The Span: handler.py vs gold_submit.py

**Score:** 0.8747 · Rank #4 of 16 (top 25%) · Recovered 811 521 / 864 431 · +60 points  
2 911 rows matched no record (cost 5 822 points).

## Impact ranking

| Rank | Issue | Approx. impact | Why it loses points |
|---|---|---|---|
| 1 | Whole W3C Activity.Id used as span_id | 5.5 % of stream at 0 % | .NET dumps the full `version-trace-span-flags` string where a 16-hex span id belongs |
| 2 | Kind enum counted from 0 (.NET ActivityKind) | 5.5 % at 0 % | Internal/Server/Client numbers are shifted by one vs the protocol |
| 3 | Length-and-no-end duration unit inference | 34 % at only 75 % | Stopwatch libraries supply start + duration (µs or ns) with no end timestamp |
| 4 | Times as text / scientific notation | 9.3 % at 40 % | ISO-8601 and `1.765…E9` floating-point seconds |
| 5 | Trace-id composition (2 halves, X-Ray 3-part) | ~17 % at ~80 % | Vendor agents split or reformat the 128-bit trace id |
| 6 | HTTP status two levels down / older attribute name | ~13 % at ~70–85 % | `http.response.status` and `http.status_code` vs current name |

## 1. Whole W3C id treated as the span id

**Your current code (before)** — `hex_id` strips dashes but still expects a pure hex string of length 16 or 32:

```python
h = s.lower()
h = h[2:] if h.startswith("0x") else h.replace("-", "").replace(":", "")
if HEX.fullmatch(h) and len(h) in (16, size):
    out = h
```

When the field contains a full W3C string such as `00-4bf92f3577b34da6a3ce929d0e0e4736-00f067aa0ba902b7-01` the cleaned length is far larger than 16, so the function returns `None` and the span is dropped.

**Proposed change (after)** — extract the third dash-separated component when the string matches the traceparent pattern:

```python
TRACEPARENT = re.compile(r"[0-9a-f]{2}-([0-9a-f]{32})-([0-9a-f]{16})-[0-9a-f]{2}", re.I)

def hex_id(v, size):
    ...
    m = TRACEPARENT.fullmatch(s)
    if m:
        candidate = m.group(2 if size == 16 else 1)
        if HEX.fullmatch(candidate):
            return candidate.zfill(size)
    # existing hex / decimal / base64 logic follows
```

**Explanation**  
.NET `Activity.Id` is the whole W3C traceparent, not the 8-byte span id. The span id is always the third hyphen-separated group. Gold recognises both the full traceparent and the X-Ray `1-epoch-hex` form.

**Example input**  
```json
{"spanId":"00-4bf92f3577b34da6a3ce929d0e0e4736-00f067aa0ba902b7-01","startTime":...}
```

**Your behavior** — `hex_id` returns `None` → span discarded.  
**Gold behavior** — extracts `00f067aa0ba902b7`, pads to 16 hex digits, continues processing.  
**Why it matters** — 5.5 % of the stream recovers 0 % today.  
**What to change** — add the traceparent (and X-Ray) recogniser before the generic hex path.

## 2. Kind counted from 0

**Your current code (before)** — `KIND_MAP` maps protocol numbers starting at 1:

```python
KIND_MAP = {"1": "INTERNAL", "2": "SERVER", "3": "CLIENT", ...}
```

A .NET dump that serialises `ActivityKind.Server` as the integer 1 is therefore classified as INTERNAL.

**Proposed change (after)** — detect the off-by-one convention (or simply shift when the raw value is an integer in 0–4):

```python
if isinstance(kind_raw, int) or (isinstance(kind_raw, str) and kind_raw.isdigit()):
    n = int(kind_raw)
    if 0 <= n <= 4:          # .NET ActivityKind
        kind = ("INTERNAL", "SERVER", "CLIENT", "PRODUCER", "CONSUMER")[n]
    else:
        kind = KIND_MAP.get(str(n))
else:
    # existing string normalisation
```

**Explanation**  
The OTEL protocol numbers kinds from 1 (0 = unspecified). .NET’s own enum starts at 0. A JSON serializer that emits the raw enum integer therefore produces values that are one lower than the documented scale.

**Example input**  
```json
{"kind": 1, "spanId": "…"}   // .NET Server
```

**Your behavior** — mapped to INTERNAL.  
**Gold behavior** — recognised as SERVER (the highest-priority side).  
**Why it matters** — 5.5 % of spans recover 0 %; ranking also prefers SERVER, so the wrong kind can cause the wrong report to be kept.  
**What to change** — add the 0-based mapping when the value is a small integer.

## 3. Length and no end (duration unit inference)

**Your current code (before)** — duration unit is taken from the key name or falls back to the start-unit:

```python
def duration_ns(key, v, start_unit):
    ...
    else:
        unit = start_unit or 10 ** 6
    return int(v * unit)
```

When a library records start in microseconds and duration in the same unit, but the start key does not advertise the unit, the fallback can be wrong.

**Proposed change (after)** — keep the unit that was inferred for the start timestamp and apply it to a bare duration when no unit-bearing key is present; also accept a pure number that is consistent with the start’s magnitude.

```python
# after computing start, start_unit
if "duration" in fields and dur is None:
    dur = duration_ns(fields["duration"][0], fields["duration"][1], start_unit)
# inside duration_ns, when no suffix matches:
if start_unit:
    unit = start_unit
```

**Explanation**  
Several libraries never emit an end timestamp; they keep a stopwatch (start + duration) in a single unit. The unit is the same one used for the start stamp of that library. Gold stores the inferred unit with the start and re-uses it.

**Example input**  
```json
{"startTime": 1710000000000000, "duration": 12500}  // µs
```

**Your behavior** — may treat duration as milliseconds or nanoseconds → wrong `duration_ms`.  
**Gold behavior** — re-uses the microsecond unit inferred from the start magnitude.  
**Why it matters** — 34 % of the stream is only 75 % recovered.  
**What to change** — propagate the start unit into duration calculation when the duration key itself carries no unit.

## 4. Times as text and scientific notation

**Your current code (before)** — `epoch_ns` and `text_time_ns` handle ISO and a few other formats, but scientific-notation floats and certain fractional-second strings can fall through.

**Proposed change (after)** — ensure `Decimal` parsing and the scientific-notation regex are applied before the integer-magnitude tests, and that the ISO regex captures the fraction correctly for later nanosecond assembly.

**Explanation**  
Cloud agents and protobuf JSON printers emit timestamps as floating-point seconds (sometimes in scientific notation) or as ISO-8601 text with variable fraction digits. A reader that only looks for integer epoch values drops them.

**Example input**  
```json
{"startTime": "1.765807200123E9"}
```

**Your behavior** — often returns `None` for the start.  
**Gold behavior** — parses the Decimal, multiplies by 10⁹, yields a valid nanosecond timestamp.  
**Why it matters** — 9.3 % of the stream recovers only 40 %.  
**What to change** — strengthen the number/ISO path so scientific notation and variable-fraction ISO both produce nanoseconds.

## Recommended pattern

Keep the existing Handler skeleton (process returns rows as soon as a final SERVER report arrives; finalize drains the waiting map). Store the current winner as a compact tuple or packed integer, maintain a FIFO of ended span ids, and evict only finished spans once the window is exceeded. Prefer the gold approach of a single packed integer per span plus small interned tables for service names and start-second strings; that keeps memory predictable while still allowing the ranking and fill-from-other-side logic.
