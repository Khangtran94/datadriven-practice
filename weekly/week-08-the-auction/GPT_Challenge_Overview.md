# Week 8 — The Auction: Challenge Overview

> Conceptual guide only. Execution results and evaluator diagnosis belong in `GPT_Analysis.md`.

## 1. Problem and output grain

Build `ad_impressions`: exactly one row per eligible ad serve (impression) from 2026-10-09 through 2026-11-07. Raw `ad_events` contains serve, click, and fraud-verdict events; `accounts` is a nightly snapshot of open advertisers. The target carries impression ID, canonical 10-digit customer ID, UTC serve instant, advertiser-local serve date, canonical slot, a click indicator, and billed currency micros. Billing month close is 2026-10-31.

An impression is the entity; clicks and fraud verdicts are related facts. A click can set `clicked=1` while contributing zero billed amount. At most two eligible priced clicks are billed, and the applicable fraud decision is the latest decision reached before the advertiser's local month close.

## 2. Domain context

Search advertising and CPC billing require understanding impressions, click-throughs, invalid traffic (IVT), advertiser accounts, account currencies, IANA time zones, daylight-saving transitions, and month-close credits. Event time is when the business event occurred; `_loaded_at` is when the copy job landed it. They are not interchangeable.

## 3. Challenge type and difficulty

**SQL/DAG**, confirmed by README's DAG execution contract and the presence of `dag.sql` / `gold_submit.sql`.

**Difficulty: 5/5 (advanced).** Conceptual complexity is high because event reconstruction, temporal account dimensions, click billing and fraud review interact. Edge-case density is high: several event vocabularies and clocks, URL-encoded IDs, account changes, DST, delayed files and revised verdicts. Correctness is financially material. Performance/operations matter because raw event retention is only three nights, accounts are latest-snapshot-only, and the documented schedule has whole-run resource limits.

## 4. Main traps in the README

- Base64 impression IDs may have padding; click links may use Base64URL or percent encoding.
- Serve, click and verdict writers use different event names.
- Timestamps arrive as microseconds, milliseconds, ISO strings, or local timestamps with offsets.
- Clicks can arrive after midnight or before their serve's file; headline and sitelink clicks both count.
- A zero-priced repeat is still a click but is not revenue; the third click is outside the two-click billing cap.
- Fraud verdicts can be revised or resent out of order. Only the latest verdict reached before account-local close governs the closed month; later invalidations become next-month credits.
- Account IDs can contain dashes or lose leading zeros. Accounts can open, close, or move time zones; historical ads need the zone valid at serve time.
- Account snapshots may be missing on a run; event files can arrive late from a data center.
- Duplicate transfers and whole-day reloads require idempotent history.
- Legacy click prices may be decimal currency (e.g. 0.85) or whole yen units rather than micros.
- Partner inventory and adtest previews are excluded; legacy slot labels need mapping to the allowed slot enum.

## 5. User SQL vs reference

The submitted `dag.sql` stages event/account normalization, durable histories, then an incremental impression merge. It has explicit merge keys, NULL cleanup, common event aliases, three numeric epoch precisions, account ID normalization, account validity intervals, and window-based serve/click selection.

The reference `gold_submit.sql` separates normalization from histories/output and visibly covers more timestamp and event variants, more slot aliases, selected URL encodings, currency-decorated click prices, partner/adtest filters, account-local time-zone transitions, and per-click verdict selection before month close.

The most consequential design distinction is verdict grain: the submission's final logic derives an impression-level invalid flag from the latest event time across event types, while the reference associates verdicts with individual clicks and applies a local close cutoff. Incremental output also requires a reliable dirty-impression strategy when late events or account changes affect old rows.

Do not treat the reference as infallible. Its Base64URL normalization should be tested for actual alphabet translation, and embedded time-zone transition logic needs coverage tests. Confirm how zero-priced repeats interact with the two-click cap; the prose does not completely settle whether they consume a position.

## 6. Concepts to study

1. Event sourcing and state reconstruction — derive impression/click state from immutable event history.
2. Grain and join cardinality — prevent click/verdict joins from multiplying billing.
3. Canonical identifiers — normalize Base64 padding, URL encoding and account IDs while retaining raw values.
4. Timestamp parsing — convert mixed epoch/text formats into comparable instants.
5. Late-arriving data and watermarks — preserve events beyond raw retention and revisit old impressions.
6. Incremental merge/idempotency — stable keys and deterministic replay.
7. Temporal/SCD joins — select account currency and time zone valid at serve time.
8. Window functions — rank clicks and verdict revisions deterministically.
9. DST and local month close — derive account-specific close instants, not one global UTC cutoff.
10. Financial arithmetic — parse currency units into integer micros without floating-point billing errors.

## 7. Production design angles

A sensible logical model is raw landing → normalized event history → account snapshot history → impression billing mart. Preserve raw payload, event time, load time, canonical keys, and parse status. Late clicks, verdict revisions, and account-zone changes should mark affected impressions dirty for recomputation.

Useful observability includes unknown event names, parse failures, unmatched click IDs, duplicate event keys, event-to-load lag, missing account snapshots, unknown zones, unpriced clicks, late verdicts, output key uniqueness and join expansion. Typical failure modes are retention gaps, late files skipped by a watermark, stale verdict wins, DST misclassification, duplicate charges, and incremental output that never revisits old impressions.

## 8. Recommended validation checklist (not executed)

- [ ] Standard Base64, padded Base64 and URL-encoded forms resolve to the same impression.
- [ ] Microsecond, millisecond, ISO and offset timestamps order as the same instant.
- [ ] A click arriving after its serve still attaches correctly.
- [ ] `clicked` remains true for a fraud-invalid click while its billed contribution is zero.
- [ ] First two qualifying priced clicks are billed; third is excluded.
- [ ] A late older verdict cannot replace a newer business-time verdict.
- [ ] Post-close verdicts do not rewrite the closed month.
- [ ] Account zone changes apply only from their effective snapshot; test DST and local midnight.
- [ ] Replayed files do not duplicate events; late data is still ingested.
- [ ] Partner and adtest impressions are excluded; legacy slots map correctly.
- [ ] Output has one row per impression and billed micros reconcile at click grain.

## 9. Evidence and uncertainty

README states the business rules, source retention, output fields, event variants, account changes, and month-close behavior. `dag.sql` visibly defines event/account version tasks, histories and incremental output. `gold_submit.sql` visibly includes broader parsing, temporal account logic and click-level verdict processing. Interpretations about click-cap treatment for zero-priced repeats and exact tie-breaks require explicit confirmation. The reference's implementation details are not automatically mandatory. No tests or benchmarks are claimed here.

## 10. Heuristic experience-equivalent estimate

These are heuristic skill-equivalence ranges, **not the actual author's employment history or a reliable hiring-level verdict**:

| Scope | Range | Basis |
|---|---:|---|
| README problem | 4–6 years | Multi-writer events, temporal dimensions, late data, fraud/billing semantics, DST and replay-safe history. |
| Submitted `dag.sql` | 2–4 years | Staged DAG, incremental histories, canonicalization, window logic and temporal account intervals; narrower coverage of several documented cases. |
| Reference `gold_submit.sql` | 4–6 years | Broader parsers, per-click verdict logic, time-zone transitions and billing filters; still needs independent validation. |

The rubric weighs modeling, temporal correctness, edge-case coverage, idempotency, deterministic ordering, financial semantics and maintainability—not line count. Challenge difficulty, demonstrated skill breadth and actual employment years are different things.
