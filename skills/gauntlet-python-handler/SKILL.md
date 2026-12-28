---
name: gauntlet-python-handler
description: Build a high-scoring Python handler (class Handler with process(raw) and finalize(), standard library only) for a DataDriven "Gauntlet" weekly data-cleaning challenge, in any domain. Use whenever the user shares a new week's Week_N_DOC.md task statement (raw JSON-line stream, target table, scoring, "process(raw)", "finalize()", drop/freeze dates), asks to write, review or improve a handler.py, asks for hidden test cases or edge cases for a week, or mentions The Handoff, The Tap, datadriven-practice or the Gauntlet. Covers the shared strategy, a runnable template and a test harness. Not for SQL weeks (dag.sql): use the `gauntlet-sql-dag` skill for those.
---

# Gauntlet Python handler

Strategy distilled from Python weeks 1, 2, 3, 4, 10, 11 and "The Tap" (score 0.8539, rank #2 of 9).
Domains change every week; the mess does not. For SQL weeks (dag.sql) use `gauntlet-sql-dag` instead; the data messes in `condition_catalog.md` still apply there. Reuse the skeleton, rewrite only the week-specific part.

## Files

- `assets/handler_template.py`: runnable skeleton. Edit block **[A] CONFIG** and block **[B] FIELD CLEANERS + ROW BUILDING** only.
- `assets/test_harness.py`: structure wrappers, duplicate checks, split-line check, random combinations, and a 1M-line speed and memory run. Edit only its `[WEEK]` block.
- `assets/example_the_tap_handler.py`: the full graded handler of "The Tap" (0.8539). Look here for worked patterns: next-sign-in attribution with late data, event time from two device stamps, early resolution with a closeness limit.
- `references/condition_catalog.md`: every recurring mess, the fix, and which week taught it. Read it while turning the DOC into test cases.
- `references/design_decisions.md`: scoring maths, emit and memory patterns, tie-breaks, mistakes that cost points before.

## Inputs: what you have before and after grading

- **Before submitting you only have `Week_N_DOC.md`.** The platform README (with the "What the stream held" table: every condition, its share of the stream, how well it was recovered) is published only after the week is graded. So the hidden conditions must be *inferred*, not read.
- **Where the hints live in the DOC:**
  1. *The mess* paragraph in the story: each clause names a condition (a retry, a clock set by the owner, an old SDK release...).
  2. *Notes*: each bullet is a rule the grader applies; some state a convention outright.
  3. *Target table*: the contract text per column (casing, format, "null when ...", "a number is wrong").
  4. *Source inventory and sample rows*: field types, retention, and oddities in the 10 sample rows (mixed case ids, ids of a different shape, placeholder values, extra bookkeeping columns, NULLs).
  5. *Scoring* and *Execution schedule*: points per outcome, allowed imports, memory, runtime, drop and freeze dates.
- **Prior for what a hidden stream usually holds** (from the graded weeks 1-3): key order changes ~30%, nulls spelled as strings 15-30%, export bookkeeping fields ~10%, padding and casing 6-12%, nesting 4-10%, epoch seconds or millis 4-8%, mixed date formats 4-8%, numbers as strings ~5%, broken JSON 2-6%, duplicates 2-4%, truncated lines under 1%. Cover the frequent ones first; a rare one is worth a test only if the DOC hints at it.
- **After grading**, the README table replaces the guesses with facts: add every condition with "Handled: no" or low recovery to the catalog (workflow step 6).

## Workflow (follow in order)

1. **Read Week_N_DOC.md as a scoring contract, not a story.**
   Write down: the key (what is "1 row"), each column's type and nullability, the scoring table (right = +1, null where a value existed = 0, wrong = -1, extra or second row for a key = -2), and which row is scored (first or last).
2. **Turn every sentence of the story into a hidden condition.**
   The "mess" paragraph and the Notes list are the only hints about the hidden data. One sentence = one test case. Example: "an upload that gets no reply is sent again" = duplicates with *different* arrival times.
   Also check each condition against `references/condition_catalog.md`; most weeks reuse 70% of it.
3. **Decide the emit policy before writing code** (see design_decisions.md): which key, first-wins or newest-wins, what must wait for `finalize()`, how much memory that costs at 1M lines.
4. **Copy the template, fill block [A] then [B].** Keep the layers separate:
   - Layer 1, `normalize_line`: raw text to a flat dict of canonical names. Never week specific. It already repairs prefix/BOM/junk, double encoding, truncation, split lines, nesting, envelopes, key casing, query strings.
   - Layer 2, cleaners: one small function per column (`_text`, `_epoch`, `parse_number`, `norm_enum`, `norm_id`, plus week specific ones).
   - Layer 3, semantics: dedupe, merge, attribution, ordering. This is where weeks differ most.
   - Layer 4, emit: return rows from `process` as early as the semantics allow; keep only compact tuples for what must wait.
5. **Test before submitting** (`python test_harness.py handler`): sample rows exact, one case per DOC sentence, random combinations, then 1M lines for time and memory. Add an oracle test for any rule that depends on arrival order (see "late data").
6. **After the score arrives**, compare the platform README's condition table (it appears only after grading) with your cases. A condition with "Handled: no" or low recovery is a missing test; add it to the catalog.

## Non-negotiable rules

- **Never crash, never stall.** `process` catches `Exception` and returns `[]`. A crash or out-of-memory run scores 0 (week 4 lost everything by holding all rows until `finalize`).
- **Emit each key once.** A second row for a key costs -2 each; weeks 1 and 10 lost hundreds of thousands of points. Track emitted keys in a `set` of `hash(key)`.
- **Null beats a guess.** A wrong value is -1, a null is 0, a right value is +1. Only map an alias or infer a value when it is right more than half the time; otherwise null. Follow the contract's exact wording ("anything else is null").
- **Never invent a key.** A row whose key matches no expected row is -2. A truncated key, a non-UUID id, a missing key: no row.
- **Rows that should not exist** (test builds, internal records, bookkeeping lines) are -2: drop them early.
- **Cheap per record.** Equal scores are ranked by work per record: cache repeated values (`_memo`), no per-line regex compilation, no needless copies.
- **Memory budget 512 MB, 10 min.** Measure with the harness at 1M lines; keep state per key as small tuples, free state as soon as a row is final.
- **Standard library only**, and only the imports the DOC allows (no `bisect`, `heapq`, `uuid`, `array`: write the few lines yourself or use `collections`).

## Reply style when helping the user

Explain choices briefly, name every guess ("I assumed X; check it when the score arrives"), report the exact test numbers, and keep code comments in English.
