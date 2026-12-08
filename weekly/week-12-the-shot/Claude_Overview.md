---
week: 12
folder: week-12-the-shot
title: The Shot
format: sql
domain: Manufacturing / Plastic injection molding - job output from machine counters
difficulty: 5
yoe_problem: 6-8
yoe_you: 4-6 (medium)
yoe_gold: 6-9
confidence_you: medium
score: 0.5867
rank: 3/3
analysis: yes
---

# Week 12: The Shot - Problem overview

SQL DAG · score 0.5867, rank #3 of 3 `[measured]` · analysis of your submission: [Claude_Analysis.md](./Claude_Analysis.md)

## 1. The problem in one paragraph

A plant molds plastic parts. A machine closes a mold, fills it and opens it again: 1 cycle, a **shot**, makes 1 part in each cavity of the mold. Planning needs **1 clean row per production job** run from 2026-11-06 to 2026-12-05: its shots, parts made, scrap, start time and run hours. Three raw tables feed it: `shot_counts` (each machine's shot counter, read every 2 hours and when the job changes, kept 3 nights), `scrap_tickets` (a row each time an operator books scrap) and `jobs` (a nightly snapshot of the jobs on the floor, latest copy only). You write the DAG. The hard part: the counter belongs to the machine, not the job, so a job's shots are the distance the counter ran while the job was on, and that distance has to survive a 16-bit register that rolls over, a controller that restarts at 0, and a collector that reads the same register as signed. Everything you need about a job that ended last week is only in a history you kept yourself.

## 2. Domain and real-world context

**Production counting in injection molding.** Planning reconciles what each job made against the machine's own counter and the scrap booked by quality. Real data engineers in manufacturing meet exactly this: PLC counters of 16 bits that wrap, controllers that lose power and restart, data collectors replaced side by side with new naming, scrap counted, weighed on a scale or booked in the wrong unit, and corrections that arrive as the same rows sent again a day later. A wrong `shots` figure is wrong output on the plan, and a job that is never emitted disappears from it.

## 3. Difficulty: 5/5

| Measured | Value |
|---|---|
| Data conditions listed in the README | 27 `[measured]` |
| Tasks in your DAG | 4 (3 history + 1 final table) `[measured]`; the gold uses 7 (3 sensors + 3 history + 1 final table) `[measured]` |
| Raw input tables | 3, from 3 systems `[measured]` |
| Output columns / expected rows | 7 columns; 7,168 rows, 5,791 built `[measured]` |
| Hard constraints | each task is 1 `SELECT`; only 3 nights of reads are kept; the jobs table holds only the latest snapshot; 512 MB and 10 minutes for the whole schedule `[measured]` |
| Hidden requirement | keep every read and every snapshot yourself, normalize job and machine keys once, then compute rises in time order `[inferred]` |

Why 5: it combines the history problem (reads expire after 3 nights, snapshots are overwritten), counter arithmetic (wraparound, restart, signed collector, a count that starts above 0), unit conversion for scrap (kg, g, lb, `#`, by the shot) and key repair (number pad, hand-typed, `-2`, `M-14` and `M-014`). It is not harder because the README lists 27 conditions; it is harder because they interact in one job.

## 4. Problems the data throws at you

1. **Counter arithmetic.** A count that starts above 0 (100%), rolled past 65,535 (5.2%), flipped sign at 32,767 (3.7%), below zero (17%), lost power back to 0 (6.6%). Hard because the rise between 2 reads is never just the difference.
2. **Keys in other shapes.** A job keyed on a number pad (20.8%), a job typed by hand (16%), run 2 keyed `-2` (6.3%), a press under 2 tags (9.3%).
3. **Time in other forms.** Seconds as text (21.8%), a 1904 clock (14.4%), a copy that started after the run began (23.1%).
4. **Scrap in other units.** On a scale in kg (29.2%), in pounds or grams (10.3%), by the shot (8%), written `ea` or `pc` (14%).
5. **Resent and late data.** The same ticket twice (8%), a job keyed late (13.2%), scrap found days later (8.1%), scrap taken back off (5.5%).
6. **Job life cycle.** A job no longer on the floor (95.3%), set aside then put back (9%), moved to a second press (5.4%), ran 1 short after a mold fix (4.5%), a day the jobs list never came (3.5%).
7. **Reads in more than 1 file** (37.9%) and polls that got no reply (13%).

## 5. Data-engineering concepts to know

| Concept | What it means in this problem | Search keywords |
|---|---|---|
| Incremental model + merge | Keep every read, ticket and snapshot across runs | `incremental materialization`, `MERGE / upsert`, `unique key` |
| Short-retention source | Reads expire after 3 nights, so copy them every night | `retention`, `CDC`, `append-only history` |
| Counter delta with wraparound | Rise between 2 reads of a 16-bit register | `modular arithmetic`, `lag() over (partition by)`, `counter reset` |
| Canonical keys | One spelling of a job and of a machine | `data normalization`, `surrogate key` |
| As-of join | The cavities and part weight in force at the time | `slowly changing dimension type 2`, `lead() validity window` |
| Unit conversion | Weight over part weight gives parts | `unit normalization`, `lookup table` |
| Latest version wins | A read sent again in a later file replaces the first | `row_number() over (partition by)`, `idempotent load` |
| Defensive parsing | A bad value must give NULL, not fail the task | `try_cast`, `data quality checks` |

A short example of the rollover rule: the rise between 2 reads of a 16-bit counter.
```sql
(counter - previous_counter + 65536) % 65536
```
It is only right when the controller did not restart. A restart looks like a rise of tens of thousands of shots in 2 hours, so a plausibility cap decides which reading is meant.

## 6. Estimated years of experience (YoE)

| | Range | Confidence | Deciding evidence |
|---|---|---|---|
| What the problem needs | **6-8 years** | medium | history with a 3-night retention, 16-bit counter arithmetic with restart and signed variants, as-of cavities, unit conversion, 27 interacting conditions |
| Your code (`dag.sql`) | **4-6 years** | medium | history tasks with merge keys (L8-22), version rank by batch and load stamp (L84-91), validity windows from `LAG`/`LEAD` (L306-317), intervals only between reads of the same job (L341-356), modular rollover (L343-347) |
| Gold code (`gold_submit.sql`) | **6-9 years** | medium | sensors with soft fail (L58-84), job and machine keys rebuilt to one shape (L85-298), counter forced to unsigned (L85-298), rate-based plausibility test for restart versus rollover (L572-753), newest non-null job metadata |

- `dag.sql` has a sound structure. The gap to the gold is **how many spellings of a key it accepts** and **how it tells a restart from a rollover**.
- Caveat: these numbers describe the level of the problem / the code, not a person. The gold is a top result, possibly refined against platform feedback, and it has blind spots of its own (see the analysis).

## 7. Common traps

- **A join on an unnormalized key.** Sign: `j.job = f.job` where one side may be `104233` and the other `J104233`.
- **Rollover arithmetic with no restart test.** Sign: `% 65536` on every negative difference.
- **A short list of units.** Sign: `unit IN ('pcs', 'kg')` and `ELSE 0`, which drops everything else silently.
- **Dedupe before the key is clean.** Sign: `PARTITION BY machine, read_at_utc` while `M-14` and `M-014` both exist.
- **Metadata from one snapshot.** Sign: a weight read from the version live at one moment, which may be NULL.
- **A sample that proves nothing.** Sign: the 17-row sample passes, so the code is judged correct.

## 8. Mindset difference (you vs gold)

Your file builds most jobs and gets the layout right. The gold **makes every key and number canonical before it dedupes or joins**, and decides restart versus rollover from the job's own rate. Your DAG accepts one spelling of each job, machine and unit, and treats every drop of the counter as a rollover, so a job with a number-pad key is never built and a job with a restart is counted wrong. The specific lines, the Before/After code and the test figures are in [Claude_Analysis.md](./Claude_Analysis.md).

## 9. Matching interview questions

1. **(mid)** A 16-bit counter reads 65,500 and then 40. How many shots happened? *Hint: it depends on how long the gap was; 76 if it rolled over, 40 if it restarted.*
2. **(mid)** The same machine is `M-014` in one feed and `M-14` in another. Where do you fix it? *Hint: once, before dedupe and joins.*
3. **(senior)** A reader exposes a signed 16-bit register. How do you take a rise across 32,767? *Hint: convert to unsigned first, then take the difference around the register.*
4. **(senior)** Scrap is booked as `4.05 lb`, `4.05 lbs` and `4.05 #`. How do you turn it into parts? *Hint: a unit lookup, then grams over the part weight.*
5. **(senior)** A job went off the floor 8 days ago. Where does its part weight come from? *Hint: the snapshots you kept; the source only holds today's.*
6. **(mid)** The source keeps only 3 nights. What does your first task do? *Hint: append to a history with a merge key.*

## 10. Learning path

**Order of study:** (1) one canonical form per key and unit → (2) history and merge → (3) counter delta with wraparound → (4) restart versus rollover → (5) as-of cavities and weights.

**Exercise 1 - Key zoo (30-45 min).** Make a column with `J104233`, `104233`, `j-104233` and `M-14` / `M-014`. Turn each into one form. *Self-check:* the three job spellings give 1 key and the two machine spellings give 1 key.

**Exercise 2 - Counter delta (45 min).** Write 10 reads of one machine with a rollover and one restart. *Self-check:* the rollover gives a small positive rise and the restart counts only the new value.

**Exercise 3 - Scrap units (45 min).** A part weighing 6.2 g with tickets in `pcs`, `kg`, `g` and `lb`. *Self-check:* all four give a whole number of parts that agree.

## 11. Links

- Analysis of your submission: [Claude_Analysis.md](./Claude_Analysis.md)
- Challenge on the platform: [The Gauntlet - Week 12](https://datadriven.io/community/week-12)
