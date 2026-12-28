# SQL design decisions and lessons

## 1. Scores so far (repo `datadriven-practice`)

| Week | Score | What to remember |
|---|---|---|
| 5 | 0 | A task raised an error on one cut-off JSON value and the run produced no rows (see its Claude_Analysis.md). Guard every parse. |
| 6 | 0.685 | The analyses of weeks 6, 7 and 9 point mainly at rows that were never built (key checks too strict, join keys not canonical). Confirm in each week's Claude_Analysis.md before relying on this. |
| 7 | 0.785 | Same family as week 6. |
| 8 | 0.842 | Best SQL score so far: use `weekly/week-08-the-auction/dag.sql` as the reference for what worked. |
| 9 | 0.668 | Same family as week 6. |
| 12 | 0.587 | Open `weekly/week-12-the-shot/Claude_Analysis.md` and add its causes to the catalog. |
| 13 | 0.418 | Open `weekly/week-13-the-timecard/Claude_Analysis.md` and add its causes to the catalog. |

I did not keep the per-week root causes in this skill. Read those two analyses and extend this table when you reuse it.

## 2. Scoring maths (same idea as the Python weeks)

| Outcome | Points | Consequence |
|---|---|---|
| Right value (a right null counts) | +1 | build every row you can |
| Null where a value existed | 0 | uncertainty is cheap |
| Wrong value | -1 | do not guess below ~50% |
| Row matching no record, or a second row for a key | -2 | one row per grain, no invented keys |
| Row never built | 0 for each of its columns | the worst silent loss: a strict key check costs everything |

Read the README's Result table for the SQL weeks: it shows rows built of expected, the rows that matched no record, and a work metric used as a tie-break.

## 3. Platform rules to read in each DOC (do not assume)

- Sources load nightly, each with a retention window; older rows disappear from the raw table. Anything needed beyond the window must be kept in a `*_history` task.
- Load stamps (`_batch_id`, `_loaded_at`) describe the load, not the entity; use them only to order copies.
- `dag.yml` header: per task `materialized` (table / incremental), `incremental_strategy` (merge / insert_overwrite), `unique_key`, `partition_by`, `depends_on`, trigger rules. Names and limits differ by week: read the header spec in the DOC.
- Overlapping windows resend rows: the same entity arrives many nights in a row.
- Allowed functions: the README lists them. SQLite-style functions (`substr`, `instr`, `glob`, `printf`, `strftime`, `json_extract`) worked in most weeks; week 9's gold used regexp functions, so verify per week.

## 4. Task design

- **History task per source** (see `history_table_config` for retention and columns): select cleaned and parsed columns plus the raw key and the load stamps; merge on `[canonical key, _loaded_at]` so a re-sent copy overwrites itself and distinct copies stay distinct.
- **Final task(s)** read history only. Standard order: rank copies per column (newest non-null) -> aggregate per entity -> as-of joins to reference tables -> derived columns -> filters.
- **Fewer, linear tasks.** Each extra task and each repeated window pass adds work. Prefer one `ROW_NUMBER` per output column family and a `MAX(CASE ...)` fold.
- **Parse once.** Do key, number and time parsing in the history task, not again downstream.
- **Join fan-out.** After every join ask "is the right side unique on the join key?" If not, dedupe it first (newest copy per key, then `LEAD` spans for as-of joins).
- **Orphans.** Child rows whose parent is missing: the README says keep (parent columns NULL) or drop; never silently lose them.

## 5. Dialect and safety notes (SQLite-style)

- `LIKE` is case-insensitive for ASCII, `GLOB` is case-sensitive and supports `[0-9]`, `[^0-9]`; use `GLOB` for shape checks.
- Integer division truncates: cast one side to REAL for ratios.
- `strftime` accepts `Z` and `+hh:mm` offsets and returns NULL for garbage, which is the safe behaviour; `datetime(x)` of an epoch needs `'unixepoch'`.
- `CAST('12abc' AS INTEGER)` is 12 in SQLite, not NULL: check the shape first.
- `json_extract` raises on malformed JSON: always `json_valid` first.
- `printf('%06d', x)` needs an integer; check with `GLOB` first.
- Aggregates ignore NULLs; `MAX(CASE ...)` is the standard "pick the one non-null" trick.
- Local time and DST: do it with an explicit offset table or the README's rule; never `datetime(x, 'localtime')`.

## 6. Test strategy

1. Run the template harness to make sure the platform emulation works (`python dag_harness.py dag_template.sql` must be green).
2. Replace the scenario in `[WEEK]`: schemas, retention, one dirty variant per README sentence, expected rows computed with the README's rules.
3. Add negative controls: temporarily remove a guard or a rule and confirm the harness fails; that proves the scenario can detect the bug.
4. Make sure the harness prints rows built = expected, no second rows, no rows matched no record, every column right.
5. Run with several seeds; a scenario that passes only for one seed is too small.

## 7. Guesses to log every week

Write each guess in the reply and add the confirmed ones (after the score) to `sql_condition_catalog.md`.
