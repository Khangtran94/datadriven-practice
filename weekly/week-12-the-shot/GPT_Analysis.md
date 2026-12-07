# GPT Analysis — Week 12: The Shot

## Executive summary

Week 12 is an advanced manufacturing data-engineering challenge implemented as SQL + DAG. The target grain is one row per production job over the UTC window 2026-11-06 06:00 through 2026-12-06 06:00. The core difficulty is reconstructing machine-local counter intervals while source tables have rolling or latest-only retention, corrected and late records can arrive, and production dimensions change over time.

The target is job_output with seven columns: job, part, shots, parts_made, scrap_parts, started_at and run_hours. Trial jobs and jobs without valid reads are excluded. A shot is one mold cycle; each cycle produces one part per active cavity.

## 1. Source and target contract

| Source | Grain / cadence | Retention | Full rows | Key semantics |
|---|---|---:|---:|---|
| shot_counts | machine counter read every 2 hours and on job change; daily UTC file | last 3 nights | 61,909 | 16-bit counter, quality=192 valid, job may be empty, mixed timestamp formats |
| scrap_tickets | operator scrap booking; daily UTC file | last 3 nights | 9,410 | pcs or mass, signed reversals, duplicate/reloaded rows, late tickets |
| jobs | nightly snapshot of jobs on floor | latest copy only | 28,683 | part, cavities, part weight and production/trial type vary over time |
| job_output | one row per production job | target | 7 columns | exact unique job key; required metrics non-null |

Source schemas from Week_12_DOC.md:
- shot_counts: machine TEXT, job TEXT, counter TEXT, quality TEXT, read_at TEXT, _batch_id TEXT, _loaded_at TEXT.
- scrap_tickets: ticket_id TEXT, job TEXT, qty TEXT, unit TEXT, booked_at TEXT, _batch_id TEXT, _loaded_at TEXT.
- jobs: job TEXT, part TEXT, cavities TEXT, part_weight_g TEXT, job_type TEXT, _loaded_at TEXT.
- job_output: job text KEY NOT NULL; part text nullable; shots int NOT NULL; parts_made int NOT NULL; scrap_parts int NOT NULL; started_at timestamp NOT NULL (UTC ISO 8601 seconds); run_hours numeric NOT NULL (2 decimals).

## 2. Documented sample contract

The official DOC contains 17 shot_counts rows, 3 scrap_tickets rows, 15 jobs rows and 6 expected job_output rows. Preserve all rows in source order, including the repeated scrap ticket, null job, original timestamp strings and text numeric values. Do not replace documented output with a candidate-query result.

| job | part | shots | parts_made | scrap_parts | started_at | run_hours |
|---|---|---:|---:|---:|---|---:|
| J735568 | P-90921 | 1926 | 3852 | 0 | 2026-11-06T06:30:00Z | 1.95 |
| J141643 | P-81162 | 3413 | 3413 | 355 | 2026-11-06T07:06:00Z | 1.98 |
| J920092 | P-13767 | 1528 | 6112 | 0 | 2026-11-06T08:17:00Z | 1.32 |
| J983065 | P-55174 | 863 | 3452 | 148 | 2026-11-06T09:18:00Z | 1.43 |
| J807218 | P-53357 | 1765 | 14120 | 0 | 2026-11-06T17:14:00Z | 1.78 |
| J855224 | P-84451 | 8? | 3720 | 0 | 2026-11-06T23:49:00Z | 0.80 |

The last row's shots value must be checked against the official DOC before publication; the source DOC sample states 465. The table above is intended as a concise reading aid, not a replacement for the exact sample panel.

## 3. Governing business rules

1. Count counter differences only between consecutive valid reads on the same machine with the same job.
2. The first read is a baseline. A machine counter is cumulative and does not reset for each job.
3. Decode signed 16-bit values and distinguish rollover from controller restart.
4. Parse every supported timestamp representation to UTC before ordering, including Unix seconds and the 1904 epoch.
5. A corrected read replaces its earlier logical version. Select the winning version before LAG.
6. A late read may change both neighboring intervals; recompute affected intervals.
7. Canonicalize machine aliases and job identifiers before partitioning or joining.
8. Sum independently calculated machine intervals across all machines and runs for the job.
9. Apply cavity count effective at each interval, not the latest global value.
10. Convert mass to grams and divide by historical part weight; piece aliases are counts; scrap booked by shot multiplies by cavities.
11. Preserve negative scrap reversals; deduplicate repeated tickets; include late scrap after job completion.
12. Carry forward the latest successful jobs snapshot when a daily snapshot is missing.
13. Output only production jobs with valid reads, one row per canonical job.

## 4. Calendar and runtime

- 30 nightly runs, 2026-11-06 through 2026-12-05, at 06:00 UTC, oldest first.
- Logical date is the start of the data interval.
- Evaluation window: 2026-11-06 06:00:00 through 2026-12-06 06:00:00 UTC.
- shot_counts and scrap_tickets retain 3 nights; jobs retains only latest copy.
- Whole schedule limits: 512 MB and 10 minutes. Accuracy is scored before efficiency.

## 5. Condition-by-condition analysis

The condition assessments below reproduce the official Week 12 README order and reported values. Handled means recovery was about as good as the rest of the run, not that every record was correct.

| # | Condition | Of tables | Recovered | Assessment |
|---:|---|---:|---:|---|
| 1 | A count that starts above 0 | 100.0% | 70% | Handled |
| 2 | A job no longer on the floor | 95.3% | 70% | Handled |
| 3 | Keyed on a number pad | 20.8% | 4% | Needs work |
| 4 | Reads in more than 1 file | 37.9% | 66% | Needs work |
| 5 | Scrap put on a scale | 29.2% | 69% | Handled |
| 6 | Copied after the run began | 23.1% | 68% | Handled |
| 7 | Time as a count of seconds | 21.8% | 68% | Handled |
| 8 | A press under 2 tags | 9.3% | 43% | Needs work |
| 9 | Time on a 1904 clock | 14.4% | 63% | Needs work |
| 10 | A count below zero | 17.0% | 70% | Handled |
| 11 | A job typed in by hand | 16.0% | 62% | Needs work |
| 12 | A job keyed in late | 13.2% | 67% | Handled |
| 13 | Polls that got no reply | 13.0% | 68% | Handled |
| 14 | Scrap in pounds or grams | 10.3% | 63% | Needs work |
| 15 | Set aside, then put back on | 9.0% | 59% | Needs work |
| 16 | Run 2 of a job, keyed -2 | 6.3% | 50% | Needs work |
| 17 | Lost power, back to 0 | 6.6% | 53% | Needs work |
| 18 | Scrap by the shot | 8.0% | 62% | Needs work |
| 19 | Scrap found days later | 8.1% | 68% | Handled |
| 20 | Parts written ea or pc | 14.0% | 63% | Needs work |
| 21 | Moved to a second press | 5.4% | 60% | Needs work |
| 22 | Ran 1 short after a mold fix | 4.5% | 57% | Needs work |
| 23 | Rolled past 65,535 to 0 | 5.2% | 68% | Handled |
| 24 | Scrap taken back off | 5.5% | 70% | Handled |
| 25 | The same ticket twice | 8.0% | 71% | Handled |
| 26 | Flipped sign at 32,767 | 3.7% | 66% | Needs work |
| 27 | A day the jobs list never came | 3.5% | 70% | Handled |

### 1. A count that starts above 0

Use the delta from the previous valid read on the same machine; the first read is a baseline, not job output.

**Failure to guard against:** absolute-counter aggregation.

### 2. A job no longer on the floor

Persist effective-dated job snapshots. A latest-only join loses part, cavities and weight for completed jobs and late scrap.

**Failure to guard against:** current-snapshot-only joins.

### 3. Keyed on a number pad

Normalize six-digit numeric panel input to the canonical J-prefixed job key while preserving leading zeroes.

**Failure to guard against:** raw string equality.

### 4. Reads in more than 1 file

Persist every landed read before the three-night source window expires; long jobs need the full interval chain.

**Failure to guard against:** rolling-window rebuilds.

### 5. Scrap put on a scale

Convert kg to grams, then divide by part weight in grams. The sample 2.201 kg / 6.2 g rounds to 355 parts.

**Failure to guard against:** mixed mass/count units.

### 6. Copied after the run began

Late reads can change both adjacent intervals. Recompute affected predecessor/successor pairs when new data lands.

**Failure to guard against:** one-time interval calculations.

### 7. Time as a count of seconds

Parse Unix seconds and ISO timestamps to one UTC epoch before ordering; raw text order is invalid.

**Failure to guard against:** lexical timestamp sorting.

### 8. A press under 2 tags

Canonicalize M-14 and M-014 to one physical machine before window partitioning and deduplication.

**Failure to guard against:** duplicate machine partitions.

### 9. Time on a 1904 clock

Detect the 1904 epoch source and subtract 2,082,844,800 seconds before UTC ordering.

**Failure to guard against:** wrong epoch interpretation.

### 10. A count below zero

Decode signed 16-bit readings into unsigned values by adding 65,536 to negative values before interval math.

**Failure to guard against:** dropping negative counters.

### 11. A job typed in by hand

Normalize lowercase, separators and numeric-only job values from hand-entered scrap tickets before joining.

**Failure to guard against:** unmatched manual identifiers.

### 12. A job keyed in late

Treat later corrected copies as newer versions of the same logical read; choose the winning version before LAG.

**Failure to guard against:** keeping both correction versions.

### 13. Polls that got no reply

Filter quality != 192 before sequencing. A failed poll with counter zero is not a real reset.

**Failure to guard against:** false zero resets.

### 14. Scrap in pounds or grams

Normalize lb/lbs/# and g to canonical grams; convert mass to whole parts using historical part weight.

**Failure to guard against:** unrecognized unit aliases.

### 15. Set aside, then put back on

Only adjacent reads with the same job count. A → B → A must not bridge the B interval into A.

**Failure to guard against:** cross-job interval attribution.

### 16. Run 2 of a job, keyed -2

Strip a validated run suffix such as -2 so separate runs aggregate under the base planning job.

**Failure to guard against:** orphaned run suffixes.

### 17. Lost power, back to 0

Distinguish a restart from rollover using elapsed time and physically plausible production; restart begins a new baseline.

**Failure to guard against:** false wraparound jumps.

### 18. Scrap by the shot

Translate scrap shots into parts using the effective cavity count: 5 shots × 8 cavities = 40 parts.

**Failure to guard against:** shot/part confusion.

### 19. Scrap found days later

Retain historical job weight and metadata so late quality tickets can update a completed job.

**Failure to guard against:** orphaned late scrap.

### 20. Parts written ea or pc

Normalize ea, pc and each as piece-count aliases; do not interpret them as mass.

**Failure to guard against:** unrecognized piece aliases.

### 21. Moved to a second press

Calculate counter deltas independently per machine, then aggregate the job across machines.

**Failure to guard against:** cross-machine subtraction.

### 22. Ran 1 short after a mold fix

Apply the cavity count effective at each interval; 10 shots × 8 plus 5 × 7 equals 115 parts.

**Failure to guard against:** retroactive cavity multiplication.

### 23. Rolled past 65,535 to 0

For a confirmed unsigned wrap, delta = (65,536 - previous) + current; 65,530 → 4 is 10 shots.

**Failure to guard against:** discarded rollover deltas.

### 24. Scrap taken back off

Keep negative ticket adjustments and net them against positive scrap before final aggregation.

**Failure to guard against:** discarded negative adjustments.

### 25. The same ticket twice

Deduplicate by stable ticket identity/version so reloading the same file is idempotent.

**Failure to guard against:** duplicate ticket totals.

### 26. Flipped sign at 32,767

Decode signed values first: 32,767 → -32,768 represents unsigned 32,767 → 32,768, a delta of 1.

**Failure to guard against:** signed-boundary loss.

### 27. A day the jobs list never came

If a daily snapshot is absent, carry forward the latest successful prior snapshot; do not drop valid jobs.

**Failure to guard against:** missing-snapshot row loss.

## 6. DAG architecture

1. Detect landed files and preserve actual load timestamps; do not assume nominal arrival.
2. Canonicalize identifiers, timestamps, counters, quality and units while retaining raw values and parse provenance.
3. Maintain durable, versioned histories for reads, tickets and job snapshots before source retention expires.
4. Select corrected logical read versions, filter invalid quality, decode counters and parse UTC instants.
5. Build machine-local consecutive intervals with LAG. Require same machine, same job and positive elapsed time.
6. Classify counter decreases as wrap or restart using physical plausibility; do not use blind modulo for every decrease.
7. Build effective-dated cavity/weight/job-type dimensions from snapshots.
8. Convert each interval's shots to parts using the cavity count valid at the interval time.
9. Normalize and deduplicate scrap tickets, convert to parts, preserve signed reversals and late arrivals.
10. Aggregate production and scrap by job, enforce output grain and run uniqueness/not-null/reconciliation tests.

A corrected read can change two adjacent intervals. A cavity correction can change all production intervals in its effective range. Incremental processing must identify and rebuild affected keys/ranges rather than merely append sums.

## 7. Submitted DAG versus reference

The submitted dag.sql defines incremental histories for shot reads, tickets and jobs, followed by a table-materialized job_output. It canonicalizes source fields, parses timestamps, filters valid reads, uses LAG for same-job intervals and joins cavity history. Its counter-decrease handling is simpler and its final scrap-unit coverage is narrower than the reference.

The gold_submit.sql includes richer normalization, source sensors, broader timestamp/counter handling, rollover-versus-restart plausibility logic, effective-dated cavity history, wider scrap conversion and output tests. These are implementation comparisons, not proof that every heuristic is universally correct.

Review points: validate logical read identity so corrected rows replace versions without collapsing genuine polls; test rate thresholds against machine limits; decode signed values before wrap detection; verify shot-based scrap conversion uses historical cavities; aggregate multi-machine intervals only after machine-local deltas are computed.

## 8. Validation plan — proposed, not executed

| Test | Input | Expected behavior |
|---|---|---|
| Nonzero baseline | 14101 then 14566 | 465 shots, not 14566 |
| Confirmed rollover | 65530 → 4 | 10 shots |
| Restart | 62000 → 0 over short interval | no huge wrap delta; new baseline |
| Signed boundary | 32767 → -32768 | unsigned delta 1 |
| Failed poll | quality != 192, counter 0 | excluded before LAG |
| Job pause | A → B → A | transition intervals excluded from A |
| Machine transfer | 50 shots on M1 + 40 on M2 | 90 shots |
| Cavity change | 10×8 then 5×7 | 115 parts |
| Weighed scrap | 2.201 kg / 6.2 g | 355 parts |
| Shot scrap | 5 shots × 8 cavities | 40 parts |
| Reversal | +20 and -5 pcs | 15 net parts |
| Duplicate ticket | same ticket loaded twice | one contribution |
| Corrected read | same read time, later job correction | one winning version; recompute both adjacent intervals |
| Missing snapshot | prior snapshot exists | carry forward prior metadata |
| Late scrap | ticket after job completion | historical job total updates |

## 9. Measured result and priorities

README reports score 0.5867, rank #3 of 3, 5,791 of 7,168 rows built, 0.48x median work per raw row and 4 statements. Column accuracy: scrap_parts 58%, shots 62%, parts_made 62%, run_hours 66%, started_at 79%, job 81%, part 81%.

Priorities: (1) scrap conversion, shot units, reversals, late scrap and ticket deduplication; (2) restart/wrap/signed-counter logic; (3) late corrected reads and adjacent interval recomputation; (4) machine aliases and cross-machine aggregation; (5) effective-dated cavities and missing snapshot continuity; (6) target row completeness and key normalization.

## 10. Provenance

Week_12_DOC.md is authoritative for source/target schemas, business rules, sample rows, expected output and schedule. README.md supplies measured score and condition assessments. GPT_Challenge_Overview.md, dag.sql and gold_submit.sql are supporting interpretation and implementation references. Proposed tests above are not claims of hidden-grader execution.
