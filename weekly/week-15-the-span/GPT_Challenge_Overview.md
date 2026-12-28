# Week 15 — The Span: Challenge Deep Dive

## Challenge profile

- **Type:** Python streaming / semi-structured event normalization
- **Domain:** Distributed tracing and service reliability
- **Source:** One shared JSONL stream, one independently landed JSON object per line
- **Documented input scale:** 1,000,000 lines
- **Target grain:** Exactly one output row per logical `span_id`
- **Runtime contract:** Python 3.12, standard library only, no network/files
- **Limits:** 512 MB memory, 10 minutes
- **Lifecycle:** `process(raw)` once per line, then `finalize()`
- **Target fields:** `span_id`, `trace_id`, `service`, `kind`, `started_at`, `duration_ms`, `error`

The task is not simply JSON parsing. It is a streaming canonicalization problem in which records from several tracing generations and vendors describe the same logical span using different field names, encodings, units, and partial reports.

## Observed submission result

The repository README records score **0.8747**, rank **#4 of 16**, and 811,521 recovered records out of 864,431 scored records. It reports 2,911 unmatched rows costing 5,822 points. The weakest documented conditions are:

| Condition | Share | Recovered | Assessment |
|---|---:|---:|---|
| A length and no end | 34.0% | 75% | Needs work |
| Times as text | 9.3% | 40% | Needs work |
| A whole W3C id as the span id | 5.5% | 0% | Needs work |
| The kind counted from 0 | 5.5% | 0% | Needs work |
| The older name for a code | 7.5% | 65% | Needs work |
| Ids in base 10 | 6.5% | 79% | Needs work |
| A trace id in 2 halves | 6.5% | 79% | Needs work |
| The code 2 levels down | 5.3% | 84% | Needs work |
| A dependency in the name | 2.8% | 71% | Needs work |
| Sent while still open | 5.5% | 85% | Needs work |

These percentages are the README's reported condition metrics, not independently reproduced measurements.

## Data contract and target semantics

The canonical output has exactly seven fields:

| Field | Contract |
|---|---|
| `span_id` | Required, 16 lowercase hexadecimal characters; one row per key |
| `trace_id` | Nullable, 32 lowercase hexadecimal characters; left-pad 64-bit IDs |
| `service` | Nullable name of the service that performed the work |
| `kind` | Nullable enum: SERVER, CLIENT, INTERNAL, PRODUCER, CONSUMER |
| `started_at` | Nullable UTC ISO-8601 timestamp, whole seconds, truncate rather than round |
| `duration_ms` | Nullable numeric string with exactly three decimal places |
| `error` | Required boolean; HTTP status takes precedence, then library failure mark |

Important semantic rules:

1. Exactly one row per `span_id`; the last row for a key is the scored row.
2. A later completed report replaces an earlier report.
3. When both sides use one span ID, retain the SERVER side.
4. Health checks are excluded.
5. Some sources provide start plus duration and never provide an end timestamp.
6. A 4xx fails on CLIENT spans, but not on SERVER spans; 5xx fails.
7. A missing kind means INTERNAL; an unsupported kind is null.
8. Collector receive time, batch number, and sampling fields are transport metadata, not target columns.

## Architecture to reason about

```text
JSONL line
  -> framing / decoding / envelope traversal
  -> field and attribute extraction
  -> canonical span ID and trace ID
  -> time and duration normalization
  -> service / kind / error interpretation
  -> same-span reconciliation (SERVER preference, completed report, last report)
  -> bounded streaming state
  -> process emissions + finalize remainder
```

The most important design distinction is between **record parsing** and **logical-span reconciliation**. A valid input line may be an envelope, a partial report, a retry, a client-side half, a server-side half, a log, or a metric. It must not automatically become an output row.

## Main challenge families

### 1. Parsing and schema discovery

The stream contains JSON key-order changes, nested OTLP envelopes, attribute bags, collector wrappers, alternate key names, old and new HTTP attribute names, and non-span records sharing the same transport. Parsing must be order-independent and must distinguish a span from a log or metric that happens to carry identifiers.

### 2. Identifier representation

Span and trace IDs may be hexadecimal strings, uppercase, prefixed with `0x`, missing leading zeroes, decimal integers/strings, byte arrays, or base64. Some formats embed the trace and span IDs inside a W3C traceparent or X-Ray ID. Other vendors split the trace ID into high and low halves. These are representation problems (DSR-03), not real-world entity resolution (BDT-02).

### 3. Time representation and duration reconstruction

Sources may report nanoseconds, microseconds, milliseconds, fractional epoch seconds, ISO-8601 text, and duration strings. A stopwatch-style report may have start plus duration but no end. A start and end can also disagree because wall clocks move; the contract explicitly says a negative elapsed interval does not produce a valid duration. Keep timestamp parsing/unit conversion (DSR-04) separate from the business decision to use a duration fallback.

### 4. Domain interpretation

Kind values can be OTLP integers, enum names, language enum names, or vendor tags. The .NET ActivityKind numbering differs from OTLP numbering. HTTP status may be stored under either the old or new attribute key, or nested under an HTTP response object. Vendor-specific service names and error marks require semantic interpretation, not only key renaming.

### 5. Stateful reconciliation and streaming correctness

The same span can arrive more than once, be retried, be reported while open and later completed, or appear as both CLIENT and SERVER records. The implementation must preserve the required winner and merge missing fields without accidentally finalizing too early. State must be bounded without losing open spans that may still receive a completion report.

## Prioritized learning plan

1. **Identifier formats (DSR-03):** implement table-driven tests for W3C traceparent, X-Ray, high/low trace IDs, decimal IDs, bytes, base64 and leading-zero cases.
2. **Time parsing (DSR-04):** test ISO timestamps, scientific-notation epoch seconds, duration strings, microsecond epochs, timezone offsets, and start+duration without end.
3. **Kind/status semantics (BDT-01):** separate OTLP kind mapping from .NET ActivityKind mapping; test old/new HTTP status keys, nested response status, client/server 4xx semantics and vendor flags.
4. **Service resolution (BDT-02 / BDT-01):** resolve vendor base-service and mesh canonical-service attributes before falling back to dependency or namespace-qualified names.
5. **Span identity and deduplication (DPI-01):** define an explicit precedence relation for same-key reports; test retries, later completed reports and SERVER-vs-CLIENT conflicts.
6. **Replay/order (DPI-03):** test a late open report after a completed report, and ensure eviction does not permanently close a key before its final report can arrive.
7. **Scale testing:** benchmark a million-line synthetic stream and measure retained state, not just per-record parsing time.

## Suggested test matrix

- Same JSON object with every possible key order.
- A record nested in each supported envelope depth.
- A log/metric carrying a span-like ID but no span semantics.
- Same span ID: open then completed; completed then retry; CLIENT then SERVER; SERVER then CLIENT.
- Same trace ID represented in hex, decimal, bytes and split halves.
- Start+duration with no end; end+duration with no start; end earlier than start.
- HTTP 404 on CLIENT and SERVER; HTTP 503 on either side; no HTTP code with status/error tags.
- Health-check route and probe user-agent; ordinary route containing the word "health" as a substring.
- One million records with high key cardinality and long-running spans.

## Submission review notes

See [GPT_Analysis.md](./GPT_Analysis.md) for the code-level comparison with the reference implementation, evidence-ranked findings, concrete fixes and validation checklist.

## Sources

- [Week 15 README](./README.md)
- [Week 15 documentation](./Week_15_DOC.md)
- [Reference implementation](./gold_submit.py)
- [User submission](./handler.py)
