# Week 13 — The Timecard: Submission Analysis

**Challenge type:** SQL / DAG  
**Submission reviewed:** `dag.sql`  
**Reference reviewed:** `gold_submit.sql`  
**Contract reviewed:** `README.md` and `Week_13_DOC.md`  
**Evaluation:** 0.4183 · rank #3 of 4 · +120 points · 1,098 / 1,670 rows built · 7 statements  
**Scored:** 2026-12-13

> This is a static code review against the repository's challenge contract, measured README results, and reference SQL. I did not execute either query against the hidden dataset. Findings below distinguish directly visible code defects from explanations that are strongly suggested by the condition-level score report.

## 1. Executive summary

The history-layer design is directionally strong: both rolling event sources are re-read in full on every run, stable event IDs are used for merge keys, and the SQL normalizes a wide range of timestamp representations. The main score losses are downstream of ingestion:

1. **Badge identity is not normalized before the punch-to-HR join.** Exact text equality in `resolved_punches` cannot match leading-zero or facility-prefixed badge values.
2. **The staff merge key does not preserve the first observation time.** The same employee/rate/badge key is updated on every snapshot, so `_loaded_at` becomes the latest observation rather than the first time that employee was seen holding that badge. The temporal badge lookup then uses the wrong timestamp.
3. **The event pairing logic is count-based, not sequential.** Cumulative IN and close counts can pair an OUT with an earlier unmatched IN instead of the immediately preceding unmatched IN. One missing or duplicate punch can therefore shift later pairings.
4. **MEAL is treated only as a close event.** The second MEAL marker never reopens paid time, so the meal interval is not modelled as an OUT/IN pair.
5. **Employee IDs in edits are not canonicalized.** An edit containing six digits without the leading `E` will not join the HR employee key.
6. **NON-EXEMPT pay types are not mapped to HOURLY.** The explicit challenge condition is consequently filtered out.
7. **Overtime is calculated from already-rounded weekly hours.** The contract requires rounding the amount above 40 hours, not subtracting 40 from a rounded total.

The README's condition table aligns with these defects: badge-format cases recover only 12–13%; badge reuse recovers 25%; MEAL cases recover 42%; non-exempt recovers 0%; and unmatched-punch cases recover 50%. These are measured condition outcomes, not a proof that each individual code path is the sole cause.

## 2. Measured result and score evidence

### Overall result

| Metric | Result |
|---|---:|
| Score | 0.4183 |
| Rank | #3 of 4 |
| Points | +120 |
| Rows built | 1,098 / 1,670 |
| Statements | 7 |
| Work per raw row | 1.0× median |

The README says 60 rows matched no record and cost 120 points. This is a measured evaluator statement; the repository does not expose enough row-level hidden output to identify every missing row's cause.

### Column accuracy

| Output column | Correct | Wrong | Missed |
|---|---:|---:|---:|
| `hours_worked` | 36% | 503 | 572 |
| `overtime_hours` | 46% | 335 | 572 |
| `days_worked` | 48% | 290 | 572 |
| `unpaired_punches` | 53% | 210 | 572 |
| `employee_id` | 66% | 0 | 572 |
| `week_start` | 66% | 0 | 572 |
| `hourly_rate` | 66% | 0 | 572 |

The identical 572 missed values across all seven columns indicate that a substantial set of expected employee-week rows was not produced at all. For rows that were produced, the largest correctness losses are the interval and shift metrics. The clean columns are not evidence that the overall model is correct: the rows that survive the joins can still have incorrect hours, days, overtime, or unmatched counts.

### Condition-level evidence

| Condition | Share of tables | Recovered | Interpretation |
|---|---:|---:|---|
| A meal in the middle | 80.6% | 52% | Major interval-semantics gap |
| Copied after the run began | 67.5% | 54% | Rolling-window history helps, but not all late data is recovered |
| Badge with zeros in front | 24.3% | 13% | Consistent with exact badge join |
| A paid rest break | 37.2% | 47% | Partial handling |
| MEAL_OUT and MEAL_IN | 30.4% | 42% | Consistent with one-sided MEAL close |
| The same swipe twice | 30.0% | 55% | Deduplication helps partially |
| A badge with a code in front | 11.9% | 12% | Consistent with missing badge canonicalization |
| Put in by hand, days later | 26.6% | 62% | Late edit history helps partially |
| A punch with no partner | 19.7% | 50% | Pairing/count logic remains fragile |
| A badge with a second owner | 12.9% | 25% | Temporal staff identity is not preserved correctly |
| A shift past midnight | 17.8% | 52% | Partial handling |
| Time on a 12 hour clock | 19.8% | 61% | Timestamp parsing appears to help |
| A punch struck out later | 14.8% | 56% | Delete matching works partially |
| No longer on HR's list | 11.6% | 43% | Some history is retained, but not all cases resolve |
| IN pressed on the way out | 13.8% | 53% | Correction + pairing edge case |
| Non-exempt, with a rate | 6.2% | 0% | Strong direct match to pay-type mapping gap |
| A lost badge, a new number | 8.8% | 61% | Partial handling |
| A night shift over 2 weeks | 6.2% | 48% | Week/shift boundary handling remains incomplete |
| A raise keyed in early | 7.5% | 58% | Rate logic partially works |
| A raise keyed in late | 6.2% | 55% | Rate logic partially works |
| An edit with no E on the id | 4.4% | 52% | Consistent with unnormalized edit employee ID |
| A clock that was offline | 5.6% | 70% | Rolling-window re-read helps |

## 3. Impact-ranked findings

| Priority | Issue | Code location | Evidence | Recommended change |
|---|---|---|---|---|
| P0 | Badge values compared without canonicalization | `resolved_punches` | Leading-zero 13%; facility-prefix 12% | Normalize both HR and clock badges to the same canonical card number before joining |
| P0 | Staff merge overwrites historical first-seen timestamp | `staff_history` + `resolved_punches` | Badge-reuse condition only 25%; reference derives first-seen observations | Preserve first-seen time for each employee/badge relationship; build ownership periods from it |
| P0 | Count-based pairing misaligns after unmatched events | `shift_events` + `timecards.paired_closes` | Unpaired condition 50%; hours accuracy 36% | Pair adjacent normalized events in timestamp order, not cumulative ordinal counts |
| P0 | MEAL does not reopen paid time | `shift_events` | Meal-in-middle 52%; MEAL_OUT/IN 42% | Convert first MEAL marker to OUT and the next MEAL marker to IN |
| P1 | Edit employee ID is not normalized | `timecard_edits_history` / `punch_events` | No-E edit condition 52% | Canonicalize employee IDs in both staff and edits before joins |
| P1 | NON-EXEMPT is not a recognized hourly alias | `staff_history` | Explicit condition recovered 0% | Map NON-EXEMPT / NONEXEMPT to HOURLY |
| P1 | Overtime uses rounded total hours | `timecards.final_timecards` | Can differ by 0.01 at rounding boundaries | Calculate overtime from raw paid milliseconds, then round |
| P2 | Physical deduplication and delete matching depend on exact normalized minute/timestamp | `punch_events` | Duplicate and delete conditions only partially recovered | Validate tie-breaks and deletion matching with duplicate and same-minute scenarios |
| P2 | Shift start / unmatched logic is coupled to cumulative counters | `shift_events` | Cross-week and wrong-IN corrections remain partial | Derive pairs first; derive shifts and weekly buckets from those pairs and explicit orphan events |

## 4. Detailed findings

### 4.1 Badge identity is not normalized before the join

**Current implementation — `resolved_punches`:**

```sql
JOIN staff_history s
  ON s.badge = p.badge
 AND (s._loaded_at <= p.punched_at OR b.owner_count = 1)
```

The join compares raw badge strings. The challenge explicitly includes two different representations of the same card:

- HR may hold `118353`, while a clock sends `000118353`.
- A reader may send the facility code combined with the card number. The brief's example is `1825689169`, whose card number is the lower 20 bits: `118353`.

Those values are different strings, so the join loses the punch before interval logic even runs. The README's recovery rates of 13% and 12% for these conditions are consistent with that exact join.

**Proposed normalization pattern (SQLite):**

```sql
-- Apply this same expression to punches.badge and staff.badge.
CASE
  WHEN badge_text IS NULL OR trim(badge_text) = '' THEN NULL
  ELSE CAST(
    CAST(
      CASE
        WHEN substr(trim(badge_text), -2) = '.0'
          THEN substr(trim(badge_text), 1, length(trim(badge_text)) - 2)
        ELSE trim(badge_text)
      END AS INTEGER
    ) % 1048576
    AS TEXT
  )
END AS badge_key
```

For numeric card values, modulo `1048576` removes the facility prefix and also leaves ordinary 20-bit badge numbers unchanged. Leading zeroes disappear through the integer conversion. In production code, guard the conversion with a digits-only check and preserve or quarantine nonnumeric identifiers rather than silently converting malformed values to zero.

Do not normalize only one side. Create `badge_key` in both `staff_history` and `punches_history`, then join on `badge_key`.

### 4.2 The staff merge key preserves versions, but not the first observation timestamp

**Current history identity:**

```yaml
staff_history:
  materialized: incremental
  incremental_strategy: merge
  unique_key: [employee_id, rate_from, badge]
  depends_on: [staff]
```

This key is a reasonable identity for a distinct employee/rate/badge version, and it avoids blindly appending every nightly copy. However, the query selects the current snapshot's `_loaded_at` for that key. A merge on the same key updates the row on each nightly snapshot. Therefore the stored `_loaded_at` becomes the most recent observation of that version, not the first date on which the employee was seen holding the badge.

The downstream owner selection treats that mutable timestamp as the assignment boundary:

```sql
CASE WHEN s._loaded_at <= p.punched_at THEN 0 ELSE 1 END
...
AND (s._loaded_at <= p.punched_at OR b.owner_count = 1)
```

This is not a reliable historical ownership timeline. A punch from earlier in the employee's tenure can be earlier than the row's overwritten `_loaded_at`, even though that employee did hold the badge at punch time. The reference SQL instead computes `MIN(la)` for each badge/employee relationship (`badge_employee_first_seen`) and orders assignment observations from those first-seen timestamps.

**Required model property:** retain a stable `first_seen_at` for each canonical `(badge_key, employee_id)` relationship. When the same relationship appears in a later snapshot, its first-seen value must remain unchanged. A later employee appearing with the same badge creates a new relationship with its own first-seen timestamp. Build the badge ownership timeline from those relationship start times, then use the next owner's first-seen time as the end boundary.

A plain merge that overwrites every selected column cannot preserve this property. Use a merge/update expression that keeps the earliest existing `first_seen_at` if the runner supports it. If it does not, the ownership observations need a separate append-only observation model keyed by employee, canonical badge, and snapshot timestamp. This is a specific exception for identity history; it does not require turning the pay-rate history into a daily SCD2 table.

Also separate the two meanings:
- `first_seen_at`: start of the employee/badge relationship; stable.
- `last_seen_at`: latest snapshot in which HR still showed that relationship; mutable.

Do not use a generic `_loaded_at` column for both meanings.

### 4.3 Cumulative counts do not implement sequential punch pairing

**Current implementation — `shift_events`:**

```sql
SUM(CASE WHEN direction='IN' THEN 1 ELSE 0 END) OVER (...) AS in_count,
SUM(CASE WHEN direction IN ('OUT','MEAL') THEN 1 ELSE 0 END) OVER (...) AS close_count
```

Then `timecards.paired_closes` matches a close to an IN by ordinal count:

```sql
SELECT employee_id, shift_id, matched_close_count AS in_number, event_ms AS close_ms
FROM shift_events
WHERE direction IN ('OUT','MEAL')
  AND matched_close_count > prior_matched_close_count
```

and:

```sql
AND c.in_number = i.in_count
```

This assumes the nth close belongs to the nth IN. That assumption fails as soon as an event is unpaired.

**Example:**

| Order | Event | Correct interpretation |
|---:|---|---|
| 1 | IN at 08:00 | Unmatched |
| 2 | IN at 09:00 | Open interval |
| 3 | OUT at 17:00 | Closes the 09:00 IN |

The current counters have two INs and one close. The close gets ordinal 1 and is joined to the first IN (08:00), while the second IN is counted as the orphan. The correct result is the reverse: 09:00–17:00 is paid time and 08:00 is unpaired. If another OUT arrives, the ordinal method can produce two apparently valid pairs where the real event sequence contains an orphan on both sides.

The reference solution uses an ordered event stream and a previous-direction window. Its core pairing condition is:

```sql
SELECT emp, pts AS in_ts, ts AS out_ts
FROM events_with_neighbors
WHERE d = 'OUT' AND pd = 'IN'
```

The intended approach is to normalize events, establish a deterministic order, and pair an OUT only when the immediately preceding relevant event is an IN. Keep unmatched events as unmatched; do not let them shift the identity of later pairs.

**Proposed core pattern:**

```sql
WITH ordered_events AS (
    SELECT
        employee_id,
        event_id,
        direction,
        event_at,
        ROW_NUMBER() OVER (
            PARTITION BY employee_id
            ORDER BY event_at, event_source, event_id
        ) AS event_seq
    FROM normalized_events
),
with_previous AS (
    SELECT *,
        LAG(direction) OVER (
            PARTITION BY employee_id ORDER BY event_seq
        ) AS previous_direction,
        LAG(event_at) OVER (
            PARTITION BY employee_id ORDER BY event_seq
        ) AS previous_event_at
    FROM ordered_events
),
paired_intervals AS (
    SELECT
        employee_id,
        previous_event_at AS in_at,
        event_at AS out_at
    FROM with_previous
    WHERE direction = 'OUT'
      AND previous_direction = 'IN'
)
SELECT * FROM paired_intervals;
```

This is the core event-pairing rule, not the complete timecard query. Add the task's documented deterministic tie-break policy for same-timestamp events. Derive orphan counts from the normalized stream after pairing, and assign an orphan to the week in which that event occurred.

### 4.4 MEAL must close and then reopen paid time

The current `shift_events` counts `MEAL` as a close:

```sql
SUM(CASE WHEN direction IN ('OUT','MEAL') THEN 1 ELSE 0 END) OVER (...)
```

But there is no matching transformation that makes the next MEAL marker an IN. Consequently the meal interval closes paid time but the return-from-meal event does not reopen it. A normal sequence such as:

```text
IN → MEAL_OUT → MEAL_IN → OUT
```

must become:

```text
IN → OUT → IN → OUT
```

The reference's `meal_break_events_normalized` CTE does this by treating the first consecutive MEAL marker as OUT and the next as IN. Implement that state transition before pairing. BREAK is different: it is paid time, so BREAK markers must not subtract time. Do not treat BREAK as another unpaid close.

### 4.5 Employee ID aliases in manager edits are not canonicalized

The history query trims and cleans `employee_id`, but it does not convert a six-digit identifier such as `115233` into the canonical HR ID `E115233`. In `punch_events`, ADD and DELETE edits are compared/combined using that raw value. A manager edit without the E therefore belongs to a different textual key from the physical punch and staff record.

**Proposed canonical key:**

```sql
CASE
  WHEN employee_id IS NULL OR trim(employee_id) = '' THEN NULL
  WHEN upper(trim(employee_id)) NOT GLOB '*[^0-9]*'
    THEN 'E' || printf('%06d', CAST(trim(employee_id) AS INTEGER))
  ELSE upper(trim(employee_id))
END AS employee_id_key
```

Apply this consistently to `staff_history`, `timecard_edits_history`, and any downstream employee join. Keep the raw value in a `*_raw` field for traceability. Do not apply a digits-only conversion to values that already contain a prefix or other legitimate identifier characters.

### 4.6 NON-EXEMPT is missing from pay-type canonicalization

The `staff_history` CASE expression maps HOURLY aliases and SALARIED aliases, but not the challenge's newer `NON-EXEMPT` value. The final timecard query filters:

```sql
WHERE pay_type = 'HOURLY'
```

An employee whose pay type remains NULL is dropped, even when the employee has a valid hourly rate. The README reports 0% recovery for the explicit non-exempt condition, which is consistent with this gap.

Add explicit aliases before the final eligibility filter:

```sql
CASE
  WHEN upper(trim(pay_type)) IN (
    'HOURLY', 'HOUR', 'HOUR RATE', 'HOURLY PAID',
    'PAID HOURLY', 'PER HOUR', 'NON-EXEMPT', 'NONEXEMPT',
    'NON EXEMPT'
  ) THEN 'HOURLY'
  WHEN upper(trim(pay_type)) IN (
    'SALARIED', 'SALARY', 'ANNUAL SALARY',
    'FIXED SALARY', 'PAID SALARY', 'MONTHLY SALARY',
    'EXEMPT'
  ) THEN 'SALARIED'
  ELSE NULL
END AS pay_type
```

Only add aliases supported by the source contract or observed values. The important missing documented alias is NON-EXEMPT.

### 4.7 Overtime must be rounded after subtracting the threshold

**Current implementation:**

```sql
ROUND(
    CASE WHEN hours_worked > 40.00
         THEN hours_worked - 40.00
         ELSE 0.00
    END,
    2
) AS overtime_hours
```

Here `hours_worked` has already been rounded to two decimals. At a rounding boundary, subtracting 40 from the rounded total can differ from calculating overtime from the unrounded duration.

**Proposed calculation:**

```sql
ROUND(
    MAX(paid_ms - 144000000, 0) / 3600000.0,
    2
) AS overtime_hours
```

Keep `hours_worked` as `ROUND(paid_ms / 3600000.0, 2)`, but calculate overtime independently from raw `paid_ms`. The 40-hour threshold is 144,000,000 milliseconds.

## 5. What is already working well

These parts are worth preserving while fixing the event semantics:

- **Rolling-window replay:** `punches_history` and `timecard_edits_history` scan the complete three-night source window each run. This is safer than a simple `MAX(_loaded_at)` watermark when copies or offline-clock events arrive late.
- **Stable event identities:** `punch_id` and `edit_id` are appropriate merge keys for their respective event histories.
- **Timestamp normalization breadth:** the history queries handle epoch seconds, milliseconds, microseconds and nanoseconds; compact numeric date-time strings; slash-formatted 12-hour timestamps; timezone suffixes/offsets; and common null markers. This is a meaningful strength, and the 61% recovery for 12-hour timestamps suggests it helps.
- **Manager edit history:** action and direction aliases are normalized in `timecard_edits_history`, and ADD/DELETE are kept as explicit event actions.
- **Pay-rate selection:** `ranked_staff_rates` uses `rate_from <= week_start` and orders the latest effective date first. That is the correct basis for early- and late-entered raises, provided the history retains the old and new rate versions.
- **Output grain:** `weekly_keys` unions shift-start weeks and unmatched-event weeks, which is a sensible way to include weeks with an orphan event and no paid interval.
- **Window boundaries:** the event-processing window starts before the first reporting week and ends after the last one, giving overnight shifts room to cross a calendar boundary. Keep the final reporting filter separate from the event lookback.

## 6. Validation scenarios to add

These are proposed tests; they were not executed against the hidden dataset.

| Validation Scenario | Test Input | Expected Result |
|---|---|---|
| Leading-zero badge | HR badge `118353`; punch badge `000118353` | Punch resolves to the HR employee |
| Facility-prefixed badge | HR badge `118353`; punch badge `1825689169` | Both produce canonical badge `118353` |
| Badge reassignment | Employee A first seen with badge X; later employee B first seen with badge X; punch before and after B's first-seen time | Earlier punch maps to A; later punch maps to B |
| First-seen stability | Same employee/rate/badge appears in consecutive snapshots | `first_seen_at` remains the earliest observation |
| Unmatched IN before valid pair | IN 08:00, IN 09:00, OUT 17:00 | 09:00–17:00 is paired; 08:00 is one orphan |
| Orphan OUT before valid pair | OUT 07:00, IN 08:00, OUT 17:00 | 08:00–17:00 is paired; 07:00 is one orphan |
| Meal in the middle | IN 08:00, MEAL 12:00, MEAL 12:30, OUT 17:00 | Paid time is 8.5 hours; meal interval excluded |
| Paid rest break | IN 08:00, BREAK_OUT 10:00, BREAK_IN 10:15, OUT 17:00 | Paid time remains 9 hours |
| Edit employee alias | Staff `E115233`; edit `115233` | Edit resolves to the same employee |
| Non-exempt pay type | `pay_type = NON-EXEMPT`, rate 22.50 | Employee receives an hourly timecard row |
| Overtime rounding boundary | Raw paid duration just above 40 hours where rounded total is 40.00 | Overtime is calculated from raw duration and rounded independently |
| Late replay | A punch first appears in a later three-night source window | It is inserted once into history and appears in the rebuilt result |
| Duplicate swipe | Same badge/direction/time represented by duplicate physical rows | One logical event remains; later pairing is unaffected |
| Cross-week overnight | IN Saturday before midnight, OUT Sunday after midnight | All paid time and worked day belong to the shift-start week |
| Deleted physical punch | Physical IN/OUT plus a later matching DELETE | Deleted event is absent; remaining event becomes orphan if appropriate |

## 7. Recommended repair order

1. Normalize badge and employee identifiers in their respective history models; keep raw columns for audit.
2. Fix staff badge-relationship first-seen retention. Do not rely on a merge-overwritten `_loaded_at` as an ownership start time.
3. Replace count-based pairing with ordered adjacent-event pairing.
4. Normalize paired MEAL markers into OUT then IN before interval construction; keep BREAK paid.
5. Recheck ADD/DELETE edit application after employee-ID normalization, including same-minute duplicate punches.
6. Map NON-EXEMPT to HOURLY.
7. Calculate overtime from unrounded paid duration.
8. Run the validation scenarios, then compare output row counts and per-column accuracy.

## 8. Reusable lessons

- A merge key answers **which logical record is this?** It does not automatically preserve every historical attribute needed to reconstruct when that record was true.
- Identity normalization must happen before joins. Cleaning only whitespace is not enough when two systems encode the same badge or employee differently.
- Event pairing is a sequence problem, not a counting problem. An orphan event must remain an orphan; it must not shift the pairing of later events.
- Business event types need explicit state transitions. MEAL is an unpaid close/reopen pair; BREAK is paid and should not reduce the interval.
- Calculate derived thresholds from the highest-precision available measure, then round the final output.
- A good history layer can still feed a wrong downstream model. Validate source retention, identity, event order, intervals, and weekly aggregation as separate layers.

---

**Review limitation:** This document is based on the committed repository files and the published challenge score summary. No hidden data, evaluator internals, runtime logs, or executed SQL results were available for this review.
