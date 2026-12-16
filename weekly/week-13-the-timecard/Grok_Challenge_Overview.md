# Week 13 – The Timecard: Challenge Overview

**One-sentence verdict:** Hard SQL/DAG challenge (target 3–5 YoE) that forces badge ownership as-of matching, unpaid meal vs paid rest-break handling, overnight/multi-week shift assignment, and late manager edits on a warehouse hourly-payroll table.

## Domain & context

Warehouse operations company. Hourly staff swipe a badge at a time clock when they start, stop, and take meal/rest breaks. Payroll needs one clean row per employee per week (days worked, hours, overtime, unpaired punches, hourly rate) for the four weeks from 2026-11-15 to 2026-12-12. Raw inputs are:

- `punches` — every badge swipe (IN/OUT/MEAL/BREAK); one file per day, only last 3 nights retained
- `timecard_edits` — manager-added or deleted punches (days later); same 3-night retention
- `staff` — nightly HR snapshot of employee_id, badge, pay_type, hourly_rate, rate_from; only latest kept

Clocks are mixed generations with different formats; badges are reused; raises are keyed early or late; people leave and reappear on later snapshots.

## Core data-engineering problems

1. Badge numbers arrive with leading zeros, facility codes (mod 1 048 576), or prefixes; they must match the numeric badge HR stores.
2. The same badge is later given to a new hire; ownership is an as-of interval from successive staff snapshots.
3. An unpaid meal is an OUT+IN pair in the middle of a shift (or MEAL punches); paid rest breaks (BREAK) must not subtract time.
4. Pairing is sequential IN→OUT; a punch without a partner pays nothing and is counted as unpaired. Counting by position (1st with 2nd) breaks after any missing punch.
5. Night shifts that cross midnight or the week boundary belong entirely to the day/week the shift started.
6. Manager edits (add/delete) arrive days later and must apply to the correct employee even when the edit_id lacks the leading “E”.
7. Rate in effect on the week’s first day is the latest rate_from ≤ week_start that was known at the time (or the first future rate if none yet).
8. Only non-exempt / hourly staff produce rows; “hourly” vs “non-exempt” wording and missing rates must be handled.
9. Late copy jobs and offline clocks mean a day’s punches may first appear on a later run; history must retain the rolling 3-night window.
10. 12-hour-clock timestamps (11/16/2026 07:58 AM) and mixed epoch/ISO formats must parse to a comparable timeline.

## Concepts you must master

| Concept | Why it appears |
|---------|----------------|
| Badge / employee-ID canonicalization | Leading zeros, facility codes, missing “E”, .0 suffixes |
| As-of / interval join on badge ownership | Badge reuse across employees |
| Sequential pairing + 3-hour gap rule | Correct IN–OUT pairs; new shift after long gap |
| Meal vs rest-break semantics | Unpaid meals subtract; paid breaks do not |
| Shift-to-week assignment (start day) | Overnight and week-boundary shifts |
| Late-arriving edits + incremental history | Manager corrections after the source file is gone |
| Rate SCD / as-of on rate_from | Raises keyed early or late |
| Multi-format timestamp parsing | 12-hour clocks, unix epochs, packed digits |
| Pay-type filter + null-as-text cleaning | Only hourly staff; common null markers |

## Difficulty & experience estimate

| Artifact | Level | Estimated YoE | Rationale |
|----------|-------|---------------|-----------|
| Problem statement (README) | Hard | 3–5 | Dense set of real time-clock edge cases (meals, badge reuse, late edits, overnight shifts, mixed formats) |
| Your submission (`dag.sql`) | Medium | 2–3 | Comprehensive cleaning + multi-task architecture; incomplete badge ownership, meal/break handling, and week-boundary logic |
| Reference solution (`gold_submit.sql`) | Hard | 3–5+ | Compact but complete: badge as-of intervals, meal→OUT/IN mapping, BREAK exclusion, start-day week assignment, rate as-of |

## Skill map

- **Primary:** badge ownership as-of, sequential punch pairing with gap rule, meal vs break semantics, shift-to-week assignment
- **Secondary:** multi-format timestamp / direction normalization, late-edit application, rate SCD, incremental history of rolling windows
- **Can defer:** exhaustive null-marker lists beyond the gold set

## Learning path

1. Build a small series of punches for one employee that includes a meal pair and a rest break; verify paid hours ignore the meal but keep the break.
2. Simulate badge reuse: two staff snapshots for the same badge number, different employees; confirm punches join the correct owner by timestamp.
3. Create an overnight shift that starts on Saturday night and ends Sunday morning; confirm the whole shift lands in the starting week.

## How this pairs with Grok_Analysis.md

Grok_Analysis.md walks through the concrete gaps between `dag.sql` and `gold_submit.sql` (badge ownership, meal/break treatment, week-boundary shifts, employee-ID normalization) with before/after SQL and example inputs. This overview explains *why* those gaps exist in the warehouse timekeeping domain.
