# Problem Atlas — Content Standard

This document is the source-of-truth checklist for building or updating every weekly `PROBLEM_ATLAS.html`.

## 1. Purpose

The Atlas is the visual learning guide for a weekly data-engineering challenge. It must teach the business problem and the source-to-target contract without changing or inventing the challenge brief. The challenge documentation (the corresponding `Week_X_DOC.md`, README, and official starter/brief where applicable) remains authoritative.

## 2. Required page order

Every weekly Atlas must use the same content sequence:

1. **Challenge overview** — week number, title, domain, concise business context, target objective, and DATA SOURCE.
2. **Challenge flow** — a source → processing / business rules → target diagram or equivalent concise explanation.
3. **Documented sample data** — a visible, dedicated section containing the actual sample from `Week_X_DOC.md`.
4. **Condition handling assessment** — only when a verified assessment exists; identify its source and avoid implying code inspection proves measured recovery.
5. **Learning conditions** — the week’s condition-specific lessons, retaining the six-section learning structure below.
6. **References and provenance** — link the documentation and identify which examples are documented versus illustrative.

The sample-data section must appear before the condition browser so learners can inspect the complete contract before opening individual conditions.

## 3. Documented sample data section

Use one shared section with the heading **Documented sample data**, and always divide it into these parts:

### A. COLUMN DICTIONARY

- Show every source table/stream and the target schema.
- Use the exact field names, types, nullability and meanings from the brief.
- If the brief does not specify a source type or meaning, write `Not specified in DOC`; do not infer a type from sample values or implementation code.
- For JSONL or semi-structured sources, show the documented envelope fields and explicitly identify collector/bookkeeping extras.
- Do not infer fields or types from an implementation when the brief defines them.

### B. SOURCE RECORDS

- Show every documented sample input row for every source, not a hand-picked subset.
- Preserve source table names, actual column headers, original row order, duplicate rows, nulls, literal strings such as `"NULL"`, absent fields, leading zeros, whitespace-sensitive values, timestamp text, and numeric formatting.
- Distinguish a missing key (`*not present*`) from a present key with JSON `null`, and from the literal text `"NULL"`.
- For JSONL, preserve the documented record values and show optional/extras when they occur in the sample.
- When a source is too wide, use a horizontally scrollable table; do not omit columns or rows to make it fit.

### C. EXPECTED TARGET OUTPUT

- Show the complete documented expected output, every row and every target column, in the exact schema order.
- Preserve strict types and formatting, including integer versus text, decimal scale, timestamp timezone/precision, booleans, nulls, and exact key values.
- Include the documented target schema and key/nullability rules.
- Never derive expected output from the Atlas lesson examples or from a guessed implementation. Transcribe it from the official documentation.

Each table must identify its source and row count. Use the exact document filename as provenance. A concise note may explain special sample semantics, but it must not silently alter the data.

## 4. Condition lesson provenance

Each condition must clearly identify its example provenance:

- **DOCUMENTED SAMPLE** — the exact source values appear in the documented sample section. State which source table/record demonstrates the behavior.
- **ILLUSTRATIVE EXAMPLE** — a teaching fixture created to explain an edge case; label it explicitly and never present it as a hidden-dataset record.
- **CONTRACT RULE** — behavior required by the brief, even if the small sample does not contain a triggering row.

A documented sample may demonstrate only part of a condition. Say so; do not overclaim that the full edge case appears in the sample.

## 5. Six-section learning structure

Keep the same learning sequence across Python, SQL and DAG challenges. Adapt the language-specific implementation details, not the conceptual order:

1. **Business Context & Root Cause**
2. **Condition-specific Source Input**
3. **Naive Execution**
4. **Correct Execution**
5. **Step-by-Step Solution**
6. **Validation Edge Cases**

For SQL/DAG weeks, explain CTEs, task dependencies, joins, materialization and temporal/replay semantics where relevant. For Python handler weeks, explain parsing, state, keying, merging, emission and finalization where relevant. Do not force Python-specific terminology into SQL weeks or vice versa.

## 6. Accuracy and consistency rules

- The official brief and `Week_X_DOC.md` take precedence over README summaries, reference code, and prior Atlas wording.
- Do not modify challenge code, starter files, target schemas, sample data or scoring rules while editing Atlas content unless separately requested.
- Do not fabricate missing sample rows, expected values, source fields, condition coverage, scores or hidden-data behavior.
- Keep `DATA SOURCE` in English and describe the actual source-to-target lineage.
- Use exact source table names and exact target names.
- Keep the same visual component names and semantic labels across weeks: `COLUMN DICTIONARY`, `SOURCE RECORDS`, and `EXPECTED TARGET OUTPUT`.
- Any assessment or score must state its evidence/source and measurement basis.
- Ensure the panel is readable on desktop and mobile with horizontal scrolling for wide tables.

## 7. Update checklist

Before publishing a weekly Atlas:

- [ ] Challenge title, domain, objective and DATA SOURCE match the official brief.
- [ ] Column dictionary includes all source and target fields.
- [ ] Every documented source sample row is present.
- [ ] Every expected target row and column is present.
- [ ] Row counts match the documentation.
- [ ] Duplicate, null, absent, literal-text NULL, whitespace and timestamp details are preserved.
- [ ] Condition examples are labeled documented or illustrative.
- [ ] Six learning sections are present and use consistent names.
- [ ] Links, progress controls, filters and account sync still work.
- [ ] HTML is valid, responsive and contains exactly one documented-sample panel.
