# Week 12: The Shot: dag.sql vs gold_submit.sql

Score 0.5867 · Rank #3 of 3 · +120 points · Rows built 5,791 of 7,168 · Work per raw row 0.48x median · Statements 4 · Scored 2026-12-06 `[measured]`

Evidence tags: `[measured]` from the README, `[inferred]` from reading the code, `[estimate]` from a local test on synthetic data, `[not available]` not in the repo, `[untested]` proposed code that was not run.

## How this was tested

There are no real tables in the repo, so I built synthetic raw tables from the README's conditions: 400 jobs per seed, 3 seeds, 1,200 jobs in total. Your `dag.sql`, the gold and each patched version ran through a SQLite shim (it maps `TRY_CAST` and `regexp_like`), each task built once over all the data. The output was scored against a ground truth computed separately from both files. The platform's real engine and the nightly incremental merge were **not** reproduced, so every `[estimate]` below is from synthetic data.

The 17 / 3 / 15-row sample in `Week_12_DOC.md` gives the expected 6 rows. Your `dag.sql`, the gold and the patched version all reproduce them exactly `[estimate]`. The sample contains none of the number-pad jobs, duplicate machine tags, restarts or non-`kg` units, so it cannot show the problems below.

## Impact ranking

| # | Area | Evidence | Fix |
|---|---|---|---|
| 1 | Job ids are never normalized (number pad, hand-typed) | 1,377 jobs missing, so every column loses them `[measured]` | `ids` |
| 2 | Machine tags `M-14` and `M-014` never merged | job counted twice, 43% recovered `[measured]` | `ids` |
| 3 | Scrap units limited to `pcs` and `kg` | `scrap_parts` has the most wrong values: 1,661 `[measured]` | `units` |
| 4 | A restart to 0 is treated like a register rollover | 1,346 wrong `shots` `[measured]` | `restart` |
| 5 | Scrap weight comes from one snapshot only | no visible effect in my test `[inferred]` | `weight` |

`parts_made` has exactly the same wrong count as `shots` (1,346) `[measured]`. So the cavity logic (a mold fix, 4.5% of tables) is not losing anything extra; the parts errors come entirely from the shot errors.

## 1. Job ids are never normalized

**Your code, `dag.sql` 53-54 and 142-143:** the job is trimmed, null markers are blanked and a trailing `.0` is removed. Nothing else is done to it.

**Gold, `gold_submit.sql` 85-298:** the job is uppercased, then `J-104233`, `JOB104233` and a bare `104233` are all rebuilt as `J104233`.

**Example input:** an older panel with a number pad logs `104233`. The planning system's `jobs` table says `J104233`. A tablet user types `j-104233` on a scrap ticket.

- **Your behavior:** `job_context` joins `first_reads` to `jobs_valid` on equal text, so `104233` finds no job and the whole job is dropped. The hand-typed scrap ticket matches no job either, so its scrap is lost.
- **Gold behavior:** all three forms become `J104233` and join normally.

**Why it matters:** this condition covers 20.8% of tables and only 4% of it was recovered `[measured]`. The 1,377 missing rows are close to 20.8% of 7,168, about 1,490 `[inferred]`.

**Before** (`dag.sql` 142-143):

```sql
        CASE WHEN upper(ticket_id) IN ('', 'NULL', 'N/A', '-') THEN NULL ELSE ticket_id END AS ticket_id,
        CASE WHEN upper(job) IN ('', 'NULL', 'N/A', '-') THEN NULL ELSE job END AS job,
```

**After**: apply the same expression to `job` in the shot reads (in a step before the dedupe) and in the scrap tickets:

```sql
CASE WHEN job IS NOT NULL AND regexp_like(upper(job), '^J?[-_ ]?[0-9]{6}$')
     THEN 'J' || substr(upper(job), -6) ELSE job END AS job
```

**How it works:** it accepts an optional `J`, an optional separator and exactly 6 digits, and keeps only the last 6 digits behind a single `J`. So `104233`, `j-104233` and `J104233` all become `J104233`. A value it does not recognize is left alone rather than guessed.

**Proof** `[estimate]`: with only this fix on 1,200 synthetic jobs, missing rows went from 294 to 0, and `started_at` and `part` went from 75% to 100%.

## 2. Machine tags `M-14` and `M-014`

**Example input:** during a collector changeover both collectors log every read of the same counter, one as `M-014` and one as `M-14`.

- **Your behavior:** the dedupe key is `(machine, read_at_utc)`, so both rows survive. Shots are summed over both series and the job is counted twice.
- **Gold behavior:** it pads the number to 3 digits first, so the two rows collapse into one.

**Why it matters:** a press under 2 tags covers 9.3% of tables, 43% recovered `[measured]`.

**Before** (`dag.sql` 84-85):

```sql
ranked AS (
    SELECT parsed.*, ROW_NUMBER() OVER (PARTITION BY machine, read_at_utc ORDER BY COALESCE(batch_id, '') DESC, COALESCE(loaded_at_utc, '') DESC, COALESCE(job, '') DESC, COALESCE(counter, -1) DESC) AS version_rank
```

**After**: add a step before `ranked` that pads the machine, and read from it:

```sql
normed AS (
    SELECT CASE WHEN regexp_like(machine, '^M-[0-9]+$')
                THEN 'M-' || substr('000' || substr(machine, 3), -3) ELSE machine END AS machine,
           job, counter, quality, read_at_utc, batch_id, loaded_at_utc
    FROM parsed
),
ranked AS (
    SELECT normed.*, ROW_NUMBER() OVER (PARTITION BY machine, read_at_utc ...
    FROM normed
```

(The job expression from section 1 goes in the same `normed` step.)

**How it works:** machine ids are padded to the same width, so the dedupe key sees both rows as one read.

**Proof** `[estimate]`: job fix alone: shots 81%. Machine fix alone, with the job problem still present: shots 71%, rows missed unchanged (294). Both together: shots 94%.

## 3. Scrap units

**Your code, `dag.sql` 376-385 and 396:** only `pcs` and `kg` are counted. Any other unit falls to `ELSE 0`, and the `WHERE` drops it anyway.

**Gold, `gold_submit.sql` 299-440:** it also maps `pc`, `ea`, `g`, `lb`, `lbs` and `oz`.

**Example input:** the README says `4.05 lb`, `4.05 lbs` and `4.05 #` are all 1,837 g, and that `ea` and `pc` are counts. (`Week_12_DOC.md` describes the unit column as `pcs` or `kg` only, so the DOC understates what the data holds.)

- **Your behavior:** those tickets contribute nothing.
- **Gold behavior:** it handles `lb`, `lbs`, `ea`, `pc` and `g`, but not `#`.

**Why it matters:** `scrap_parts` has the most wrong values, 1,661 `[measured]`. Parts written `ea` or `pc` cover 14% of tables; pounds or grams cover 10.3% `[measured]`.

**Before** (`dag.sql` 376-380 and 396):

```sql
    SELECT s.job,
           SUM(
               CASE
                   WHEN s.unit = 'pcs' THEN CAST(ROUND(s.qty) AS INTEGER)
                   WHEN s.unit = 'kg'
...
      AND s.unit IN ('pcs', 'kg')
```

**After**:

```sql
WHEN s.unit IN ('pcs', 'pc', 'ea') THEN CAST(ROUND(s.qty) AS INTEGER)
WHEN s.unit = 'g' AND j.part_weight_g > 0
     THEN CAST(ROUND(s.qty / j.part_weight_g) AS INTEGER)
WHEN s.unit IN ('lb', 'lbs', '#') AND j.part_weight_g > 0
     THEN CAST(ROUND(s.qty * 453.59237 / j.part_weight_g) AS INTEGER)
-- keep the existing kg branch, and widen the filter:
AND s.unit IN ('pcs', 'pc', 'ea', 'kg', 'g', 'lb', 'lbs', '#')
```

**How it works:** each weight unit is converted to grams and divided by the weight of one part; counts pass straight through. The `kg` branch is unchanged.

**Proof** `[estimate]`: scrap went from 26% to 54% with only this fix, and to 100% once the job keys were fixed as well.

**Neither file handles** scrap booked by the shot (8% of tables), which would be shots times cavities `[inferred]`. I found no code for it in either file.

## 4. Restart versus rollover

**Your code, `dag.sql` 343-347:**

```sql
           CASE
               WHEN s.counter >= s.previous_counter THEN s.counter - s.previous_counter
               WHEN s.counter = 0 AND s.previous_counter < 65535 THEN 0
               ELSE (s.counter - s.previous_counter + 65536) % 65536
           END AS interval_shots,
```

**Gold:** it compares the wrapped rise with the job's own average rate. If the rise is implausible it takes the new counter as the shots since power-up.

**Example input:** previous read 30,000, next read 500, after a power loss.

- **Your behavior:** `(500 - 30000 + 65536) % 65536 = 36,036` shots in 2 hours.
- **Gold behavior:** it rejects 36,036 as implausible and counts 500.

**Why it matters:** `shots` has 1,346 wrong values `[measured]`. Lost-power restarts cover 6.6% of tables, 53% recovered `[measured]`.

**After**: convert to unsigned first, take the rise around the register, and accept it only if it is plausible. The cap of 1 shot per second is **my assumption**; gold uses each job's own rate. This is the exact expression I tested:

```sql
CASE
               WHEN ((s.counter % 65536) + 65536) % 65536 - ((s.previous_counter % 65536) + 65536) % 65536 >= 0
                    AND ((s.counter % 65536) + 65536) % 65536 - ((s.previous_counter % 65536) + 65536) % 65536 <= 1.0 * (CAST(strftime('%s', s.read_at_utc) AS INTEGER) - CAST(strftime('%s', s.previous_read_at) AS INTEGER))
                   THEN ((s.counter % 65536) + 65536) % 65536 - ((s.previous_counter % 65536) + 65536) % 65536
               WHEN ((s.counter % 65536) + 65536) % 65536 - ((s.previous_counter % 65536) + 65536) % 65536 < 0
                    AND ((s.counter % 65536) + 65536) % 65536 - ((s.previous_counter % 65536) + 65536) % 65536 + 65536 <= 1.0 * (CAST(strftime('%s', s.read_at_utc) AS INTEGER) - CAST(strftime('%s', s.previous_read_at) AS INTEGER))
                   THEN ((s.counter % 65536) + 65536) % 65536 - ((s.previous_counter % 65536) + 65536) % 65536 + 65536
               ELSE ((s.counter % 65536) + 65536) % 65536   -- controller restarted: count since power-up
           END AS interval_shots
```

**How it works:** a 16-bit rollover leaves a small rise, but a restart produces a rise of tens of thousands of shots in 2 hours, which no press makes. The cap tells the two apart, and an over-the-cap rise is read as a restart (count since power-up). Converting to unsigned first also handles the collectors that show the count as negative above 32,767.

**Proof** `[estimate]`: shots went from 61% to 65% with only this fix, and from 94% to 99% on top of the id fixes. The cap needs checking against real rates.

## 5. Scrap weight `[inferred]`

**Your code, `dag.sql` 387-390:** the weight comes from the single snapshot version that was live when the ticket was booked. If that version has a null weight, kg scrap becomes 0.

**Gold:** it takes the newest non-null weight per job.

My synthetic data never produced this case, so removing the fix changed nothing. I list it as a code-reading finding, not a measured one. The fix is a lookup of the newest non-null `part_weight_g` per job (`ROW_NUMBER() OVER (PARTITION BY job ORDER BY part_weight_g IS NULL, loaded_at_utc DESC)`) and was part of the all-four run, where it made no visible difference.

## Combined result `[estimate]`

Synthetic data, 3 seeds x 400 jobs:

| | shots | parts_made | scrap_parts | started_at | run_hours | rows missed |
|---|---:|---:|---:|---:|---:|---:|
| Your dag.sql | 61% | 61% | 26% | 75% | 65% | 294 |
| All four fixes | 99% | 99% | 100% | 100% | 100% | 0 |
| Gold | ~100% | ~100% | ~84% | 100% | 100% | 0 |

Gold's scrap is lower than the patched version because my data includes the `#` unit, which gold does not map.

## Not compared

- **1904 clock (14.4% of tables, 63% recovered):** neither file converts it. Both read 10-digit seconds as 1970-based and drop the rows on a 2020-2030 range check, so it does not separate you from gold `[inferred]`.
- **Run 2 keyed `-2`:** neither file handles it `[inferred]`.
- **Window and job type:** `Week_12_DOC.md` documents the 2026-11-06 06:00 to 2026-12-06 06:00 window and says production jobs only, so your window filter and your `job_type = 'production'` match the brief. I could not show either costing you rows.
- **Incremental merge and the landing windows:** not reproduced.
- **Late-keyed job and set-aside conditions:** left out of my synthetic data.

## Recommended pattern

Normalize the keys once, in the history task, before any dedupe or join: job to `J` plus 6 digits, machine to `M-` plus 3 digits. Store the clean key, so `job_output` never sees a raw spelling. Keep the units in one lookup list so a new spelling is a one-line change. Test on a synthetic stream that contains every README condition, because the documented sample passes with the problems still in the code.
