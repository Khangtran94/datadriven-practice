# Week 13 — The Timecard: Challenge Overview

> A conceptual learning guide. Measured submission results and code-specific diagnosis belong in [GPT_Analysis.md](./GPT_Analysis.md), not here. The official source contract is [Week_13_DOC.md](./Week_13_DOC.md); the challenge brief is [README.md](./README.md).

## 1. Problem statement and output grain

A warehouse operator needs a weekly payroll timecard for every hourly employee. Build **one row per `employee_id` + `week_start`** for the four Sunday-starting weeks from **2026-11-15 through 2026-12-12**. Each row reports:

- `days_worked`: distinct days on which a shift with paid time starts.
- `hours_worked`: paid time between valid IN and closing OUT events, rounded to two decimals.
- `overtime_hours`: weekly paid hours above 40.
- `unpaired_punches`: remaining IN/OUT events without a partner after manager corrections.
- `hourly_rate`: the rate effective on the first day of the week.

The target table is `timecards`; its key is (`employee_id`, `week_start`). Only hourly staff receive rows. A week runs Sunday through Saturday, all times are UTC, and an overnight shift belongs wholly to the day and week on which it starts.

## 2. Source systems and retention

Three nightly source tables feed the pipeline:

| Source | Grain and meaning | Retention | Full rows | Sample rows |
|---|---|---:|---:|---:|
| `punches` | One physical badge swipe from a time clock | Last 3 nights | 36,657 | 17 |
| `timecard_edits` | One manager ADD or DELETE correction | Last 3 nights | 960 | 1 |
| `staff` | Nightly HR snapshot of employee, badge and pay rate | Latest snapshot only | 12,400 | 28 |

The two event sources are rolling files copied the next morning; the source window is only three nights. A late copy, an offline clock, or a manager correction can arrive after the original event day. The history layer must therefore retain information beyond the raw source's short retention. The HR table is not an event log: only the newest snapshot remains, so historical badge ownership and rates must be preserved before the next snapshot replaces it.

### Source schemas

**`punches`**

| Column | Type | Meaning |
|---|---|---|
| `punch_id` | TEXT | Stable clock identifier for the swipe |
| `clock_id` | TEXT | Physical time clock |
| `badge` | TEXT | Badge value as returned by the reader |
| `direction` | TEXT | IN, OUT, MEAL or BREAK |
| `punched_at` | TEXT | Swipe time in UTC |
| `_batch_id` | TEXT | Source file day |
| `_loaded_at` | TEXT | Landing time in UTC |

**`timecard_edits`**

| Column | Type | Meaning |
|---|---|---|
| `edit_id` | TEXT | Stable edit identifier |
| `employee_id` | TEXT | Employee whose timecard was corrected |
| `action` | TEXT | ADD or DELETE |
| `direction` | TEXT | IN or OUT |
| `punch_time` | TEXT | Business time of the corrected punch, UTC |
| `entered_at` | TEXT | When the manager entered the edit, UTC |
| `_batch_id` | TEXT | Source file day |
| `_loaded_at` | TEXT | Landing time in UTC |

**`staff`**

| Column | Type | Meaning |
|---|---|---|
| `employee_id` | TEXT | HR employee key (normally E + six digits) |
| `badge` | TEXT | Badge currently held |
| `pay_type` | TEXT | HOURLY or SALARIED |
| `hourly_rate` | TEXT | Dollars per hour; empty for salaried |
| `rate_from` | TEXT | Effective date of the rate |
| `_loaded_at` | TEXT | Snapshot time in UTC |

## 3. Business rules that define correctness

1. **Sequential pairing:** an OUT closes the immediately preceding unmatched IN. Do not pair events by row number alone; an unmatched punch changes the sequence.
2. **Unpaid meal, paid rest:** a meal break reduces paid time; a rest break does not. Newer clocks can emit MEAL and BREAK directions. MEAL markers must be interpreted as the meal's close and reopen events; BREAK markers must not subtract paid time.
3. **Manager corrections:** ADD behaves like a physical punch. DELETE removes the corresponding physical punch from the event stream. Corrections can arrive days after the original swipe.
4. **Badge identity is temporal:** HR can reissue a returned badge. Attribute a swipe to the employee who held that badge at the swipe time, not simply the current owner.
5. **Badge normalization:** clock readers may include leading zeroes or facility/card codes; normalize to the HR badge identity before joining.
6. **Shift boundaries:** an IN more than three hours after the previous OUT starts a new shift. A shift crossing midnight or Sunday belongs to its start date/week.
7. **Worked days:** count a date only when a shift starting on that date contains paid time.
8. **Unpaired events:** count remaining unmatched punches in the week in which the punch occurred, not the shift-start week.
9. **Effective-dated pay:** use the latest `rate_from` on or before `week_start`; a raise keyed early must not apply before its effective date, and one keyed late must still apply from that date.
10. **Pay eligibility:** output only hourly/non-exempt employees; salaried employees do not get timecard rows.
11. **Time normalization:** parse supported clock formats into a comparable UTC timeline before sorting, windowing or interval arithmetic.
12. **History and replay:** retain rolling source data before it expires, deduplicate stable event IDs, and make reruns idempotent.

## 4. The hard cases hidden in ordinary time-clock data

- **Copied late / offline clock:** a swipe may first appear in a later run, so a strict same-day ingestion assumption misses it.
- **Badge reuse / lost badge:** the same badge can refer to different employees over time; a lost badge can be replaced while old swipes still exist.
- **Leading zeroes / facility prefix:** badge values can be textually different while representing the same card.
- **Duplicate swipe:** two physical rows can represent one event; keeping both can create an orphan or shift every later pair.
- **Forgotten or wrong punch:** a manager can add a missing event or delete an accidental event later.
- **Unpaired punch:** pairing by alternating positions can cascade into incorrect intervals.
- **Meal and rest break:** unpaid meal time must be excluded; paid rest time must remain included.
- **Overnight and cross-week shift:** the shift's hours and worked day belong to its starting date/week.
- **12-hour clock:** values such as `11/16/2026 07:58 AM` need correct AM/PM conversion before ordering.
- **Rate entered early or late:** `rate_from`, not the snapshot arrival date, determines the applicable rate.
- **Employee identifier alias:** older edit systems may omit the leading E from the employee ID.

## 5. DAG architecture and data lifecycle

The starter contract describes three durable incremental history models followed by a payroll transformation. A production-oriented dependency chain is:

```text
punches ───────────────> punches_history ─────┐
                                              ├─> resolved_punches
staff ─────────────────> staff_history ───────┘          │
                                                         ├─> punch_events
timecard_edits ────────> timecard_edits_history ─────────┘
                                                               │
                                                               v
                                                         shift_events
                                                               │
                                                               v
                                                           timecards
```

The event histories need stable identities (`punch_id` and `edit_id`) and must re-read the complete three-night rolling source window so late copies and replays are not lost behind a simple load-time watermark. The staff history must preserve multiple employee/badge/rate versions rather than only the latest snapshot. The downstream models then resolve badge ownership, apply edits, order events, form paid intervals, and aggregate by employee/week.

## 6. Technical concepts to master

| Concept | Why it matters here |
|---|---|
| Incremental merge and replay safety | The raw event sources expire after three nights |
| Durable history / snapshot retention | HR's latest-only snapshot cannot answer historical ownership or pay questions |
| Canonical identifiers | Badge and employee values can have formatting aliases |
| Temporal / as-of join | Badge owner and pay rate depend on event/effective time |
| Window functions (`LAG`, `LEAD`, running sums) | Reconstruct event order, pairs and shift boundaries |
| Event sequencing | One missing or duplicate event changes subsequent pairing |
| Interval arithmetic | Paid time is the duration between paired IN and OUT events |
| State-machine thinking | Meal markers toggle between closing and reopening paid time |
| Calendar assignment | A shift belongs to its start day/week, while unmatched events use their own event week |
| Timestamp parsing | Mixed text and 12-hour formats must become comparable UTC values |
| Deduplication | Stable IDs and repeated swipes/files must not inflate hours |
| Data quality tests | Output grain, non-null metrics, hourly eligibility and reconciliation |

## 7. Runtime and evaluation constraints

- 28 nightly runs at **06:00 UTC**, from 2026-11-15 through 2026-12-12; cron: `0 6 * * *`.
- Logical date `{{ ds }}` is the start date of the data interval; runs execute oldest first.
- Evaluation window: 2026-11-15 06:00 UTC through 2026-12-13 06:00 UTC.
- Approximately 50,000 raw rows across the three sources.
- Whole-schedule limits: **512 MB** memory and **10 minutes** runtime.
- SQL is accepted across supported dialects; CTEs and window functions are available.

## 8. A focused learning path

1. Start with one employee and the sequence IN → MEAL → MEAL → OUT. Calculate paid time and verify the meal is excluded.
2. Add BREAK events between IN and OUT and confirm paid time does not change.
3. Insert an unmatched OUT before a valid IN/OUT pair. Verify the later pair remains correctly aligned.
4. Reassign one badge from employee A to employee B and test swipes on both sides of the ownership boundary.
5. Add a manager DELETE for an existing punch and an ADD for a missing punch; verify both alter the final pairing.
6. Create a Saturday-night IN and Sunday-morning OUT. Verify the whole shift belongs to Saturday's week.
7. Apply a raise with a future `rate_from` date, then simulate the HR snapshot arriving early and late.
8. Replay the same three-night source window twice and verify that histories and payroll totals do not grow.

## 9. References and provenance

- [Official challenge README](./README.md) — scenario inventory, measured score and condition recovery.
- [Week_13_DOC.md](./Week_13_DOC.md) — authoritative source/target schema, documented sample rows, business rules and schedule.
- [dag.sql](./dag.sql) — submitted DAG and SQL tasks.
- [gold_submit.sql](./gold_submit.sql) — comparison/reference query used for the Week 13 review.
- [DataDriven Week 13 challenge](https://datadriven.io/community/week-13).

Illustrative examples in this guide are teaching fixtures, not hidden-dataset records. Proposed tests are validation ideas, not claims that the hidden evaluator was run.
