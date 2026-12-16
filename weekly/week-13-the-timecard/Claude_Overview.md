---
week: 13
folder: week-13-the-timecard
title: The Timecard
format: sql
domain: Workforce / Warehouse payroll - weekly timecards from badge punches
difficulty: 5
yoe_problem: 6-8
yoe_you: 4-6 (medium)
yoe_gold: 5-8
confidence_you: medium
score: 0.4183
rank: 3/4
analysis: yes
---

# Week 13: The Timecard - Problem overview

SQL DAG · score 0.4183, rank #3 of 4 `[measured]` · analysis of your submission: [Claude_Analysis.md](./Claude_Analysis.md)

## 1. The problem in one paragraph

A company runs warehouses. Hourly staff swipe a badge at a time clock when they start work, when they stop, and around their meal break. Payroll needs **1 clean row per employee per week** for the 4 weeks from 2026-11-15 to 2026-12-12: days worked, hours worked, overtime, the punches still waiting for a partner, and the hourly rate. Three raw tables feed it: `punches` (a row for every swipe, kept 3 nights), `timecard_edits` (a row each time a manager adds a forgotten punch or deletes a mistaken one, kept 3 nights) and `staff` (a nightly snapshot of everyone on the payroll with badge and pay rate, **latest copy only**). You write the DAG. The hard part: the clock writes only a badge, in 3 formats and 3 sets of buttons, while payroll needs a person, a paid interval and a rate in force on the Sunday that starts the week. Everything about a person who left, a badge that was handed to someone else, or a rate before a raise is only in the snapshots you kept yourself.

## 2. Domain and real-world context

**Time and attendance for hourly labor.** Payroll turns swipes into paid time: an unpaid meal stops the clock, a rest break does not, a shift that crosses midnight belongs to the day it started, and overtime is counted per week above 40 hours. Real data engineers in workforce management meet exactly this: clocks bought over 10 years that write badges and times differently, managers correcting the log days later, HR re-issuing badges, and raises keyed in before or after they take effect. A wrong `hours_worked` is a wrong paycheck, and a missing row is a person who is not paid.

## 3. Difficulty: 5/5

| Measured | Value |
|---|---|
| Data conditions listed in the README | 22 `[measured]` |
| Tasks in your DAG | 7 (3 history + 4 steps) `[measured]`; the gold uses 4 (3 history + 1 final table) `[measured]` |
| Raw input tables | 3, from 3 systems (clocks, timekeeping app, HR) `[measured]` |
| Output columns / expected rows | 7 columns; 1,670 rows, 1,098 built `[measured]` |
| Hard constraints | each task is 1 `SELECT`; only 3 nights of punches and edits are kept; `staff` holds only the latest snapshot; 512 MB and 10 minutes for 28 nightly runs `[measured]` |
| Hidden requirement | keep every snapshot yourself, make badge and person canonical once, then pair swipes in time order `[inferred]` |

Why 5: it joins a history problem (3-night retention, an overwritten snapshot), identity repair (a badge in 3 forms, a badge with 2 owners, a lost badge, an edit id without the `E`), event pairing (meal, rest break, doubled swipes, forgotten and extra punches, shifts past midnight and across weeks) and a time-aware rate lookup (raise keyed early or late). It is not harder because it lists 22 conditions; it is harder because they interact in one employee-week.

## 4. Problems the data throws at you

1. **Badge in other shapes.** Zeros in front (24.3%), a company code in front (11.9%), a badge with a second owner (12.9%), a lost badge with a new number (8.8%).
2. **Meals and breaks.** A meal in the middle (80.6%), `MEAL_OUT`/`MEAL_IN` (30.4%), a paid rest break (37.2%).
3. **Time and shifts.** 12-hour clock text (19.8%), a shift past midnight (17.8%), a night shift over 2 weeks (6.2%).
4. **Wrong or missing punches.** The same swipe twice (30%), a punch with no partner (19.7%), IN pressed on the way out (13.8%), a punch struck out later (14.8%), put in by hand days later (26.6%).
5. **People and pay.** No longer on HR's list (11.6%), non-exempt with a rate (6.2%), a raise keyed early (7.5%) or late (6.2%), an edit with no `E` on the id (4.4%).
6. **Late data.** Copied after the run began (67.5%), a clock that was offline (5.6%).

## 5. Data-engineering concepts to know

| Concept | What it means in this problem | Search keywords |
|---|---|---|
| Incremental model + merge | Keep every punch, edit and snapshot across runs | `incremental materialization`, `MERGE / upsert`, `unique key` |
| Short-retention source | Punches expire after 3 nights, so copy them every night | `retention`, `append-only history` |
| Canonical identifier | One spelling of a badge and of an employee | `data normalization`, `surrogate key` |
| Slowly changing dimension | Who held a badge, and which rate applied, at a point in time | `SCD type 2`, `as-of join`, `first seen` |
| Event pairing | Match each OUT with the IN right before it | `lag() / lead()`, `sessionization` |
| Gaps and islands | A new shift starts after a 3-hour gap | `window functions`, `running sum of flags` |
| Idempotent corrections | Add and delete edits applied once, in order | `row_number() over (partition by)`, `anti-join` |
| Defensive parsing | A bad time or label must give NULL, not fail the task | `try_cast`, `data quality checks` |

A short example of pairing by the neighbor instead of by counting:
```sql
SELECT employee_id, prev_ms AS in_ms, event_ms AS out_ms
FROM events                          -- with LAG(direction) and LAG(event_ms) per employee
WHERE direction = 'OUT' AND prev_dir = 'IN'
```
Counting the k-th IN with the k-th OUT breaks as soon as one swipe has no partner; every later pair of the week is shifted.

## 6. Estimated years of experience (YoE)

| | Range | Confidence | Deciding evidence |
|---|---|---|---|
| What the problem needs | **6-8 years** | medium | history with 3-night retention and an overwritten snapshot, badge reuse as of a point in time, event pairing with meal and break rules, shifts across midnight and weeks, time-aware rate lookup, 22 interacting conditions |
| Your code (`dag.sql`) | **4-6 years** | medium | history tasks with merge keys (L8-22), version rank by load stamp (L232-245), badge owner by load time (L664-692), delete-versus-swipe ranking (L695-718), window-based shift counters (L737-799), week and rate logic (L834-923) |
| Gold code (`gold_submit.sql`) | **5-8 years** | medium | badge normalization on both sides (L55, L121), assignment periods from every snapshot (L67-87), edit resolution per minute (L141-183), meal alternation (L188-194), pairing by neighbor (L200-202) |

- `dag.sql` has a sound structure and handles raises, left staff, night shifts and the 12-hour clock. The gap to the gold is **how many forms of a badge it accepts, how it reads meal swipes, and how it keeps who held a badge**.
- Caveat: these numbers describe the level of the problem / the code, not a person. The gold is a top result, possibly refined against platform feedback, and it has blind spots of its own (the company-code badge, non-exempt staff; see the analysis).

## 7. Common traps

- **A join on an unnormalized key.** Sign: `s.badge = p.badge` where one side may be `118353`, `00118353` or `1825689169`.
- **A merge key that overwrites the time.** Sign: `PARTITION BY employee_id, rate_from, badge ORDER BY _loaded_at DESC`, then `_loaded_at <= punched_at` to decide who held the badge.
- **A filter on one word.** Sign: `pay_type = 'HOURLY'` when newer HR rows say `non-exempt` and still carry a rate.
- **Labels that need a suffix.** Sign: an alias list with `MEAL` and `BREAK` but not `MEAL_OUT`, so the swipe becomes `NULL` and the meal is paid.
- **Pairing by counting.** Sign: `c.in_number = i.in_count`; one swipe without a partner moves every later pair.
- **A sample that proves nothing.** Sign: the 17-row sample returns the 6 expected rows while the file still loses over half the real rows.

## 8. Mindset difference (you vs gold)

Your file builds the right shape and gets the hard time logic (night shifts, raises, left staff) mostly right. The gold **makes the badge and the person canonical before it joins**, keeps the time each person first held a badge, and treats a meal as an unpaid gap. Your DAG trusts each key as it arrives, joins on the exact text of the badge, overwrites the snapshot time, and treats `MEAL_OUT` as nothing, so a clock with an 8-digit or company-code badge loses a person's whole week, and a clock with meal buttons pays the meal. The specific lines, the Before/After code and the test figures are in [Claude_Analysis.md](./Claude_Analysis.md).

## 9. Matching interview questions

1. **(mid)** The clock writes `00118353` and HR has `118353`. Where do you fix it, and how? *Hint: once, in the history task; cast to integer to drop the zeros.*
2. **(mid)** A shift is IN 08:00, OUT 12:00, IN 12:30, OUT 16:30. How many paid hours? *Hint: pair each OUT with the IN before it: 4 + 4 = 8.*
3. **(senior)** A reader hands over `1825689169` for card `118353`. What is the rule? *Hint: the card number is the low 20 bits, so take the remainder by 1,048,576.*
4. **(senior)** HR gives a badge back and hires someone new with it two weeks later. A source keeps only today's snapshot. How do you decide who swiped? *Hint: keep every nightly snapshot and use the first time each person appeared.*
5. **(senior)** A night shift starts Saturday 22:00 and ends Sunday 06:00. Which week gets the hours? *Hint: the week of the first IN.*
6. **(mid)** A manager deletes a punch that the clock wrote twice. What should remain? *Hint: nothing; the doubled swipe is one event.*
7. **(senior)** A raise is keyed in a week before it starts. Which rate applies to the week before the date? *Hint: the one from the earlier snapshots; the rate whose date has come.*

## 10. Learning path

**Order of study:** (1) one canonical form per identifier → (2) history and merge → (3) pairing with `LAG`/`LEAD` → (4) shifts with a gap rule → (5) as-of lookups for badge owner and rate.

**Exercise 1 - Badge zoo (30 min).** Make a column with `118353`, `00118353` and `1825689169`. Turn all three into one value. *Self-check:* the three give 1 badge.

**Exercise 2 - Pair the swipes (45 min).** Write the swipes IN 08:00, MEAL 12:00, MEAL 12:30, OUT 16:30 for one person. Turn `MEAL` into OUT and IN and pair them. *Self-check:* 8.00 hours, 0 unpaired.

**Exercise 3 - Who held the badge (45-60 min).** Write 6 nightly snapshots where badge `386880` moves from one person to another on night 4. Take the first night each person appears, then assign swipes from nights 2 and 5. *Self-check:* the night-2 swipe goes to the first person, the night-5 swipe to the second.

## 11. Links

- Analysis of your submission: [Claude_Analysis.md](./Claude_Analysis.md)
- Challenge on the platform: [The Gauntlet - Week 13](https://datadriven.io/community/week-13)
