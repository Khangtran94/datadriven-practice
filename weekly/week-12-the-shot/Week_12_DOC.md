# The Shot

Every machine on the factory floor keeps a running count of what it makes. Planning needs to know what each job produced.

### The challenge

You're a data engineer at a company that molds plastic parts. A machine closes a mold, fills it with plastic and opens it again: 1 cycle, called a shot, makes 1 part in each hollow of the mold, called a cavity. Planning needs 1 clean row per job, a run of 1 part: its shots, the parts it made, the scrap, when it started and how long it ran. The machine controllers provide shot_counts, a log of each machine's shot counter, read every 2 hours and whenever the job on the machine changes. The quality tablets provide scrap_tickets, a log with a row each time an operator books scrap against a job. The planning system provides jobs, a nightly snapshot of the jobs on the floor. Write the DAG that builds planning's table of the jobs run from November 6, 2026 to December 5, 2026.

### The mess

Each plant had its own contractor, and some are replacing their data collectors. A controller that loses power starts over, and a busy one does not reply. Operators key a job in late, and the shift lead fixes the log next day. A job set aside for a rush order goes back on where a machine is free. Scrap is counted or weighed, and quality sorts it again later. The copy job was patched in a hurry.

## 1) Raw tables

Three raw tables are landed by a nightly copy job. Each column carries the type documented by the plant systems team.

### shot_counts

Each row is a log read for one machine every two hours and whenever the machine's job changes.

- 1 file per UTC day, copied the next morning
- Only the last 3 nights are kept
- 61,909 rows in the full table

| Column       | Type | Description |
| ------------ | ---- | ----------- |
| `machine`    | TEXT | The machine, for example `M-014` |
| `job`        | TEXT | The job keyed in at the machine; empty between jobs |
| `counter`    | TEXT | The machine's shot counter; 16-bit and resets to 0 after a controller restart |
| `quality`    | TEXT | `192` when the controller replied to the read |
| `read_at`    | TEXT | When the counter was read, UTC |
| `_batch_id`  | TEXT | The UTC day of the reads in the file |
| `_loaded_at` | TEXT | When the copy job loaded the file, UTC |

The stream sample has 17 input records.

| machine | job | counter | quality | read_at | _batch_id | _loaded_at |
| ------- | --- | ------- | ------- | ------- | --------- | ---------- |
| M-016 | J855224 | 14101 | 192 | 2026-11-06T23:49:00Z | 2026-11-06 | 2026-11-07 05:03:49+00 |
| M-031 | J983065 | 9138 | 192 | 2026-11-06T09:18:00Z | 2026-11-06 | 2026-11-07 05:03:49+00 |
| M-031 | J983065 | 10001 | 192 | 2026-11-06T10:44:00Z | 2026-11-06 | 2026-11-07 05:03:49+00 |
| M-036 | J920092 | 10364 | 192 | 2026-11-06T08:17:00Z | 2026-11-06 | 2026-11-07 05:03:49+00 |
| M-036 | J920092 | 11892 | 192 | 2026-11-06T09:36:00Z | 2026-11-06 | 2026-11-07 05:03:49+00 |
| M-038 | J141643 | 1129 | 192 | 2026-11-06T07:06:00Z | 2026-11-06 | 2026-11-07 05:03:49+00 |
| M-038 | J141643 | 1153 | 192 | 2026-11-06T07:07:00Z | 2026-11-06 | 2026-11-07 05:03:49+00 |
| M-038 | J141643 | 4542 | 192 | 2026-11-06T09:05:00Z | 2026-11-06 | 2026-11-07 05:03:49+00 |
| M-039 | J735568 | 2091 | 192 | 1793946840 | 2026-11-06 | 2026-11-07 05:03:49+00 |
| M-039 | J735568 | 2029 | 192 | 2026-11-06T06:30:00Z | 2026-11-06 | 2026-11-07 05:03:49+00 |
| M-039 | J735568 | 3955 | 192 | 2026-11-06T08:27:00Z | 2026-11-06 | 2026-11-07 05:03:49+00 |
| M-044 | NULL | 14625 | 192 | 2026-11-06T17:11:00Z | 2026-11-06 | 2026-11-07 05:03:49+00 |
| M-044 | J807218 | 14628 | 192 | 2026-11-06T17:14:00Z | 2026-11-06 | 2026-11-07 05:03:49+00 |
| M-044 | J807218 | 16393 | 192 | 2026-11-06T19:01:00Z | 2026-11-06 | 2026-11-07 05:03:49+00 |
| M-060 | J338747 | 11115 | 192 | 2026-11-06T07:11:00Z | 2026-11-06 | 2026-11-07 05:03:49+00 |
| M-060 | J338747 | 12351 | 192 | 2026-11-06T08:37:00Z | 2026-11-06 | 2026-11-07 05:03:49+00 |
| M-016 | J855224 | 14566 | 192 | 2026-11-07T00:37:00Z | 2026-11-07 | 2026-11-08 11:14:51+00 |

### scrap_tickets

Each row records when an operator books scrap against a job.

- 1 file per UTC day, copied the next morning
- Only the last 3 nights are kept
- 9,410 rows in the full table

| Column       | Type | Description |
| ------------ | ---- | ----------- |
| `ticket_id`  | TEXT | The tablet's ID for the ticket |
| `job`        | TEXT | The job the scrap is booked against |
| `qty`        | TEXT | How many parts, or how much weight |
| `unit`       | TEXT | `pcs` or `kg` |
| `booked_at`  | TEXT | When it was booked, UTC |
| `_batch_id`  | TEXT | The UTC day of the tickets in the file |
| `_loaded_at` | TEXT | When the copy job loaded the file, UTC |

The stream sample has 3 input records.

| ticket_id | job | qty | unit | booked_at | _batch_id | _loaded_at |
| --------- | --- | --- | ---- | --------- | --------- | ---------- |
| Tb81d736199 | J141643 | 2.201 | kg | 2026-11-06T09:09:36Z | 2026-11-06 | 2026-11-07 05:03:49+00 |
| Tb81d736199 | J141643 | 2.201 | kg | 2026-11-06T09:09:36Z | 2026-11-06 | 2026-11-07 05:03:49+00 |
| T9e106f0382 | J983065 | 9.814 | kg | 2026-11-06T11:22:31Z | 2026-11-06 | 2026-11-07 05:03:49+00 |

### jobs

A nightly snapshot contains the jobs on the floor.

- Only the latest copy is kept
- 28,683 rows in the full table

| Column          | Type | Description |
| --------------- | ---- | ----------- |
| `job`           | TEXT | The job number, `J` followed by 6 digits |
| `part`          | TEXT | The part number it makes |
| `cavities`      | TEXT | How many cavities of its mold are running |
| `part_weight_g` | TEXT | The weight of 1 part, in grams |
| `job_type`      | TEXT | `production` or `trial` |
| `_loaded_at`    | TEXT | When the snapshot was taken, UTC |

The stream sample has 15 input records.

| job | part | cavities | part_weight_g | job_type | _loaded_at |
| --- | ---- | -------- | ------------- | -------- | ---------- |
| J141643 | P-81162 | 1 | 6.2 | production | 2026-11-06 03:48:57+00 |
| J338747 | P-18730 | 32 | 0.8 | trial | 2026-11-06 03:48:57+00 |
| J735568 | P-90921 | 2 | 7.3 | production | 2026-11-06 03:48:57+00 |
| J807218 | P-53357 | 8 | 0.9 | production | 2026-11-06 03:48:57+00 |
| J855224 | P-84451 | 8 | 13.8 | production | 2026-11-06 03:48:57+00 |
| J920092 | P-13767 | 4 | 83.6 | production | 2026-11-06 03:48:57+00 |
| J983065 | P-55174 | 4 | 66.2 | production | 2026-11-06 03:48:57+00 |
| J141643 | P-81162 | 1 | 6.2 | production | 2026-11-07 03:51:25+00 |
| J338747 | P-18730 | 32 | 0.8 | trial | 2026-11-07 03:51:25+00 |
| J735568 | P-90921 | 2 | 7.3 | production | 2026-11-07 03:51:25+00 |
| J807218 | P-53357 | 8 | 0.9 | production | 2026-11-07 03:51:25+00 |
| J855224 | P-84451 | 8 | 13.8 | production | 2026-11-07 03:51:25+00 |
| J920092 | P-13767 | 4 | 83.6 | production | 2026-11-07 03:51:25+00 |
| J983065 | P-55174 | 4 | 66.2 | production | 2026-11-07 03:51:25+00 |
| J855224 | P-84451 | 8 | 13.8 | production | 2026-11-08 04:05:24+00 |

## 2) Target table: job_output

The target table has exactly these columns:

| Column | Documented type | Nullability / constraints |
| ------ | --------------- | ------------------------- |
| `job` | text | KEY, not null; exact job number; production jobs only |
| `part` | text | nullable; the part number the job makes |
| `shots` | int | not null; counter distance across every machine where the job ran |
| `parts_made` | int | not null; each shot times the cavities running for that shot |
| `scrap_parts` | int | not null; parts booked as scrap; 0 when none |
| `started_at` | timestamp | not null; the job's first read in UTC, ISO 8601 seconds precision |
| `run_hours` | numeric | not null; hours between counting reads, rounded to 2 decimals |

The target sample has 6 output rows:

| job | part | shots | parts_made | scrap_parts | started_at | run_hours |
| --- | ---- | ----- | ---------- | ----------- | ---------- | --------- |
| J735568 | P-90921 | 1926 | 3852 | 0 | 2026-11-06T06:30:00Z | 1.95 |
| J141643 | P-81162 | 3413 | 3413 | 355 | 2026-11-06T07:06:00Z | 1.98 |
| J920092 | P-13767 | 1528 | 6112 | 0 | 2026-11-06T08:17:00Z | 1.32 |
| J983065 | P-55174 | 863 | 3452 | 148 | 2026-11-06T09:18:00Z | 1.43 |
| J807218 | P-53357 | 1765 | 14120 | 0 | 2026-11-06T17:14:00Z | 1.78 |
| J855224 | P-84451 | 465 | 3720 | 0 | 2026-11-06T23:49:00Z | 0.80 |

## 3) Notes from planning

- Planning needs 1 clean row per production job. Mold tryouts have no target row.
- A job with no read also has no target row.
- Count shots and elapsed hours only between 2 reads in a row on the same machine when both reads have the same job.
- The cavities used for a shot come from the latest jobs snapshot taken before that shot.
- A read sent again in a later file replaces the read as it was first sent.
- A controller that restarts can reset its 16-bit counter to 0; counter differences must account for wraparound.
- A controller read with no response or a late, corrected job key must be handled according to the landed records.
- A scrap ticket with a count below 0 takes parts back off the job's scrap total.
- For weighed scrap, convert `qty` in kilograms to whole scrap parts using the job's part weight in grams.
- Scrap may be counted in pieces or weight; mixed `pcs` and `kg` ticket units must be combined for the target.
- Older machine panels have number pads and no letter keys, so some numeric machine/job fields may arrive in different forms.
- The copy job was patched in a hurry; duplicate and reloaded rows must not create duplicate target jobs.

## 4) Expected sample output

- `shot_counts`: 17 input rows
- `scrap_tickets`: 3 input rows
- `jobs`: 15 input rows
- `job_output`: 6 output rows

The detailed expected target rows are listed only in Section 2.

## 5) The schedule

- 30 nightly runs, 2026-11-06 through 2026-12-05
- The window is 2026-11-06 06:00:00 through 2026-12-06 06:00:00 UTC
- Schedule: nightly at 06:00 UTC; 1 run per night, oldest first
- Logical date for a run is the day its data interval starts
- `shot_counts` and `scrap_tickets` keep the last 3 nights as of each run
- `jobs` contains the latest nightly snapshot only
- SQL/DAG submission
- Memory budget: 512 MB for the whole schedule
- Runtime cap: 10 minutes for the whole schedule
- Accuracy determines the score before efficiency
