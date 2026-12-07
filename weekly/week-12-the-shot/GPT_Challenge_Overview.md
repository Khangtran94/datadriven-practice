# Week 12 — The Shot: Challenge Overview

> A conceptual learning guide. Execution outcomes and evaluator feedback belong in `GPT_Analysis.md`, not here.

## 1. Problem statement and output grain

A plastics plant needs one production summary row per job for the UTC interval 2026-11-06 06:00 through 2026-12-06 06:00. A machine's 16-bit shot counter records cycles; each shot produces one part per active mold cavity. The target `job_output` contains job, part, total shots, parts made, scrap parts, first read time, and run hours. Trial jobs and jobs with no valid read are excluded.

Three sources feed the DAG:

- `shot_counts`: machine counter reads every two hours and on job changes; one UTC-day file, copied next morning, retains three nights.
- `scrap_tickets`: operator scrap bookings, one UTC-day file, copied next morning, retains three nights.
- `jobs`: nightly snapshot of part, cavity count, part weight and job type; only latest copy retained.

Shots are counter differences between consecutive valid reads on the same machine while the same job is active. Parts made multiply each interval's shots by the cavity count valid at that interval. Run hours sum elapsed time only across those same-job consecutive reads. Scrap combines piece counts and weighed quantities converted using part weight.

## 2. Domain context

This is manufacturing execution and production reconciliation. Understand a **shot** (one mold cycle), **cavities** (parts per cycle), machine-local cumulative counters, job runs, press transfers, scrap tickets, and effective-dated production metadata. A job may move between presses, pause and resume, or run in multiple segments. Counter readings describe machine state, while job and scrap records describe business attribution.

## 3. Challenge type and difficulty

**SQL/DAG**: README specifies a DAG and the repository contains `dag.sql` and `gold_submit.sql`; there is no authoritative Python handler pair.

**Difficulty: 5/5 — advanced.** The core problem is interval reconstruction across machines, jobs and snapshots. Edge cases include unsigned/signed counter representations, rollover versus restart, multiple epochs, delayed job corrections, duplicate/reloaded files, mixed units and late scrap. Correctness requires separating machine counter movement from job attribution and applying cavity history at the correct instant. Performance and operations matter because three-night source retention requires durable history, while the full schedule is bounded to 512 MB and 10 minutes.

## 4. Main traps in the README / context

- A counter belongs to the machine and may start a job above zero; use differences, not the raw counter.
- A 16-bit counter wraps at 65,535; some collectors expose it as signed and show negative values above 32,767.
- A lower counter can mean rollover or controller restart. Rollover adds 65,536; restart must not create a huge false production interval.
- Some timestamps are Unix seconds, others text, and one contractor uses a 1904 epoch. Text sorting is not chronological.
- A collector can write a failed poll with counter zero and quality other than 192; it is not a valid read.
- Machine aliases such as M-14 and M-014 refer to the same press; job IDs may be numeric-only, lowercase, hyphenated or suffixed with run number -2.
- A job can be keyed late and the same earlier reads re-sent with corrected job attribution. Keeping both versions or always keeping the first is wrong.
- A job may be set aside and resumed; intervals during another job must not be attributed to it.
- A job can move to a second machine; counters must be sequenced per machine, then job totals combined.
- Cavity count can change after a mold repair; apply the snapshot valid at each production interval.
- A job may disappear from current snapshots after completion; retain historical metadata.
- Scrap can be pcs/ea/pc, kg, g, lb/lbs/#, oz, or recorded by shot. Negative tickets reverse prior bookings; duplicate ticket files must not double-count.
- Scrap may be discovered days later and must still attach to a completed job.
- A missing daily jobs snapshot requires carrying forward the latest known snapshot.

## 5. Submitted DAG vs reference

The submitted `dag.sql` declares incremental histories for shot reads, scrap tickets and job snapshots, followed by a table-materialized `job_output`. It normalizes common machine/job strings, parses several timestamp forms, maps counter values into a 16-bit range, filters invalid-quality reads, uses `LAG` for consecutive reads, derives interval deltas and elapsed seconds, and joins job snapshot intervals for cavity counts. Scrap conversion in the visible final query supports a narrower unit set.

The reference `gold_submit.sql` has a richer task graph: source sensors, durable histories, and output tests. It performs broader machine/job normalization, supports additional time formats and counter representations, estimates whether a decrease is rollover or restart using production-rate plausibility, constructs cavity validity intervals, and normalizes more scrap units. It also includes explicit uniqueness/not-null checks in DAG metadata.

The submission's simpler modulo-style counter handling is easier to read but cannot alone distinguish a true rollover from a restart. The reference's rate heuristic is more nuanced, but its thresholds are assumptions that should be tested against physical machine limits. The reference's unit support is broader; neither approach should be assumed correct for every undocumented plant notation.

## 6. Technical concepts to study

1. **Counter-delta modeling** — cumulative readings become interval production through ordered differences.
2. **Window functions** — `LAG` creates previous-read context; partition by machine before attributing to jobs.
3. **Modulo arithmetic and signed integers** — decode unsigned 16-bit values and recognize signed representation.
4. **Rollover vs restart detection** — combine counter math with elapsed-time and plausible production-rate bounds.
5. **Temporal joins / SCD Type 2** — cavity counts and part metadata are effective-dated snapshots.
6. **Interval attribution** — include a delta only when adjacent valid reads share the same machine and job.
7. **Multi-machine aggregation** — sum independently reconstructed machine intervals by job.
8. **Unit conversion and dimensional analysis** — convert mass to grams, then divide by grams per part; handle pcs and shot units separately.
9. **Correction and replay semantics** — later corrected copies may replace prior logical records; deduplication must retain the winning version.
10. **Late-arriving facts** — late scrap and corrected reads can revise historical job totals.
11. **DAG orchestration** — source sensors, durable history, task dependencies and output tests.
12. **Data quality contracts** — quality flags, uniqueness, nullability and reject observability.

## 7. Production architecture and trade-offs

A useful logical model is raw landings → canonicalized source versions → durable read/ticket/job histories → valid machine intervals → job-level production and scrap aggregates → `job_output`. Keep both raw and parsed timestamps, original and canonical IDs, load metadata, quality status and version-selection reason.

A full rebuild is conceptually safe but expensive. Incremental processing is cheaper only if corrected read versions, late scrap, and changed job metadata identify affected jobs and intervals. A corrected read can alter two adjacent deltas (the interval before and after it), not just the row itself. A job metadata change can affect cavity multiplication across an effective interval.

Monitor invalid-quality rates, timestamp parser formats, machine/job normalization rejects, counter decreases, rollover/restart classifications, implausible rates, duplicate read/ticket keys, late-load lag, missing job snapshots, unconvertible scrap units, and output uniqueness. Common failures include counting raw counters, treating restarts as wraps, sequencing across machines, using today's cavities for old work, and adding duplicate tickets.

## 8. Recommended validation checklist (not executed)

- [ ] A job beginning at a nonzero counter uses the difference between its first and subsequent valid reads, not the absolute counter.
- [ ] Reads are ordered by parsed UTC instant, including Unix seconds and 1904-epoch examples.
- [ ] Non-192 quality rows do not create artificial zero resets.
- [ ] M-14 and M-014 canonicalize to one machine; numeric-only job keys map to the canonical J-prefixed ID.
- [ ] Duplicate collector tags for the same physical press do not double production.
- [ ] A 65,535→0 rollover adds the correct modulo delta when plausible.
- [ ] A controller restart to zero is not mistaken for a rollover.
- [ ] Signed 16-bit values around 32,767/-32,768 decode consistently.
- [ ] A late corrected job key replaces the earlier logical read version.
- [ ] A job paused for another job excludes the intervening counter/time interval.
- [ ] A job moved to another press aggregates both machine segments without cross-machine deltas.
- [ ] Cavity changes apply only from the effective snapshot onward.
- [ ] Missing daily job snapshots carry forward the latest known metadata.
- [ ] Scrap units pcs, ea, pc, kg, g, lb, oz and shot are interpreted explicitly.
- [ ] Negative scrap reversals net against prior tickets; repeated ticket loads are idempotent.
- [ ] Late scrap still updates completed jobs.
- [ ] Each output job is unique, production-only, and has non-null required metrics.

## 9. Evidence and uncertainty

README and `Week_12_DOC.md` define the source schemas, retention, target columns, schedule, sample records, and business rules. `dag.sql` visibly declares three incremental history tasks and a table output task. Its read history key is machine plus normalized read time; scrap uses a ticket key; jobs use job plus load timestamp. The final query uses consecutive same-job reads and snapshot intervals for cavity count.

`gold_submit.sql` visibly adds sensors, richer normalization, counter plausibility logic, effective-dated cavity history, broader scrap unit conversion and output tests. The precise identity of a corrected shot read is a contract-sensitive point: a stable physical read identity is needed to distinguish a corrected version from a genuinely new poll at the same time. Rate thresholds for restart/rollover are engineering heuristics, not universal machine truths. The README says scrap by shot must be translated to parts using cavities; verify the exact reference implementation's treatment of that notation. No test execution is claimed here.

## 10. Heuristic experience-equivalent estimate

These are **heuristic skill-equivalence estimates**, not the actual author's employment history and not a reliable hiring-level verdict.

| Scope | Range | Rationale |
|---|---:|---|
| README problem | 4–7 years | Manufacturing domain modeling, cumulative counter reconstruction, multi-machine interval attribution, effective-dated cavities, mixed-unit scrap, late corrections and source retention. |
| Submitted `dag.sql` | 2–4 years | Staged incremental history, SQL normalization, window-based interval logic, temporal joins and aggregation; visible design uses simpler counter classification and narrower scrap parsing. |
| Reference `gold_submit.sql` | 4–6 years | Broader source normalization, sensor-driven ingestion, durable histories, counter plausibility heuristics, temporal cavity modeling, unit conversion and output constraints. |

The rubric weighs grain and interval reasoning, physical plausibility, temporal correctness, correction/replay semantics, unit correctness, operational design and maintainability—not code length. Challenge difficulty, demonstrated skill breadth and actual employment years are distinct.
