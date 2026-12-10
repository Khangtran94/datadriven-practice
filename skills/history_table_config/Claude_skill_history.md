---
name: Claude_skill_history
description: Config a history table for the DataDriven Gauntlet SQL weeks. Use whenever Khang gives a source table with its retention, columns and sample data and asks how to config the *_history table - which incremental strategy, unique_key, dedupe order, and whether is_incremental() is needed. Also use for "history table", "unique_key", "incremental merge", "dag.yml history", "punches_history", "staff_history", or any table whose raw feed has retention / overlap / late data.
---

# Claude_skill_history

Decide how to config one `*_history` table from: **retention + columns + sample data**.
Output = a `dag.yml` block + a SQL skeleton (steps 1-4) + a short list of risks.

## Scope of a history table

History stops at step 4. Nothing else goes in.

1. `source` - read the raw table.
2. `normalized` - trim, NULL-strings -> NULL, types, timestamps -> UTC ISO. Include any logic that changes the key or the ORDER BY of the rank (trim/upper ids, epoch -> UTC).
3. `identified` - build the key (business key / composite). Drop rows whose key is NULL.
4. `deduplicated` - `ROW_NUMBER() OVER (PARTITION BY key ORDER BY batch_id DESC, loaded_at DESC, ...)`, keep `rn = 1`. Drop `rn` in the final SELECT.

NOT in history (do these in a later model / the final `table` task):
- business logic, `rn = 1` picking among versions, `valid_from` / `valid_to` (`LAG`/`LEAD`), sentinel for first version, joins to events.
- Reason: `valid_to` depends on the next row, so `merge` on `unique_key` would leave old rows stale; rules change per week; history must stay immutable and idempotent.

Keep trace columns in the final SELECT (`batch_id`, `loaded_at`...): downstream ranking needs them.

## Step A - Classify the table (from columns + sample data)

| Type | Signal in the data | What one history row means |
|---|---|---|
| **Event** | has a stable id (`event_id`, `punch_id`, `scan_id`, `edit_id`); same id may be re-sent or corrected | one row per event id (latest delivery wins) |
| **Reading** | no id; identity = entity + time (`machine + read_at_utc`, `meter_id + interval_end`) | one row per (entity, time) |
| **Versioned dimension** | entity with attributes that change (price, job, account, tariff, staff rate/badge) | one row per version: keep every version |
| **No id at all** | nothing unique in the columns | build a composite key by concatenating business columns: `COALESCE(a,'')\|\|'\|'\|\|COALESCE(b,'')...` |

## Step B - Choose unique_key

- Event -> `[<id>]`.
- Reading -> `[<entity>, <time>]`.
- Versioned dimension -> `[<entity>, <version marker>]`
  - version marker = `loaded_at_utc` / `effective_day` when the feed ships every version (`code + loaded_at_utc`, `job + loaded_at_utc`);
  - when only the latest snapshot is kept, key = entity + the attributes you must track (`employee_id, rate_from, badge`) so each change becomes a new row and old rows survive.
- No id -> composite string key `<x>_key`.
- Never put `batch_id` or `loaded_at` in the key of an Event/Reading table: it would keep duplicates instead of removing them.
- Key columns must be normalized (step 2) before the key is built.

## Step C - Choose incremental behavior from retention

| Retention of the raw source | Consequence | Config |
|---|---|---|
| Last N nights kept (overlapping files) | the same row arrives N times | `merge` + `unique_key`; dedupe in step 4 |
| Only latest snapshot kept | history table is the only memory | key includes tracked attributes (Versioned dimension) |
| Full history kept, small source | rebuild cost is low | `merge` is still fine; `is_incremental()` filter not needed |
| Large source, append-only, ids never corrected | cheap insert-only is enough | anti-join `is_incremental()` (below) |
| Late / re-delivered / backfilled batches (README mentions "late", "re-delivery", "older run") | an old row can arrive after a newer one | do NOT filter by watermark; if key is an entity id, include the ordering column in the dedupe so an older batch cannot overwrite a newer row |

Default: `materialized: incremental`, `incremental_strategy: merge`, `unique_key: [...]`.

### Use `is_incremental()` anti-join only when
- strategy is not `merge` (week 7 style), or
- the key already contains the version (insert-only is safe), and the source is big.

```sql
{% if is_incremental() %}
LEFT JOIN {{ this }} AS x ON x.<key> = d.<key>
WHERE x.<key> IS NULL
{% endif %}
```

Do NOT use anti-join when the key is an entity id and later deliveries are corrections: it only inserts new keys, so it never applies the correction.
Do NOT use a `loaded_at > max(loaded_at)` watermark: late data is lost.

## Step D - Dedupe ORDER BY

`ORDER BY batch_id DESC, loaded_at DESC` first (newest delivery wins). Add tie-breakers (`COALESCE(col,'') DESC`) only so the result is deterministic. If the README says "the newest run wins, arrival order says nothing", rank by the run/effective time, not by file order.

## Output format (always answer in this order)

1. **Type**: Event / Reading / Versioned dimension / No id - one line why.
2. **unique_key**: list + one line why.
3. **Strategy**: merge or anti-join + whether `is_incremental()` is needed + one line why (cite the retention).
4. **dag.yml block**:
```yaml
  <table>_history:
    materialized: incremental
    depends_on: [<source>]
    incremental_strategy: merge
    unique_key: ['<k1>', '<k2>']
```
5. **SQL skeleton** (steps 1-4 as CTEs, only the columns of this table).
6. **Risks**: 2-4 bullets (late data, NULL keys, timestamp formats in the sample, tie-breaks).
Keep it short. If retention, columns or sample data are missing, ask for the missing one instead of guessing.

## Worked examples (from Khang's weeks)

- `punches` (daily file, last 3 nights): Event -> `unique_key: [punch_id]`, merge, no `is_incremental()` (3x overlap, small source).
- `timecard_edits` (daily, last 3 nights): Event -> `[edit_id]`, merge.
- `staff` (nightly snapshot, only latest kept): Versioned dimension -> `[employee_id, rate_from, badge]`, merge, no `is_incremental()`.
- `shot_counts`: Reading -> `[machine, read_at_utc]`, merge.
- `jobs`, `prices`: Versioned -> `[job, loaded_at_utc]`, `[code, loaded_at_utc]`, merge.
- `trip_updates` (no id): composite `trip_update_key`, anti-join (week 7, no merge strategy).
