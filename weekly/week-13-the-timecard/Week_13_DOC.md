# Week 13 - The Timecard

Hourly staff swipe a badge at the door when they start work and when they stop. Payroll needs to know what each week came to.

### The challenge

You're a data engineer at a company that runs warehouses. Hourly staff swipe a badge at a time clock when they start work, when they stop, and around their meal break. Payroll needs 1 clean row per employee per week: the days and hours worked, the overtime, the punches still waiting for a partner, and the hourly rate. The time clocks provide punches, a log with a row for every swipe. The timekeeping app provides timecard_edits, a log with a row each time a manager adds a punch someone forgot or deletes one made by mistake. The HR system provides staff, a nightly snapshot of everyone on the payroll with their badge and pay rate. Write the DAG that builds payroll's table for the 4 weeks from 2026-11-15 to 2026-12-12.

### The mess

The clocks are 3 models bought over 10 years, each with its own buttons and formats. A clock that loses its network sends its punches when it is back. People forget to punch or press the wrong button, and a manager fixes it days later. HR hands a returned badge out again. Raises are keyed in before or after the day they start. The copy job was patched under pressure more than once.

## 1) Raw tables

There are 3 raw tables, landed by a nightly copy job. Full size is about 50,000 rows: 36,657 `punches`, 960 `timecard_edits`, and 12,400 `staff`. Each table carries the types documented by the workforce systems team.

#### A. SOURCE INVENTORY — TABLE RETENTION AND SAMPLE COUNTS

| Table | Contents and retention | Full-table rows | Sample rows |
|---|---|---:|---:|
| punches | A log with a row for every badge swipe at a time clock; 1 file per day, copied the next morning; only the last 3 nights are kept. | 36,657 | 17 |
| timecard_edits | A log with a row each time a manager adds or deletes a punch on a timecard; 1 file per day, copied the next morning; only the last 3 nights are kept. | 960 | 1 |
| staff | A nightly snapshot of everyone on the payroll; only the latest copy is kept. | 12,400 | 28 |

### punches

A log with a row for every badge swipe at a time clock. One file is produced per day and copied the next morning. Only the last 3 nights are retained.

| Column | Type | Description |
|---|---|---|
| punch_id | TEXT | The clock's id for the swipe. |
| clock_id | TEXT | The clock, for example `C-014`. |
| badge | TEXT | The badge that was swiped, as the clock's reader gives it. |
| direction | TEXT | `IN` or `OUT`; newest clocks also log `MEAL` and `BREAK` punches. |
| punched_at | TEXT | When the badge was swiped, UTC. |
| _batch_id | TEXT | The day of the punches in the file. |
| _loaded_at | TEXT | When the copy job loaded the file, UTC. |

| punch_id | clock_id | badge | direction | punched_at | _batch_id | _loaded_at |
|---|---|---|---|---|---|---|
| p326cfc6a8e | C-004 | 219372 | IN | 2026-11-15 22:09 | 2026-11-15 | 2026-11-16 10:02:33+00 |
| pad44afc747 | C-002 | 118551 | IN | 11/16/2026 06:59 AM | 2026-11-16 | 2026-11-17 04:39:41+00 |
| p1c419a3ca2 | C-002 | 118551 | OUT | 11/16/2026 10:41 AM | 2026-11-16 | 2026-11-17 04:39:41+00 |
| p87e053554c | C-002 | 118551 | IN | 11/16/2026 11:44 AM | 2026-11-16 | 2026-11-17 04:39:41+00 |
| p86ca3a34ee | C-004 | 219372 | OUT | 2026-11-16 06:05 | 2026-11-16 | 2026-11-17 04:39:41+00 |
| p22ebdf7363 | C-004 | 219372 | IN | 2026-11-16 22:08 | 2026-11-16 | 2026-11-17 04:39:41+00 |
| p7fb554d61a | C-005 | 228974 | IN | 2026-11-16 08:24 | 2026-11-16 | 2026-11-17 04:39:41+00 |
| pa7cb72c479 | C-005 | 228974 | OUT | 2026-11-16 16:51 | 2026-11-16 | 2026-11-17 04:39:41+00 |
| p07d9427dbd | C-013 | 569845 | IN | 2026-11-16 08:39 | 2026-11-16 | 2026-11-17 04:39:41+00 |
| pbf58a417b5 | C-013 | 569845 | OUT | 2026-11-16 14:19 | 2026-11-16 | 2026-11-17 04:39:41+00 |
| p2d517fe64d | C-025 | 137557 | IN | 2026-11-16 09:02 | 2026-11-16 | 2026-11-17 04:39:41+00 |
| p4c118b779c | C-025 | 118353 | IN | 2026-11-16 09:39 | 2026-11-16 | 2026-11-17 04:39:41+00 |
| p58f5dc5583 | C-025 | 118353 | OUT | 2026-11-16 14:37 | 2026-11-16 | 2026-11-17 04:39:41+00 |
| pd49b047814 | C-025 | 137557 | OUT | 2026-11-16 17:57 | 2026-11-16 | 2026-11-17 04:39:41+00 |
| pc4286a20ae | C-026 | 185567 | IN | 2026-11-16 08:23 | 2026-11-16 | 2026-11-17 04:39:41+00 |
| p02fe03a7b0 | C-026 | 185567 | OUT | 2026-11-16 13:44 | 2026-11-16 | 2026-11-17 04:39:41+00 |
| p9cf654eda4 | C-026 | 185567 | OUT | 2026-11-16 13:44 | 2026-11-16 | 2026-11-17 04:39:41+00 |

The sample has 17 `punches` rows.

### timecard_edits

A log with a row each time a manager adds or deletes a punch on a timecard. One file is produced per day and copied the next morning. Only the last 3 nights are retained.

| Column | Type | Description |
|---|---|---|
| edit_id | TEXT | The app's id for the edit. |
| employee_id | TEXT | Whose timecard was edited. |
| action | TEXT | `add` or `delete`. |
| direction | TEXT | `IN` or `OUT`. |
| punch_time | TEXT | The time of the punch added or deleted, UTC. |
| entered_at | TEXT | When the manager made the edit, UTC. |
| _batch_id | TEXT | The day of the edits in the file. |
| _loaded_at | TEXT | When the copy job loaded the file, UTC. |

| edit_id | employee_id | action | direction | punch_time | entered_at | _batch_id | _loaded_at |
|---|---|---|---|---|---|---|---|
| e140e403db0 | E315595 | add | OUT | 2026-11-16 15:32 | 2026-11-17 17:04:50 | 2026-11-17 | 2026-11-18 05:19:27+00 |

The sample has 1 `timecard_edits` row.

### staff

A nightly snapshot of everyone on the payroll. Only the latest copy is retained.

| Column | Type | Description |
|---|---|---|
| employee_id | TEXT | HR's id for the person: `E` followed by 6 digits. |
| badge | TEXT | The number of the badge they hold. |
| pay_type | TEXT | `hourly` or `salaried`. |
| hourly_rate | TEXT | Dollars an hour; empty for salaried staff. |
| rate_from | TEXT | The date the rate takes effect. |
| _loaded_at | TEXT | When the snapshot was taken, UTC. |

| employee_id | badge | pay_type | hourly_rate | rate_from | _loaded_at |
|---|---|---|---|---|---|
| E115233 | 118353 | hourly | 19.75 | 2026-03-08 | 2026-11-15 03:44:32+00 |
| E146909 | 137557 | hourly | 23.50 | 2026-02-08 | 2026-11-15 03:44:32+00 |
| E159981 | 569845 | hourly | 20.50 | 2026-05-10 | 2026-11-15 03:44:32+00 |
| E226099 | 185567 | hourly | 28.00 | 2026-09-06 | 2026-11-15 03:44:32+00 |
| E315595 | 118551 | hourly | 28.00 | 2026-08-23 | 2026-11-15 03:44:32+00 |
| E481894 | 219372 | hourly | 20.50 | 2026-03-22 | 2026-11-15 03:44:32+00 |
| E497732 | 228974 | salaried | NULL | 2025-09-21 | 2026-11-15 03:44:32+00 |
| E115233 | 118353 | hourly | 19.75 | 2026-03-08 | 2026-11-16 04:09:21+00 |
| E146909 | 137557 | hourly | 23.50 | 2026-02-08 | 2026-11-16 04:09:21+00 |
| E159981 | 569845 | hourly | 20.50 | 2026-05-10 | 2026-11-16 04:09:21+00 |
| E226099 | 185567 | hourly | 28.00 | 2026-09-06 | 2026-11-16 04:09:21+00 |
| E315595 | 118551 | hourly | 28.00 | 2026-08-23 | 2026-11-16 04:09:21+00 |
| E481894 | 219372 | hourly | 20.50 | 2026-03-22 | 2026-11-16 04:09:21+00 |
| E497732 | 228974 | salaried | NULL | 2025-09-21 | 2026-11-16 04:09:21+00 |
| E115233 | 118353 | hourly | 19.75 | 2026-03-08 | 2026-11-17 03:30:08+00 |
| E146909 | 137557 | hourly | 23.50 | 2026-02-08 | 2026-11-17 03:30:08+00 |
| E159981 | 569845 | hourly | 20.50 | 2026-05-10 | 2026-11-17 03:30:08+00 |
| E226099 | 185567 | hourly | 28.00 | 2026-09-06 | 2026-11-17 03:30:08+00 |
| E315595 | 118551 | hourly | 28.00 | 2026-08-23 | 2026-11-17 03:30:08+00 |
| E481894 | 219372 | hourly | 20.50 | 2026-03-22 | 2026-11-17 03:30:08+00 |
| E497732 | 228974 | salaried | NULL | 2025-09-21 | 2026-11-17 03:30:08+00 |
| E115233 | 118353 | hourly | 19.75 | 2026-03-08 | 2026-11-18 03:34:57+00 |
| E146909 | 137557 | hourly | 23.50 | 2026-02-08 | 2026-11-18 03:34:57+00 |
| E159981 | 569845 | hourly | 20.50 | 2026-05-10 | 2026-11-18 03:34:57+00 |
| E226099 | 185567 | hourly | 28.00 | 2026-09-06 | 2026-11-18 03:34:57+00 |
| E315595 | 118551 | hourly | 28.00 | 2026-08-23 | 2026-11-18 03:34:57+00 |
| E481894 | 219372 | hourly | 20.50 | 2026-03-22 | 2026-11-18 03:34:57+00 |
| E497732 | 228974 | salaried | NULL | 2025-09-21 | 2026-11-18 03:34:57+00 |

The sample has 28 `staff` rows.

## 2) Target table: timecards

The target table has exactly these columns:

| column | type | constraints | meaning |
|---|---|---|---|
| employee_id | TEXT | KEY, not null | Whoever HR showed holding the badge when it was swiped. Only hourly staff have rows; a badge HR never listed is nobody. HR hands a returned badge to a later new hire. |
| week_start | TEXT | KEY, not null | The Sunday that starts the week, for example `2026-11-15`. |
| days_worked | INTEGER | not null | Days on which a shift with paid hours starts. |
| hours_worked | NUMERIC | not null | Paid time from each IN to the OUT that closes it, in hours rounded to 2 decimals. |
| overtime_hours | NUMERIC | not null | Hours worked over 40 in the week; `0.00` when there are none. |
| unpaired_punches | INTEGER | not null | Punches left without a partner after all corrections. |
| hourly_rate | NUMERIC | not null | The hourly rate in effect on the week's first day. |

One target row is required per `employee_id` and `week_start` pair.

| employee_id | week_start | days_worked | hours_worked | overtime_hours | unpaired_punches | hourly_rate |
|---|---|---:|---:|---:|---:|---:|
| E115233 | 2026-11-15 | 1 | 4.97 | 0.00 | 0 | 19.75 |
| E146909 | 2026-11-15 | 1 | 8.92 | 0.00 | 0 | 23.50 |
| E159981 | 2026-11-15 | 1 | 5.67 | 0.00 | 0 | 20.50 |
| E226099 | 2026-11-15 | 1 | 5.35 | 0.00 | 0 | 28.00 |
| E315595 | 2026-11-15 | 1 | 7.50 | 0.00 | 0 | 28.00 |
| E481894 | 2026-11-15 | 1 | 7.93 | 0.00 | 1 | 20.50 |

The expected target row count is 6.

## 3) Notes

- An OUT closes the IN immediately before it. A punch without a partner counts no hours.
- A meal break is unpaid, while a rest break is paid.
- The newest clocks can log `MEAL` and `BREAK` directions.
- A punch added by a manager counts like a swipe; a punch deleted by a manager never existed.
- A week runs Sunday through Saturday, and all dates and days are UTC.
- A shift belongs to the week and day in which it starts.
- If an IN occurs more than 3 hours after the last OUT, it starts a new shift.
- A shift contributes a worked day only when it has paid hours.
- Hours are rounded to 2 decimals.
- Overtime is the amount worked above 40 hours in the week.
- Unpaired punches belong to the week in which they were punched.
- The rate in effect on the week's first day applies, based on `rate_from`, regardless of when the raise was keyed.
- Badge reuse is resolved to the employee holding the badge when the punch occurred.
- Only hourly staff receive target rows.

### History normalization

- Text cleanup trims spaces, tabs, carriage returns, and line feeds. Common null markers such as `N/A`, `undefined`, `-`, and `?` normalize to `NULL`.
- Raw action, direction, timestamp, and pay-type values are retained in the corresponding `*_raw` columns where exposed.
- `pay_type` is restricted to `HOURLY` or `SALARIED`. The history query maps only the explicit aliases in `staff_history.sql`; unrecognized values remain `NULL`.

## 4) Expected sample output

- `punches`: 17 sample input rows.
- `timecard_edits`: 1 sample input row.
- `staff`: 28 sample input rows.
- `timecards`: 6 expected target rows.

The detailed expected target rows are listed only in Section 2.

## 5) The schedule

- Data window: 2026-11-15 through 2026-12-12, with the schedule window from 2026-11-15 06:00:00 to 2026-12-13 06:00:00 UTC.
- 28 nightly DAG runs, one at 06:00 UTC on each night from 2026-11-15 to 2026-12-12. The cron is `0 6 * * *`.
- Logical date `{{ ds }}` is the day on which the nightly data interval starts.
- Runs execute oldest first.
- `punches` and `timecard_edits` retain the last 3 nights at each run. `staff` retains only the latest nightly snapshot.
- The full schedule is expected to process about 50,000 raw rows.
- Memory budget: 512 MB for the whole schedule.
- Runtime cap: 10 minutes for the whole schedule.
- SQL is accepted across supported SQL dialects. Window functions, CTEs, JSON functions, date functions, and shared dialect functions are available.
- The starter DAG has `punches_history`, `timecard_edits_history`, and `staff_history` incremental tasks feeding a table `timecards`.
