---
name: gauntlet-sql-dag
description: Build a high-scoring SQL DAG (dag.sql with a dag.yml header and one SELECT per task, plus *_history tables) for a DataDriven "Gauntlet" weekly SQL challenge, in any domain. Use whenever the user shares a new SQL week's README or DOC (raw tables with nightly loads and limited retention, _batch_id / _loaded_at columns, a target table, "dag.sql", "gold_submit.sql", unique_key, merge), asks to write, review or fix a dag.sql, asks why a SQL week scored low or 0, or wants hidden test cases for a SQL week. Covers the strategy, a runnable template, and a local night-by-night simulator. Not for Python handler weeks (use gauntlet-python-handler).
---

# Gauntlet SQL DAG

Strategy from the SQL weeks 5, 6, 7, 8, 9, 12 and 13 of `datadriven-practice`. The domain changes every week; the platform rules and the kinds of mess repeat.
Python weeks have their own skill: `gauntlet-python-handler`. The `*_history` configuration (retention, columns, unique key) has its own skill too: `history_table_config`; use it for the history part and use this skill for everything around it.

## Files

- `assets/dag_template.sql`: runnable DAG. Toy domain (orders + exchange rates) showing the full shape: clean, parse, history, newest non-null, as-of join, filters last. Replace the columns, keep the structure.
- `assets/dag_harness.py`: simulates the platform in SQLite, night by night (retention, merge, table rebuild), crashes loudly, and scores the final table: rows built, rows matched no record, second rows, per-column right / wrong / missed. Edit only its `[WEEK]` block.
- `references/sql_condition_catalog.md`: recurring messes and their SQL fixes, with the week that taught each.
- `references/sql_design_decisions.md`: scoring maths, platform rules, task design, dialect notes, mistakes that cost points before.
- `references/sql_snippets.md`: copy-paste SQL for null markers, keys, numbers, times, enums, JSON guards, newest-non-null, as-of joins, dedupe, gaps.

## Workflow (follow in order)

1. **Read the DOC/README as a contract.**
   Write down: the grain (what is "1 row"), the key and how it is spelled in each source, every target column with type and nullability, retention of each source table, load columns (`_batch_id`, `_loaded_at`), the scoring table, and which dialect functions are allowed.
2. **Turn every sentence of the story and the Notes into a hidden condition.** One sentence = one scenario in the harness. Check each against `references/sql_condition_catalog.md`.
3. **Design the tasks before writing SQL.**
   - One `*_history` task per source that has retention shorter than the history needed (use `history_table_config`). Merge on a key that includes the load stamp so every copy is kept.
   - One or a few downstream tasks that build the final table from history only, never from raw.
   - Keep the number of tasks small and the SQL linear (see decisions, section 4).
4. **Write the SQL in layers inside each task:** clean (null markers, trim) -> parse (key, number, time, enum, each guarded) -> semantics (newest non-null, as-of joins, dedupe, filters last).
5. **Run the harness** (`python dag_harness.py dag.sql`): it must not crash, must build every expected row, and must show 0 wrong, 0 missed, 0 second rows, 0 rows matched no record. Add one scenario per README sentence first; if the harness is green on a scenario you did not model, the harness is wrong, not the SQL.
6. **After the score arrives**, compare the README's condition table (and its "rows built of expected") with the scenarios. Add each miss to the catalog.

## Non-negotiable rules

- **A task that raises loses the whole run (score 0, week 5).** Never call a function that can fail on dirty text: guard `json_extract` with `json_valid`, `CAST` after a shape check, date functions after a `GLOB`, `printf`/`substr` on non-NULL values.
- **Rows that are not built cost every column of the entity.** Most points in weeks 6-9 were lost because a key was rejected too strictly or a join used a non-canonical key. Normalize the key once, in the parse layer, and join on it everywhere.
- **Canonical keys on both sides of every join.** Same function, same spelling, before the join, not inside the ON clause of a different task.
- **A row that should not exist, or a second row for a key, costs -2.** One row per grain in the final table; filter test and internal records; check fan-out after each join.
- **Newest NON-NULL per column, not newest row**, unless the README says otherwise. Later copies are often missing fields.
- **Null beats a guess.** Right = +1, null where a value existed = 0, wrong = -1. Map aliases only when the README says so.
- **Filters last.** Canonicalize everything first, then filter; otherwise you drop rows whose test flag was spelled differently.
- **Plain SQL.** One SELECT per task, CTEs instead of helper objects, no `CREATE FUNCTION`; use only functions the README allows.
- **Keep the work small.** Fewer tasks, one pass per window function family, no correlated subqueries on large tables (tie-break is work per record).

## Reply style when helping the user

Explain choices briefly, name every guess ("I assumed an unknown status is NULL"), report the harness numbers, keep code comments in English. If the user wants to learn from a Postgres version, write a plain CTE companion (no functions), as in earlier weeks.
