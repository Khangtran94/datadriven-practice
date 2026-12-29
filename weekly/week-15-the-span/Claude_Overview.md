---
week: 15
folder: week-15-the-span
title: The Span
format: python
domain: Observability - distributed tracing spans
difficulty: 5
yoe_problem: 5-7
yoe_you: 4-6 (medium)
yoe_gold: 6-9
confidence_you: medium
score: 0.8747
rank: 4/16
analysis: yes
---

# Week 15: The Span - Problem overview

Python handler · score 0.8747, rank #4 of 16 `[measured]` · analysis: [Claude_Analysis.md](./Claude_Analysis.md)

## 1. The problem in one paragraph

Dozens of services time their work and write one JSON line per span. The reliability team needs **1 clean row per span**: `span_id, trace_id, service, kind, started_at, duration_ms, error`. The hard part: 3 generations of tracing libraries write ids, times, kinds and failures differently.

## 2. Domain and real-world context

Observability. Real trace pipelines meet mixed OpenTelemetry, Jaeger, Zipkin and vendor agents, resent batches and health-check noise.

## 3. Difficulty: 5/5

37 data conditions, 7 output columns, 864,431 expected records `[measured]`.

## 4. Problems the data throws at you

1. **Ids:** base 10, base 64, 0x prefix, split in 2 halves, X-Ray form, whole W3C id.
2. **Time:** text, seconds with a fraction, microseconds, stopwatch durations with no end.
3. **Meaning:** kind as number, word or tag; several failure marks; service names that are dependencies or pods.
4. **Delivery:** resends, early and finished reports, both sides of a call under 1 id.

## 5. Data-engineering concepts to know

| Concept | Here | Search keywords |
|---|---|---|
| Deduplication with ranking | SERVER side, then finished, wins | `upsert precedence` |
| Schema normalisation | many libraries, 1 table | `canonical data model` |
| Bounded state | 1,000,000 lines in 512 MB | `eviction window` |

## 6. Estimated years of experience (YoE) `[inferred]`

| | Range | Confidence | Deciding evidence |
|---|---|---|---|
| Problem | 5-7 | medium | multi-format parsing, streaming state |
| Your code | 4-6 | medium | ranked state (L381-401), id decoding, repair of cut lines |
| Gold code | 6-9 | medium | packed integer state, learned clock units, more shapes |

These describe the level of the problem and the code, not a person.

## 7. Common traps

- Reading a 55-character W3C id as a broken span id.
- Assuming every numeric kind uses the OTLP scale.
- Treating a 4xx on a SERVER as a failure.
- Trusting the printed service name.

## 8. Mindset difference (you vs gold)

Your state handling is sound and the gap is mostly **input shapes**. The next step is one test line per README condition, including the tags that carry the true value.

## 9. Matching interview questions

1. **(mid)** How do you merge 2 reports of one span? *Hint: rank them, do not trust arrival order.*
2. **(senior)** How do you normalise ids from several libraries? *Hint: compare the bytes, not the text.*
3. **(senior)** How do you bound memory while waiting for a late report? *Hint: a window plus a set of finished ids.*

## 10. Learning path

Id encodings → event time and units → precedence rules → bounded streaming state.

- **Exercise 1:** turn an X-Ray id and a W3C id into hex. Check: the same trace id comes out.
- **Exercise 2:** write the early and finished lines of 1 span in both orders. Check: the finished one wins.

## 11. Links

- [Claude_Analysis.md](./Claude_Analysis.md)
- [The Gauntlet - Week 15](https://datadriven.io/community/week-15)
