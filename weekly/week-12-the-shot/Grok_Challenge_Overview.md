# Week 12 – The Shot: Challenge Overview

**One-sentence verdict:** Hard SQL/DAG challenge (target 3–5 YoE) that forces 16-bit counter wrap/restart logic, multi-format job/machine ID normalization, as-of cavity SCD, and multi-unit scrap conversion on a plastics-molding production table.

## Domain & context

Plastic-parts molding plant. Each machine runs a job that closes a mold, injects plastic, and opens again — one cycle is a “shot” and produces one part per cavity. Planning needs one clean row per job (shots, parts made, scrap parts, started_at, run_hours) for jobs that ran 2026-11-06 to 2026-12-05. Raw inputs are:

- `shot_counts` — periodic reads of each machine’s running shot counter (every ~2 h and on job change)
- `scrap_tickets` — operator-booked scrap against a job (count or weight)
- `jobs` — nightly planning snapshot of jobs currently on the floor (part, cavities, part weight)

The counter belongs to the machine, not the job; jobs come and go; files are retained only a few nights; operators type job IDs in many shapes; scales report different units.

## Core data-engineering problems

1. Counter is a 16-bit register that wraps at 65 535 → 0; signed collectors also flip sign at 32 767. Shots for a job are the *rise* of the counter while that job is on the machine, never the absolute value.
2. Power-loss restarts the counter at 0; a real wrap leaves a small rise. Rate-based discrimination is required.
3. Job IDs arrive as `J104233`, `104233`, `j-104233`, `J104233-2` (second run), lower-case, etc. They must normalize to a single key.
4. Machine tags appear as `M-14` and `M-014` (and dual collectors during migration) — same press, must not double-count.
5. Cavities can change mid-job after a mold fix; parts_made must use the cavity count valid for each interval (SCD / as-of).
6. Scrap is booked as pcs/ea/pc, kg, g, lb, oz, or even “shots”; weight must be converted with the job’s part_weight_g.
7. Jobs that finished earlier disappear from later nightly snapshots; history of every snapshot must be kept.
8. Reads of a long job span multiple daily files; late copy jobs interleave; sensors/wait tasks and merge strategy matter.
9. Trial jobs must be excluded; quality ≠ 192 (or equivalent) polls are not real reads.
10. Timestamps mix ISO, unix seconds (including a 1904-epoch collector), packed digits, and zone suffixes.

## Concepts you must master

| Concept | Why it appears |
|---------|----------------|
| 16-bit modular arithmetic + rate heuristic | Wrap vs power-loss restart |
| Identifier normalization (job & machine) | Number-pad, hyphen, run suffix, dual tags |
| Incremental history + merge on natural keys | Files expire; late copies arrive |
| As-of / SCD for cavities | Mold fix changes cavities mid-run |
| Multi-unit scrap conversion | Scale units → parts via part_weight_g |
| Window LAG for counter intervals | Shots = rise between consecutive same-job reads |
| Quality / signed-counter filters | Drop non-reads and normalize negative register values |
| Sensor / wait tasks | Guarantee source files exist before history merge |

## Difficulty & experience estimate

| Artifact | Level | Estimated YoE | Rationale |
|----------|-------|---------------|-----------|
| Problem statement (README) | Hard | 3–5 | Dense set of realistic industrial edge cases (wrap, dual tags, 1904 clock, multi-unit scrap) |
| Your submission (`dag.sql`) | Medium | 1–2 | Solid cleaning + basic interval logic; missing full ID normalization, rate-based wrap, multi-unit scrap, cavity SCD |
| Reference solution (`gold_submit.sql`) | Hard | 3–5+ | Complete defensive parsers, rate-gated wrap handling, full unit map, cavity versioning, trial filter |

## Skill map

- **Primary:** counter-interval math with wrap/restart, job/machine ID canonicalization, as-of cavity SCD, multi-unit conversion
- **Secondary:** incremental merge history, multi-format timestamp/epoch parsing, quality filtering
- **Can defer:** advanced sensor timeout tuning beyond the gold pattern

## Learning path

1. Build a toy 16-bit counter series that both wraps and restarts; write a rate-gated delta that recovers the correct shots.
2. Write a job normalizer that maps `104233`, `j-104233`, `J104233-2` all to `J104233`.
3. Implement an as-of join of cavity changes onto shot intervals and verify parts_made changes after a mid-job mold fix.

## How this pairs with Grok_Analysis.md

Grok_Analysis.md walks through the concrete gaps between `dag.sql` and `gold_submit.sql` (ID normalization, wrap logic, scrap units, cavity SCD) with before/after SQL and example inputs. This overview explains *why* those gaps exist in the molding-plant domain.
