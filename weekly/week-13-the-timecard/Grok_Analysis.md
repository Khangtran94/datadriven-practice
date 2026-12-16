# Week 13 – The Timecard: dag.sql vs gold_submit.sql

**Score:** 0.4183 (#3 of 4)  
**Rows:** 1,098 of 1,670  
**Biggest column gaps:** hours_worked (36 %), overtime_hours (46 %), days_worked (48 %), unpaired_punches (53 %)

## Why the score sits in the low-40s

The submission builds a thorough multi-task cleaning pipeline and correctly handles many timestamp and direction normalizations. It loses the majority of the remaining points on four clusters of time-clock edge cases that the gold solution handles systematically:

1. Incomplete badge ownership as-of matching (leading zeros, facility codes, reuse)
2. Meal (unpaid) vs rest-break (paid) treatment
3. Shift-to-week assignment for overnight / week-boundary shifts
4. Employee-ID normalization on late edits (missing leading “E”)

## Impact ranking

| Rank | Issue | Approx. cost | Status in dag.sql |
|------|-------|--------------|-------------------|
| 1 | Badge ownership as-of (zeros, facility code, reuse) | High | Light trim; no ownership intervals |
| 2 | Meal unpaid / BREAK paid | High | Partial direction map; meals may be paid |
| 3 | Overnight & week-boundary shift assignment | Medium-High | Shift logic present but week of start day incomplete |
| 4 | Employee-ID canonicalization (E + 6 digits) | Medium | Mostly on staff; edits without “E” missed |
| 5 | Rate as-of + pay-type filter | Medium | rate_from ≤ week; strict “HOURLY” |
| 6 | Unpaired punch counting after all corrections | Medium | Present but sensitive to pairing errors |
| 7 | Late manager edits on rolling window | Low-Medium | History tasks re-read window |

---

### 1. Badge ownership as-of

**Your current code (before)** — resolved_punches / punch_events join punches to staff on a cleaned badge string without building ownership intervals:

```sql
-- simplified from resolved_punches
JOIN staff_history s ON cleaned_badge = s.badge
-- no lead(la) window to close the interval
```

**Proposed change (after)** — build badge ownership intervals the way gold does, then join punches into the interval that covers the punch timestamp:

```sql
bl AS (
  SELECT b, la, emp FROM (
    SELECT *, row_number() OVER (PARTITION BY b, la ORDER BY first_la DESC, emp DESC) AS r
    FROM bl0
  ) WHERE r = 1
),
bi AS (
  SELECT b, emp, la,
         lead(la) OVER (PARTITION BY b ORDER BY la) AS nla,
         row_number() OVER (PARTITION BY b ORDER BY la) AS k
  FROM bl
)
-- then
JOIN bi ON bi.b = pp.b
 AND (pp.ts >= bi.la OR bi.k = 1)
 AND (bi.nla IS NULL OR pp.ts < bi.nla)
```

Also apply the same badge cleaner gold uses:

```sql
nullif(ltrim(CASE WHEN b0 LIKE '%.0' THEN substr(b0,1,length(b0)-2) ELSE b0 END,
             'ABCDEFGHIJKLMNOPQRSTUVWXYZ-_#: 0'), '') AS b
```

**Explanation:** HR stores the printed number. Some clocks pad zeros or prepend a facility code. When a badge is returned and re-issued, the same number belongs to two people weeks apart. Without ownership intervals the wrong employee (or nobody) receives the hours.

**Example input:** badge `000118353` and later `118353` on two different employees; punch at 2026-11-16 09:39.  
**Your behavior:** either no match or the wrong employee.  
**Gold behavior:** ltrim strips the zeros; the as-of join assigns the punch to the employee who held the badge at that timestamp.

---

### 2. Meal unpaid / rest-break paid

**Your current code (before)** — direction canonicalization maps MEAL and BREAK, but paid-time calculation may treat every OUT–IN pair as a subtraction or may not special-case consecutive MEAL punches.

**Proposed change (after)** — gold’s mapping and filter:

```sql
e2 AS (
  SELECT emp, ts,
    CASE WHEN dir = 'MEAL' AND pdir = 'MEAL' THEN 'IN'
         WHEN dir = 'MEAL' THEN 'OUT'
         ELSE dir END AS d
  FROM e1
  WHERE dir <> 'BREAK'
    AND NOT (dir = 'IN' AND coalesce(pdir,'') = 'BREAK')
)
```

Then only pair true IN→OUT. A meal therefore subtracts its duration; a rest break disappears and the surrounding paid time is continuous.

**Explanation:** A meal is unpaid, so the OUT/IN (or MEAL pair) must remove those minutes. A paid rest break must not. Treating both the same way either over-pays meals or under-pays rest breaks — the two largest recovered-condition failures in the score report.

**Example:** IN 08:00, MEAL 12:00, MEAL 12:30, OUT 16:00.  
**Your behavior:** may pay 8 h or 7.5 h depending on mapping.  
**Gold behavior:** MEAL→OUT then MEAL→IN, paid time = 4 h + 3.5 h = 7.5 h.

---

### 3. Shift-to-week assignment (overnight / week boundary)

**Your current code (before)** — week_start is derived from the date of each event or from a shift_start that is not guaranteed to be the first IN of the continuous shift.

**Proposed change (after)** — gold assigns the whole shift to the calendar date of its earliest IN, then takes the Sunday of that date:

```sql
shifts AS (
  SELECT emp, sid, date(min(in_ts)) AS sd,
         sum(unixepoch(out_ts) - unixepoch(in_ts)) AS secs
  FROM p3 GROUP BY emp, sid
),
sw AS (
  SELECT emp, date(sd, '-' || strftime('%w', sd) || ' days') AS wk, sd, secs
  FROM shifts
)
```

**Explanation:** A night shift that starts Saturday 22:00 and ends Sunday 06:00 belongs entirely to the week that started the previous Sunday. Splitting by calendar day (or by each punch’s date) puts hours in the wrong week or creates unpaired punches on both sides.

---

### 4. Employee-ID canonicalization on edits

**Your current code (before)** — staff_history may pad numeric IDs, but timecard_edits_history keeps the raw employee_id. An edit written as `315595` never matches `E315595`.

**Proposed change (after)**:

```sql
CASE WHEN e0 NOT GLOB '*[^0-9]*' AND e0 <> ''
     THEN 'E' || printf('%06d', CAST(e0 AS INTEGER))
     ELSE e0 END AS emp
```

Apply the same expression in both staff_history and the edits path.

**Explanation:** Older timekeeping sites still emit the bare 6-digit payroll number. Without the leading “E” the manager’s late corrections are dropped and the unpaired count (and hours) stay wrong.

---

### Recommended pattern skeleton

```sql
/* dag.yml
   punches_history, timecard_edits_history, staff_history (incremental)
   + final table timecards
*/

-- history: light cleaning + badge/emp normalizers + timestamp parsers
-- timecards:
WITH sh AS ( … badge ltrim + emp pad … ),
bi AS ( badge ownership intervals ),
pp AS ( punch timestamp + direction map ),
pm AS ( punches joined to bi ),
ed AS ( edits with same emp pad + last-edit-wins ),
ev AS ( punches ∪ added edits, minus deleted ),
e2 AS ( MEAL→OUT/IN, drop BREAK ),
pairs AS ( sequential IN–OUT ),
shifts AS ( new shift after >3 h gap; week of min(in_ts) ),
rt AS ( rate as-of on week_start )
SELECT … WHERE pt LIKE 'h%'
  AND week_start BETWEEN '2026-11-15' AND '2026-12-06'
```

Implementing the four changes above recovers the bulk of the missing hours, days, and unpaired-punch points. Remaining losses are mostly the long tail of 12-hour-clock and offline-clock edge cases already covered by the gold parsers.
