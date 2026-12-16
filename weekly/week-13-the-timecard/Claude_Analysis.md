# Week 13: The Timecard: dag.sql vs gold_submit.sql

Score 0.4183 · Rank #3 of 4 · +120 points · Rows built 1,098 of 1,670 · Work per raw row 1.0x median · Statements 7 · Scored 2026-12-13 `[measured]`

60 rows matched no record and cost 120 points `[measured]`.

Evidence tags: `[measured]` from the README, `[inferred]` from reading the code, `[estimate]` from a local test on synthetic data, `[not available]` not in the repo, `[untested]` proposed code that was not run.

## How this was tested

There are no real tables in the repo, so I built synthetic raw tables from the README's conditions and ran `dag.sql`, the gold and each patched version on SQLite (3.45). Each task was built once over all the data, in DAG order. The output was scored against a ground truth computed by a separate reference script (pair each OUT with the IN before it, meal unpaid, rest break paid, shift = 3-hour gap rule, week and day of the shift start, rate by `rate_from`).

- **What the data contains:** meal in the middle (75% of shifts of 6 h or more), `MEAL_OUT`/`MEAL_IN` and `MEAL` twice, rest breaks, 8-digit zero-padded badges, badges with the company code in front (`1825689169` is card `118353`), 12-hour clock text, the same swipe twice, a forgotten OUT, an IN pressed on the way out, a stray punch struck out later, edits keyed without the `E`, a badge handed to a second owner, a lost badge, raises keyed early and late, non-exempt staff, people who left HR's list, night shifts, and swipes by a badge HR never listed.
- **One clock model per employee.** At first I picked the clock model per shift. That made `dag.sql` lose only 14% of the rows, against 34% in the README. When each employee keeps using one clock model (they stay at one site), the whole week of an employee with a zero-padded badge disappears together, and the synthetic result matches the README closely:

| Your `dag.sql` | rows built | days_worked | hours_worked | overtime_hours | unpaired_punches | hourly_rate |
|---|---:|---:|---:|---:|---:|---:|
| README `[measured]` | 66% | 48% | 36% | 46% | 53% | 66% |
| Synthetic, 3 seeds x ~460 employee-weeks `[estimate]` | 63% | 55% | 37% | 54% | 41% | 63% |

  The match is close but it is my assumption, not a measurement. I use this setting for every number below.
- **Metric.** "Cells" is the share of the 7 output columns x expected rows that are exactly right (the two key columns count when the row is built). The README average for your submission is about 54%; the synthetic one is 53.6%. "Marginal effect" is how many points of cells are lost when that one fix is removed from the full set of fixes.
- **Scale.** At full size (37,577 punches, 766 edits, 14,485 staff rows, 1,709 expected rows) your tasks ran in 3.1 s and the patched ones in 3.6 s on SQLite, peak memory 132 MB for the whole test process `[estimate]`.
- **The sample in `Week_13_DOC.md`** (17 punches, 1 edit, 28 staff rows, 6 expected rows): your `dag.sql`, the gold and the patched version all return exactly those 6 rows `[estimate]`. The sample has no zero-padded badge, meal, non-exempt person or second badge owner, so it cannot show any problem below.
- **Not reproduced:** the 28 nightly runs, the 3-night retention and the incremental merge (history tasks were built once over all data), the real value spellings, and the conditions "copied after the run began" and "a clock that was offline".

**A problem in the repo copy of the gold:** `gold_submit.sql` lines 162 and 213 each have a comment that swallows the next statement (`-- ... valid timestamps.SELECT * FROM edits_normalized ...`), so the file does not run as it is `[measured by running it]`. For the test I put a line break after those two comments. I did not change the file.

## Impact ranking

| # | Area | README evidence | Marginal effect `[estimate]` | Fix |
|---|---|---|---:|---|
| 1 | Badge is not one canonical number (zeros in front, company code in front) | 24.3% of tables, 13% recovered; 11.9%, 12% recovered; `employee_id` missed 572 | -31.6 pts | A |
| 2 | Meal and rest-break swipes: `MEAL_OUT`/`MEAL_IN`/`BREAK_*` dropped, a second `MEAL` counted as a close | meal 80.6%, 52% recovered; MEAL_OUT/IN 30.4%, 42%; rest break 37.2%, 47%; `hours_worked` 503 wrong | -13.8 pts | B |
| 3 | Non-exempt staff with a rate are filtered out | 6.2% of tables, 0% recovered | -10.2 pts | C |
| 4 | Badge with a second owner: history keeps only the last time a badge was seen | 12.9%, 25% recovered; 60 rows matched no record | -1.7 pts, 26 extra rows | G |
| 5 | Edits keyed with payroll's number (no `E`) are never applied | 4.4%, 52% recovered | -1.2 pts | D |
| 6 | A delete removes only one copy of a swipe written twice | same swipe twice 30%, 55%; struck out later 14.8%, 56% | -0.6 pts | E |
| 7 | OUT paired with the k-th IN of the shift instead of the IN before it | no partner 19.7%, 50% recovered | -0.1 pts, but fragile `[inferred]` | F |

All seven fixes together: 100.0% on every column, 0 extra rows, 3 seeds `[estimate]`. The marginal numbers do not add up to 46 because the fixes depend on each other: fix B alone does little until the badge join (fix A) lets the punches through.

## 1. The badge is never made canonical (fix A)

**Your code, `dag.sql` 65-67 (punches) and 566-568 (staff), then 683-686:** the badge is trimmed and null markers are blanked. The join to HR compares the text as it is: `s.badge = p.badge`.

**Gold, `gold_submit.sql` 55 and 121:** the same `ltrim(... 'ABCDEFGHIJKLMNOPQRSTUVWXYZ-_#: 0')` is applied to the badge on both sides, which removes letters, separators and leading zeros. It does not take the remainder by 1,048,576, so the company-code badge is not repaired `[inferred]`.

**Example input:** card 118353. HR lists `118353`. One clock model writes `118353`, another writes the 8 digits `00118353`, a third hands over the code above the 20 bits: `1825689169`.

- **Your behavior:** only the first form matches. The other two find no owner and are dropped, so the person's week is shorter or missing.
- **Gold behavior:** the zero-padded form is repaired; `1825689169` is still nobody.

**Why it matters:** 24.3% + 11.9% of tables, 13% and 12% recovered `[measured]`. Fix A alone moves rows built from 63% to 89% and cells from 53.6% to 78.4%; removing it from the full set costs 31.6 points `[estimate]`. The gold built 82% of the rows in my test, mostly because of the company-code badge and non-exempt staff `[estimate]`.

**Before** (`dag.sql` 682-686):

```sql
    FROM punches_history p
    JOIN badge_owners b ON b.badge = p.badge
    JOIN staff_history s
      ON s.badge = p.badge
     AND (s._loaded_at <= p.punched_at OR b.owner_count = 1)
```

**After**: build a canonical badge on both sides and join on that. The expression I tested:

```sql
CASE WHEN badge GLOB '[0-9]*' AND badge NOT GLOB '*[^0-9]*'
     THEN CAST(CAST(badge AS INTEGER) % 1048576 AS TEXT)
     ELSE badge END AS badge_n
```

```sql
WITH staff_n AS (SELECT *, <badge_n expression> FROM staff_history),
punch_n AS (SELECT *, <badge_n expression> FROM punches_history),
badge_owners AS (
    SELECT badge_n, COUNT(DISTINCT employee_id) AS owner_count
    FROM staff_n WHERE badge_n IS NOT NULL AND employee_id IS NOT NULL
    GROUP BY badge_n
),
-- cand: same as before, but FROM punch_n p JOIN badge_owners b ON b.badge_n = p.badge_n
--       JOIN staff_n s ON s.badge_n = p.badge_n AND (...)
```

**How it works:** `CAST(... AS INTEGER)` drops the leading zeros (`00118353` becomes `118353`). The remainder by 1,048,576 (2 to the power of 20) keeps only the card's own 20 bits and drops the company code (`1825689169` becomes `118353`). A plain card number below 2^20 passes through unchanged, and a value with letters is left alone. It assumes every card number is below 1,048,576, which is what the README says about the card's own number.

**Proof** `[estimate]`: with only this fix, rows built 63% to 89%, hours_worked 37% to 57%. I tested it in `resolved_punches`. Doing it once in the two history tasks gives the same values and is the cleaner place, but I did not run that variant `[untested]`.

## 2. Meal and rest-break swipes (fix B)

**Your code, `dag.sql` 91, 210, 217, 725, 745, 759-764, 783-791, 805:** `MEAL_OUT` is turned into `MEAL OUT` (line 91 replaces `_` with a space), which is not in the alias list (lines 210-222), so the direction is `NULL` and the swipe is dropped (line 725 keeps only `IN`, `OUT`, `MEAL`, `BREAK`). A plain `MEAL` is kept, but later code treats every `MEAL` as a close (lines 745, 805), never as an IN. `BREAK_OUT` and `BREAK_IN` are dropped the same way, which is harmless.

**Gold, `gold_submit.sql` 122 and 188-194:** the direction is taken from the first letter (`M` is `MEAL`, `B` or `R` is `BREAK`). A `MEAL` right after a `MEAL` becomes `IN`, the first becomes `OUT`, and `BREAK` rows are removed.

**Example input:** `IN 08:00`, `BREAK_OUT 10:00`, `BREAK_IN 10:15`, `MEAL_OUT 12:00`, `MEAL_IN 12:30`, `OUT 16:30`. The right answer is 8.00 h (4 h + 4 h; the rest break is paid, the meal is not).

- **Your behavior:** `MEAL_OUT`/`MEAL_IN` disappear, so the meal is paid: 8.50 h `[estimate, one-employee run]`. If the clock writes `MEAL` twice, the second `MEAL` is a second close with no IN: 4.00 h and 1 unpaired punch `[estimate]`.
- **Gold behavior:** both styles give 8.00 h.

**Why it matters:** meal 80.6% of tables (52% recovered), MEAL_OUT/IN 30.4% (42%), paid rest break 37.2% (47%); `hours_worked` has 503 wrong values `[measured]`. Removing this fix from the full set costs 13.8 points `[estimate]`.

**Before** (`dag.sql` 210 and 217, and 728-729):

```sql
        WHEN 'MEAL' THEN 'MEAL'
        ...
        WHEN 'BREAK' THEN 'BREAK'
...
SELECT employee_id, punch_id AS event_id, direction, punched_at AS event_at, 0 AS event_source
FROM dedup
```

**After**: in `punches_history`, accept the suffixed labels:

```sql
        WHEN 'MEAL' THEN 'MEAL' WHEN 'MEAL OUT' THEN 'MEAL' WHEN 'MEAL IN' THEN 'MEAL'
        ...
        WHEN 'BREAK' THEN 'BREAK' WHEN 'BREAK OUT' THEN 'BREAK' WHEN 'BREAK IN' THEN 'BREAK'
```

and in `punch_events`, turn `MEAL` into `OUT`/`IN` and drop `BREAK`:

```sql
SELECT employee_id, event_id,
       CASE WHEN direction = 'MEAL' AND pdir = 'MEAL' THEN 'IN'
            WHEN direction = 'MEAL' THEN 'OUT' ELSE direction END AS direction,
       event_at, event_source
FROM (
    SELECT employee_id, punch_id AS event_id, direction, punched_at AS event_at, 0 AS event_source,
           LAG(direction) OVER (PARTITION BY employee_id ORDER BY punched_at, punch_id) AS pdir
    FROM dedup WHERE direction <> 'BREAK'
)
UNION ALL
-- the ADD-edits SELECT stays as it is
```

**How it works:** a meal is an unpaid gap, so its first swipe stops the clock (OUT) and its second starts it again (IN). The `LAG` looks at the previous swipe once rest breaks are removed: two `MEAL` in a row means the second one is the return. Rest-break swipes never reach the shift logic, so the break stays paid. The weak point is a lost swipe: if one `MEAL` of a pair is missing, every later `MEAL` flips. The gold has the same weakness. When the raw label has a suffix, `direction_raw LIKE '%IN'` is a stronger signal than alternation `[untested]`.

**Proof** `[estimate]`: the one-employee example above goes from 8.50 h and from 4.00 h (+1 unpaired) to 8.00 h and 0 unpaired. On the synthetic month, the full set without this fix drops to 86.2% cells.

## 3. Non-exempt staff with a rate (fix C)

**Your code, `dag.sql` 640-653 and 917-918:** the pay type is mapped only from `HOURLY` and `SALARIED` words, everything else is `NULL` (line 653). The final filter is `pay_type = 'HOURLY'`.

**Gold, `gold_submit.sql` 262:** `WHERE ... pt LIKE 'h%'`. `non-exempt` does not start with `h`, so the gold has the same gap `[inferred]`.

**Example input:** an HR row from a newer record: `pay_type = 'non-exempt'`, `hourly_rate = '24.50'`.

- **Your behavior:** `pay_type` is `NULL`, the filter at 918 drops every week of this person.
- **Gold behavior:** the same.

**Why it matters:** 6.2% of tables, 0% recovered `[measured]`. The README says a filter on the word hourly drops every week of the people hired since. Removing this fix costs 10.2 points `[estimate]`. `Week_13_DOC.md` says `pay_type` stays `HOURLY` or `SALARIED` in the history and unknown words stay `NULL`, so the change belongs in `timecards`, not in the history.

**Before** (`dag.sql` 917-918):

```sql
    WHERE rate_rank = 1
      AND pay_type = 'HOURLY'
```

**After**:

```sql
    WHERE rate_rank = 1
      AND (pay_type = 'HOURLY' OR (pay_type IS NULL AND hourly_rate IS NOT NULL))
```

**How it works:** salaried staff have an empty rate (`DOC`: "empty for salaried staff"), and non-exempt staff are paid by the hour and carry their rate. So a person with a rate and an unknown pay type is hourly. If HR ever sent a rate for salaried staff, this rule would include them; I found no such case in the README.

**Proof** `[estimate]`: rows built 90% to 100% when added to the other fixes (cells 89.8% to 100%).

## 4. A badge with a second owner (fix G)

**Your code, `dag.sql` line 20 and 626-634, then 677-686:** `staff_history` is merged on `(employee_id, rate_from, badge)` and the row kept is the one with the newest `_loaded_at`. `resolved_punches` then asks `s._loaded_at <= p.punched_at`, "was this person already on the list when the swipe happened".

**Gold, `gold_submit.sql` 33-38 and 67-87:** `staff_history` is `SELECT * FROM staff EXCEPT SELECT * FROM {{ this }}`, so every nightly snapshot is kept. It builds an assignment period per badge from the first time each person appears and the time the next person appears.

**Example input:** badge `386880` is held by E144894 until 2026-11-22 (last snapshot). E609581 is hired on 2026-12-03 and gets the same badge. Your history row for E609581 has `_loaded_at` = 2026-12-12 (last night's snapshot), not 12-03.

- **Your behavior:** the swipe of 2026-12-03 07:47 fails the `<=` test for E609581 (his row says 12-12) and passes it for E144894 (his row says 11-22), so it is paid to the person who left. A swipe of E144894 on 11-17 fails for both (his row says 11-22) and, because the badge has 2 owners, it is dropped.
- **Gold behavior:** each nightly row stays, so the first time each person appeared is known.

**Why it matters:** 12.9% of tables, 25% recovered, and 60 rows that matched no record `[measured]`. Without this fix my test gets 26 extra rows (rows for people and weeks that should not exist) and 98.3% cells; with it, 0 extra rows `[estimate]`.

**Before** (`dag.sql` 629-633, and line 20):

```sql
        ROW_NUMBER() OVER (
            PARTITION BY employee_id, rate_from, badge
            ORDER BY _loaded_at DESC,
                     json_array(pay_type_raw, hourly_rate, _loaded_at_raw) DESC
        ) AS _rn
...
    unique_key: [employee_id, rate_from, badge]
```

**After**: keep one row per nightly snapshot, and read "first seen" in `resolved_punches`.

```sql
            PARTITION BY employee_id, rate_from, badge, _loaded_at
...
    unique_key: [employee_id, rate_from, badge, _loaded_at]
```

```sql
-- task: resolved_punches
WITH staff_n AS (
    SELECT employee_id, <badge_n expression> AS badge_n, MIN(_loaded_at) AS first_seen
    FROM staff_history
    WHERE badge IS NOT NULL AND employee_id IS NOT NULL
    GROUP BY employee_id, <badge_n expression>
),
punch_n AS (
    SELECT *, <badge_n expression> AS badge_n
    FROM punches_history
    WHERE punched_at >= '2026-11-13' AND punched_at < '2026-12-14'
),
badge_owners AS (SELECT badge_n, COUNT(*) AS owner_count FROM staff_n GROUP BY badge_n),
cand AS (
    SELECT p.punch_id, p.clock_id, p.badge, p.direction, p.punched_at, p._loaded_at, s.employee_id,
           ROW_NUMBER() OVER (
               PARTITION BY p.punch_id
               ORDER BY CASE WHEN s.first_seen <= p.punched_at THEN 0 ELSE 1 END,
                        CASE WHEN s.first_seen <= p.punched_at THEN s.first_seen END DESC,
                        CASE WHEN s.first_seen >  p.punched_at THEN s.first_seen END ASC,
                        s.employee_id) AS owner_rank
    FROM punch_n p
    JOIN badge_owners b ON b.badge_n = p.badge_n
    JOIN staff_n s ON s.badge_n = p.badge_n
                  AND (s.first_seen <= p.punched_at OR b.owner_count = 1)
)
SELECT punch_id, clock_id, badge, employee_id, direction, punched_at, _loaded_at
FROM cand WHERE owner_rank = 1;
```

**How it works:** `staff` has about 12,400 rows over the 28 nights, so keeping every snapshot is cheap. `MIN(_loaded_at)` per person and badge is the first night HR showed that person holding the badge. A swipe goes to the person with the latest first-seen time that is not after the swipe. A badge with one owner ever still matches every swipe (`owner_count = 1`), as before. Grouping to one row per person and badge before the join keeps the join small.

**Proof** `[estimate]`: without it, 26 extra rows and 98.3% cells; with it, 0 extra rows. The incremental merge itself was not reproduced, so the new `unique_key` is `[untested]` on the platform.

## 5. Edits keyed without the `E` (fix D)

**Your code, `dag.sql` 279-281 and 528-530:** `employee_id` is trimmed and null markers are blanked. Nothing else is done.

**Gold, `gold_submit.sql` 154:** `CASE WHEN e0 NOT GLOB '*[^0-9]*' AND e0 <> '' THEN 'E' || printf('%06d', CAST(e0 AS INTEGER)) ELSE e0 END`.

**Example input:** a site on the older timekeeping release writes `315595`; HR knows `E315595`.

- **Your behavior:** the edit belongs to nobody. An added OUT never closes the open IN and a delete never removes the wrong punch.
- **Gold behavior:** both become `E315595`.

**Why it matters:** 4.4% of tables, 52% recovered `[measured]`; 1.2 points `[estimate]`.

**Before** (`dag.sql` 528-530, the final `SELECT` of `timecard_edits_history`):

```sql
SELECT
    edit_id,
    employee_id,
```

**After**:

```sql
SELECT
    edit_id,
    CASE WHEN employee_id GLOB '[0-9]*' AND employee_id NOT GLOB '*[^0-9]*'
         THEN 'E' || printf('%06d', CAST(employee_id AS INTEGER))
         ELSE upper(employee_id) END AS employee_id,
```

**How it works:** an id made only of digits gets the `E` and 6-digit padding; any other id is only uppercased. The history then stores one spelling of each person.

**Proof** `[estimate]`: cells 98.8% without it, 100% with it.

## 6. A delete removes only one copy of a doubled swipe (fix E)

**Your code, `dag.sql` 695-698, 701-709 and 714-716:** swipes of the same person, direction and minute get a rank, deletes get a rank, and a delete only removes the swipe with the same rank.

**Gold, `gold_submit.sql` 176-183:** same-minute events of one person and direction collapse to one event, and a delete for that minute removes it.

**Example input:** a stray IN at 10:15 swiped twice (2 punch ids, same minute). The manager deletes it once.

- **Your behavior:** the delete matches copy 1. Copy 2 stays, so the punch that "never happened" is back and splits a pair.
- **Gold behavior:** the event is one event, so it is gone.

**Why it matters:** same swipe twice 30%, struck out later 14.8% `[measured]`; 0.6 points `[estimate]`.

**Before** (`dag.sql` 714-716):

```sql
    LEFT JOIN ranked_delete d
      ON d.employee_id = rp.employee_id AND d.direction = rp.direction
     AND d.punch_time = rp.punched_at AND d.duplicate_rank = rp.duplicate_rank
```

**After**: remove the rank from the join.

```sql
    LEFT JOIN ranked_delete d
      ON d.employee_id = rp.employee_id AND d.direction = rp.direction
     AND d.punch_time = rp.punched_at
```

**How it works:** the README says the doubled swipe is the same swipe, so it is one event with two ids. Any delete for that person, direction and minute removes every copy.

**Proof** `[estimate]`: cells 99.4% without it, 100% with it.

## 7. Pairing by counting (fix F)

**Your code, `dag.sql` 759-764, 783-791 and 802-817:** a shift starts at an IN only when there is no earlier IN or the gap from the last close is over 3 hours (a shift with no close at all never ends). Inside a shift the k-th close is paired with the k-th IN (`c.in_number = i.in_count`), not with the swipe before it.

**Gold, `gold_submit.sql` 202:** `WHERE d = 'OUT' AND pd = 'IN'`: each OUT closes the swipe right before it, and shifts are cut by the gap after the last paired OUT.

**Example input:** `IN 11-16 08:27`, `IN 11-16 17:36` (pressed again, never fixed), then `IN 11-23 08:00`, `OUT 11-23 16:00`.

- **Your behavior:** nothing ever closes the first shift, so the OUT of 11-23 is paired with the IN of 11-16: 175.55 h in the first week, 0 hours in the second `[estimate]`.
- **Gold behavior:** the OUT pairs with the IN right before it: 0 hours and 2 unpaired in the first week, 8.00 h in the second. This is what the replacement below gives.

**Why it matters:** the README says pairing by counting puts every later punch with the wrong partner, and "a punch with no partner" covers 19.7% of tables (50% recovered) `[measured]`. On my synthetic month the effect is small (0.1 points), because it needs an orphan IN before an employee's first close. I list it as a risk, not as a measured loss.

**Before** (`dag.sql` 808-817):

```sql
paired_intervals AS (
    SELECT i.employee_id, i.shift_start_event_ms AS shift_start_ms,
           c.close_ms - i.event_ms AS paid_ms
    FROM shift_events i
    JOIN paired_closes c
      ON c.employee_id = i.employee_id AND c.shift_id = i.shift_id
     AND c.in_number = i.in_count
    WHERE i.direction = 'IN' AND i.shift_start_event_ms IS NOT NULL
      AND c.close_ms >= i.event_ms AND c.close_ms - i.event_ms > 0
),
```

**After**: `shift_events` only orders the swipes and looks at the neighbors, and `timecards` finds pairs, shifts and unpaired swipes from that. Everything from `unpaired_by_week` down stays as you wrote it, except `weekly_keys` reads `paid_hours_by_week` instead of `shift_start_weeks`.

```sql
-- task: shift_events
WITH ordered AS (
    SELECT *,
        CAST(strftime('%s', event_at) AS INTEGER) * 1000
            + CAST(substr(event_at, 21, 3) AS INTEGER) AS event_ms,
        ROW_NUMBER() OVER (
            PARTITION BY employee_id
            ORDER BY event_at, CASE WHEN direction = 'IN' THEN 1 ELSE 2 END,
                     event_source, event_id) AS event_order
    FROM punch_events
)
SELECT employee_id, event_id, direction, event_at, event_ms,
       LAG(direction)  OVER w AS prev_dir,
       LAG(event_ms)   OVER w AS prev_ms,
       LEAD(direction) OVER w AS next_dir
FROM ordered
WINDOW w AS (PARTITION BY employee_id ORDER BY event_order);
```

```sql
-- task: timecards (first CTEs; the rest is yours)
WITH paired_intervals AS (
    SELECT employee_id, prev_ms AS in_ms, event_ms AS out_ms
    FROM shift_events
    WHERE direction = 'OUT' AND prev_dir = 'IN'
),
pairs_with_prev_out AS (
    SELECT *, LAG(out_ms) OVER (PARTITION BY employee_id ORDER BY in_ms) AS prev_out_ms
    FROM paired_intervals
),
pairs_with_shift AS (
    SELECT *, SUM(CASE WHEN prev_out_ms IS NULL OR in_ms - prev_out_ms > 10800000 THEN 1 ELSE 0 END)
              OVER (PARTITION BY employee_id ORDER BY in_ms
                    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS shift_id
    FROM pairs_with_prev_out
),
shift_totals AS (
    SELECT employee_id, shift_id, MIN(in_ms) AS shift_start_ms, SUM(out_ms - in_ms) AS paid_ms
    FROM pairs_with_shift
    GROUP BY employee_id, shift_id
),
paid_hours_by_week AS (
    SELECT employee_id,
        date(date(CAST(shift_start_ms / 1000 AS INTEGER), 'unixepoch'),
             '-' || strftime('%w', date(CAST(shift_start_ms / 1000 AS INTEGER), 'unixepoch')) || ' days') AS week_start,
        SUM(paid_ms) AS paid_ms,
        COUNT(DISTINCT CASE WHEN paid_ms > 0
              THEN date(CAST(shift_start_ms / 1000 AS INTEGER), 'unixepoch') END) AS days_worked
    FROM shift_totals
    GROUP BY employee_id, week_start
),
unpaired_events AS (
    SELECT employee_id, event_at FROM shift_events
    WHERE (direction = 'IN'  AND COALESCE(next_dir, '') <> 'OUT')
       OR (direction = 'OUT' AND COALESCE(prev_dir, '') <> 'IN')
),
-- unpaired_by_week, weekly_keys (FROM paid_hours_by_week), weekly_totals, ranked_staff_rates, ... unchanged
```

**How it works:** an OUT is paired with the swipe just before it, only if that swipe is an IN. A shift is a run of pairs with less than 3 hours between one OUT and the next IN, and it belongs to the week and day of its first IN. Any swipe that is not part of a pair is counted as unpaired in the week it was punched. Overtime stays your `hours_worked - 40` rule. The task name `shift_events` no longer builds shifts; I kept it so the DAG header does not change (a rename to `ordered_events` is cleaner).

**Proof** `[estimate]`: the orphan-IN example above goes from 175.55 h to 0 h + 8.00 h. With all other fixes in, this fix moves cells from 99.9% to 100%.

## Combined result `[estimate]`

Synthetic data, 3 seeds, 1,391 employee-weeks, one clock model per employee:

| | rows built | days_worked | hours_worked | overtime_hours | unpaired_punches | hourly_rate | cells | extra rows |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Your `dag.sql` | 63% | 55% | 37% | 54% | 41% | 63% | 53.6% | 17 |
| Fixes A + G only | 90% | 87% | 59% | 79% | 64% | 90% | 79.8% | 0 |
| All seven fixes | 100% | 100% | 100% | 100% | 100% | 100% | 100.0% | 0 |
| Gold (repo copy, 2 lines repaired) | 82% | 80% | 79% | 81% | 80% | 82% | 80.7% | 15 |

The gold is below the patched version because it does not repair the company-code badge and it drops non-exempt staff `[inferred]`; it also leaves 15 extra rows in my test. 100% is the result on data I built from the README, not a promise for the real feed.

## Not compared

- **The gap to the README is not fully explained.** With my assumptions the synthetic columns land within 3-12 points of the README (days +7, overtime +8, unpaired -12). Suspects: the conditions I did not build (copied after the run began, 67.5% of tables; a clock that was offline; a night shift over 2 weeks at 6.2% of tables and 48% recovered) and the real value spellings.
- **Copied late and offline clocks:** your history tasks re-read the whole 3-night window on every run (`dag.sql` 41-44 and 258-259), so I expect them to be fine `[inferred]`. The nightly runs were not reproduced.
- **Rates:** raises keyed early and late, a lost badge and people who left HR's list were in my data and `dag.sql` handled them (no loss attributed to them) `[estimate]`. Your `rate_from <= week_start` rule matches the DOC.
- **Night shifts:** your shift week comes from the shift's first IN (`dag.sql` 834-849, `shift_start_ms`), as the DOC says; I saw no loss in my data.
- **Timestamp forms:** I only used the ISO minute and the 12-hour form from the README and the DOC. Your parsers for epoch and other forms (lines 95-139) were not exercised.

## Recommended pattern

1. Make every identifier canonical once, in the `*_history` tasks, before any dedupe or join: badge to its card number, employee id to `E` + 6 digits, direction to one of `IN`, `OUT`, `MEAL`, `BREAK`. Keep the raw value in a `*_raw` column.
2. Keep every snapshot of a source that only gives you its latest copy (`staff`), and read "first seen" with `MIN`. A merge key that overwrites the time loses who held a badge when.
3. Pair swipes by the neighbor (`LAG`/`LEAD`), not by counting.
4. Treat a pay type you do not recognize as unknown, then decide from the other columns (a rate means hourly), instead of filtering on one word.
5. Test on a synthetic feed that has every README condition. The 17-row sample returns the same 6 rows for all three versions here, with all seven problems still in your file.
