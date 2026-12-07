# Week 12 – The Shot: dag.sql vs gold_submit.sql

**Score:** 0.5867 (#3 of 3)  
**Rows:** 5,791 of 7,168  
**Biggest column gaps:** scrap_parts (58 %), shots / parts_made (62 %), run_hours (66 %), started_at (79 %)

## Why the score sits in the mid-50s

The submission builds a working incremental skeleton and correctly computes simple rising-counter intervals for clean jobs. It loses the majority of the remaining points on five clusters of industrial edge cases that the gold solution handles systematically:

1. Incomplete job / machine ID canonicalization  
2. Naïve 16-bit wrap (no rate gate → power-loss restarts counted as wraps)  
3. Scrap units limited to `pcs` / `kg`  
4. No cavity SCD (mold-fix mid-job)  
5. Missing trial-job filter and several timestamp / dual-collector cases  

## Impact ranking

| Rank | Issue | Approx. cost | Status in dag.sql |
|------|-------|--------------|-------------------|
| 1 | Job ID normalization (digits-only, J-/j-, -2 run suffix, lower-case) | High | Minimal trim / null-text only |
| 2 | Counter wrap vs power-loss restart (rate heuristic) | High | Always treat decrease as modular wrap |
| 3 | Scrap unit map (g / lb / oz / ea / pc / shots) + weight conversion | High | Only `pcs` and `kg` |
| 4 | Machine tag normalization (M-14 ≡ M-014, dual collectors) | Medium | No padding / alias |
| 5 | Cavity SCD (mold fix changes cavities mid-run) | Medium | Single latest cavities value |
| 6 | Trial job exclusion | Low-Medium | None |
| 7 | 1904-epoch timestamps / signed counter / quality filters | Medium | Partial epoch handling |
| 8 | History retention / late copies / multi-file reads | Medium | Basic merge, no sensors |

---

### 1. Job ID normalization

**Your current code (before)** — shot_counts / scrap / jobs parsers keep the raw job string after a light null-text strip:

```sql
CASE WHEN upper(job_text) IN ('NULL', 'NONE', 'NA', 'N/A', '-') THEN NULL
     WHEN substr(job_text, -2) = '.0' ... THEN substr(...)
     ELSE job_text END AS job
```

**Proposed change (after)** — canonicalize every form to `J` + 6 zero-padded digits (strip run suffix `-2`):

```sql
CASE
  WHEN j0 IN ('', 'NULL', 'NONE', 'N/A', 'NA', 'IDLE', '-', '--', '0', '000000') THEN NULL
  WHEN j0 GLOB 'J[0-9]*' AND SUBSTR(j0, 2) NOT GLOB '*[^0-9]*'
    THEN 'J' || SUBSTR('000000' || SUBSTR(j0, 2), -6)
  WHEN j0 GLOB 'J[-_ ][0-9]*' ...
  WHEN j0 GLOB '[0-9]*' AND LENGTH(j0) BETWEEN 1 AND 7
    THEN 'J' || SUBSTR('000000' || j0, -6)
  -- also strip trailing -N run marker before the digit check
  ELSE NULL
END AS job
```

**Explanation:** Older panels have only a number pad; tablets accept free text. `104233`, `j-104233`, `J104233-2` are the same job. Without a single key, shots and scrap never join the planning snapshot → whole jobs missing from output.

**Example input:** shot row job=`104233`, scrap job=`j-104233`, jobs snapshot job=`J104233`  
**Your behavior:** three distinct keys → no row or zero shots/scrap  
**Gold behavior:** all become `J104233` → one complete row  

**What to change:** apply the same normalizer in all three history tasks and in the final join keys.

---

### 2. Counter wrap vs power-loss restart

**Your current code (before)** — eligible_intervals:

```sql
CASE
  WHEN s.counter >= s.previous_counter THEN s.counter - s.previous_counter
  WHEN s.counter = 0 AND s.previous_counter < 65535 THEN 0
  ELSE (s.counter - s.previous_counter + 65536) % 65536
END AS interval_shots
```

**Proposed change (after)** — compute a per-job (and per-machine fallback) rate from clean rising intervals; only accept a modular wrap when the implied delta is plausible for the elapsed seconds:

```sql
CASE
  WHEN counter_u16 >= prev_counter THEN counter_u16 - prev_counter
  ELSE
    CASE
      WHEN (65536 - prev_counter + counter_u16) <= 32768
       AND (65536 - prev_counter + counter_u16)
           <= (COALESCE(job_rate_per_s, mach_rate_per_s, 0.35) * dt_s * 1.8 + 200)
      THEN 65536 - prev_counter + counter_u16
      ELSE counter_u16   -- treat as restart from 0 after power loss
    END
END AS shots_delta
```

**Explanation:** A real 16-bit wrap produces a modest rise. A power-loss restart produces a jump of tens of thousands of shots in a two-hour window — impossible for any machine. The rate gate recovers the correct shot count and avoids inflating run_hours / parts_made.

**Example:** prev=65000, next=200, dt=7200 s, typical rate ≈ 0.2 shots/s  
- Naïve modular → 722 shots (wrong)  
- Rate gate → restart → 200 shots (correct)

---

### 3. Scrap unit vocabulary and weight conversion

**Your current code (before)**:

```sql
CASE
  WHEN s.unit = 'pcs' THEN CAST(ROUND(s.qty) AS INTEGER)
  WHEN s.unit = 'kg' AND j.part_weight_g > 0
    THEN CAST(ROUND(s.qty * 1000.0 / j.part_weight_g) AS INTEGER)
  ELSE 0
END
```

**Proposed change (after)** — expand the unit map and convert every mass unit through `part_weight_g`:

```sql
CASE
  WHEN unit_norm = 'pcs' THEN ROUND(qty_val)
  WHEN unit_norm = 'kg' AND part_weight_g > 0 THEN ROUND(qty_val * 1000.0 / part_weight_g)
  WHEN unit_norm = 'g'  AND part_weight_g > 0 THEN ROUND(qty_val / part_weight_g)
  WHEN unit_norm = 'lb' AND part_weight_g > 0 THEN ROUND(qty_val * 453.59237 / part_weight_g)
  WHEN unit_norm = 'oz' AND part_weight_g > 0 THEN ROUND(qty_val * 28.349523125 / part_weight_g)
  ELSE 0
END
```

Also normalize synonyms at parse time: `ea`/`pc`/`piece`/`each` → `pcs`; `lbs`/`#` → `lb`; etc. Negative tickets (scrap taken back) are summed; clamp final scrap_parts at ≥ 0.

**Explanation:** Plants book scrap by weight on scales set to lb, g or kg, and some tablets use `ea`/`pc`. Ignoring those units zeros scrap_parts for a large share of tickets.

---

### 4. Machine tag normalization & dual collectors

**Your current code (before):** keeps the raw machine string.

**Proposed change (after):**

```sql
CASE
  WHEN m0 GLOB 'M-[0-9]*' THEN 'M-' || SUBSTR('000' || SUBSTR(m0, 3), -3)
  WHEN m0 GLOB 'M[0-9]*'  THEN 'M-' || SUBSTR('000' || SUBSTR(m0, 2), -3)
  WHEN m0 GLOB '[0-9]*'   THEN 'M-' || SUBSTR('000' || m0, -3)
  ELSE m0
END AS machine
```

**Explanation:** During a collector migration both the old (`M-014`) and new (`M-14`) tags log the same counter. Without padding they appear as two machines and the job is counted twice.

---

### 5. Cavity SCD (mold fix mid-job)

**Your current code (before):** joins the latest cavities value (or a simple LEAD window on loaded_at) for the whole job.

**Proposed change (after):**

```sql
cav_changes AS (
  SELECT job, cavities, loaded_epoch,
         LEAD(loaded_epoch) OVER (PARTITION BY job ORDER BY loaded_epoch) AS next_loaded_epoch
  FROM (
    SELECT job, cavities, loaded_epoch,
           LAG(cavities) OVER (PARTITION BY job ORDER BY loaded_epoch) AS prev
    FROM jobs_history WHERE cavities IS NOT NULL
  )
  WHERE prev IS NULL OR cavities != prev
),
cav_scd AS (
  SELECT job, cavities,
         CASE WHEN ROW_NUMBER() OVER (...) = 1 THEN 0 ELSE loaded_epoch END AS valid_from,
         COALESCE(next_loaded_epoch, 9999999999) AS valid_to
  FROM cav_changes
)
-- then
SUM(shots_delta * COALESCE(c.cavities, 0))
FROM interval_shots i
LEFT JOIN cav_scd c ON c.job = i.job
  AND i.read_at_epoch >= c.valid_from
  AND i.read_at_epoch <  c.valid_to
```

**Explanation:** After a cavity is blocked overnight the planning snapshot shows the new count. Shots before the change still produced the old cavity count. A single cavities value under- or over-counts parts_made.

---

### 6. Trial jobs and other filters

Gold excludes rows where `COALESCE(job_type, 'production') = 'trial'`. Quality must be the good-poll value (192 / 0xC0 / GOOD); signed counters in the upper half of the 16-bit range are rewritten to unsigned (`x + 65536` when −32768 ≤ x < 0).

---

### Recommended pattern skeleton

```sql
/* dag.yml
   sensors for each source + incremental history (merge on natural key)
   + final table job_output
*/

-- history tasks: aggressive ID / timestamp / counter / unit parsers
--   → store canonical machine, job, counter_u16, read_at_epoch, quality_ok, unit_norm …

-- job_output
WITH valid_reads AS ( … quality_ok = 1 … ),
same_job_intervals AS ( LAG over machine ordered by epoch ),
job_rates / machine_rates AS ( rate from clean rising intervals ),
interval_shots AS ( rate-gated wrap logic ),
cav_scd AS ( version cavities on change ),
job_meta AS ( last-non-null part / weight / type ),
job_prod AS ( SUM shots_delta, SUM shots_delta * cavities ),
job_scrap AS ( multi-unit conversion ),
SELECT … WHERE job_type != 'trial'
```

The skeleton above recovers the bulk of the missing rows. Remaining point losses after implementing it are almost entirely the long tail of timestamp and dual-collector edge cases already covered by the gold parsers.
