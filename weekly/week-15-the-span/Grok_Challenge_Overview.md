# Week 15 – The Span: Challenge Overview

**One-sentence verdict:** A demanding 3–5 year data-engineering problem in distributed-tracing log normalization: turn a heterogeneous stream of JSON span reports (OpenTelemetry, Jaeger/OpenTracing, Zipkin, .NET Activity, cloud-agent formats) into one clean row per span_id.

## Domain & context

An online store runs dozens of microservices. Each service (and its sidecars/agents) emits a span for every unit of work as a JSON line into a shared log. After an outage the reliability team needs a single, consistent table so they can measure per-service latency and error rates. The raw stream mixes three generations of tracing libraries and several vendor agents; field names, ID encodings, time units, kind enums, status flags and even the presence of start vs end timestamps all vary. The pipeline must emit exactly one row per span_id, preferring the server-side finished report when both sides of a call appear, and must correctly classify errors from HTTP status codes rather than library-specific flags.

## Core data-engineering problems

1. **Multi-format ID normalization** — span and trace IDs arrive as hex (with or without 0x, dashes, leading zeros), decimal integers, base64, byte lists, W3C traceparent strings, X-Ray 1-epoch-hex forms, and split high/low halves.
2. **Time unit and representation diversity** — timestamps and durations appear as nanoseconds, microseconds, milliseconds, seconds (integer or floating-point / scientific notation), ISO-8601 text, or [seconds, nanos] pairs; some spans supply only a duration with no end time.
3. **Kind and status mapping across conventions** — protocol kinds are numbered from 1 while .NET ActivityKind starts at 0; status may be a numeric code, a word (ERROR / STATUS_CODE_ERROR), an error tag, or an agent-level flag; HTTP 4xx must not be counted as service errors on the server side.
4. **Service name resolution** — the useful name may live in service, localEndpoint.serviceName, resource attributes, _dd.base_service, istio.canonical_service, or k8s.deployment.name while the span name itself is a dependency or a pod hostname.
5. **Open vs closed and duplicate reports** — the same span_id can appear as an early “still open” record and a later finished one (or vice-versa), and exporters may resend batches; ranking must prefer SERVER + ended over CLIENT or still-running.
6. **Nested and aliased attributes** — HTTP status may be two levels down (http.response.status), older attribute names (http.status_code) coexist with new ones, and collector bookkeeping fields must be ignored.
7. **Partial / truncated lines and batch wrapping** — lines can be cut mid-object, JSON can be double-encoded, and OTLP resourceSpans/scopeSpans wrappers must be flattened while preserving resource attributes.

## Concepts you must master

| Concept | Why it appears |
|---|---|
| Robust JSON parsing + streaming state | Partial lines, double-encoded payloads, OTLP batches |
| ID decoding (hex / decimal / base64 / structured) | Every library prints 8- or 16-byte IDs differently |
| Time arithmetic and unit inference | Start, end, duration in ns/µs/ms/s or text |
| Ranking / preference logic for duplicates | Server side + finished report wins; open spans wait |
| Attribute path traversal & alias tables | Status, kind, service live under many keys and nestings |
| Memory-bounded window / eviction | Millions of spans; only keep open or recent ones |
| HTTP semantics vs library flags | 4xx is caller error; 5xx or agent error flags are service failures |

## Difficulty & experience estimate

| Artifact | Level | Estimated YoE | Short rationale |
|---|---|---|---|
| Problem statement (README) | Hard | 2–3 years | Many intentional format variations; requires domain knowledge of tracing conventions |
| Your submission (handler.py) | Medium-Hard | 2–3 years | Solid scaffolding, good coverage of common cases, misses several high-volume edge formats |
| Reference solution (gold_submit.py) | Hard | 3–5 years | Packed integer state, exhaustive ID/time tables, ranking + FIFO eviction, defensive parsing |

## Skill map

- **Primary:** streaming stateful aggregation, multi-format parsing (IDs + timestamps), ranking / deduplication
- **Secondary:** nested JSON attribute extraction, unit conversion arithmetic, bounded-memory windows
- **Can defer:** full OTLP protobuf decoding, distributed trace reconstruction beyond span_id

## Learning path

1. Catalogue every ID encoding mentioned in the README “Why these happen” section and write a pure function that turns each into a fixed-width hex string.
2. Build a time normalizer that accepts integer, float, scientific, ISO text and [sec, ns] pairs and returns nanoseconds plus the inferred unit; test it against the duration-only and text-timestamp conditions.
3. Implement the span ranking rule (SERVER > CLIENT, ended > open, complete line > partial) as an explicit integer rank and a small state machine that keeps only the current winner until finalize or window eviction.

## How this pairs with Grok_Analysis.md

Grok_Analysis.md walks through the concrete bugs in handler.py (W3C Activity.Id treated as span_id, .NET kind offset, duration-unit inference, text timestamps, split trace IDs) with before/after snippets, example inputs and the exact recovery impact of each fix. This overview supplies the domain map and the conceptual checklist so the code changes have context.
