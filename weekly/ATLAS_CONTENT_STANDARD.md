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

Every condition must use the same six learning stages, in this exact order. Keep the six stages as separate sections; never combine stages 3 and 4 into one comparison panel.

### Shared learning sequence

1. **Business Context & Root Cause**
2. **Condition-specific Source Input**
3. **Naive Execution**
4. **Correct Execution**
5. **Step-by-Step Solution**
6. **Validation Edge Cases**

### Technology-specific templates

Use the technology that the weekly challenge actually requires. Do not change the challenge's stack to make its Atlas page resemble another week.

| Weeks | Technology | Required wording for stages 3–5 |
|---|---|---|
| 01–04, 10–11 | Python | **Naive Python Execution**, **Correct Python Execution**, **Step-by-Step Python Solution** |
| 05–09 | SQL + DAG | **Naive SQL Execution**, **Correct SQL Execution**, **Step-by-Step SQL/DAG Solution** |

For Python challenges, teach parsing, normalization, state, keying, merging, emission and finalization where relevant. Use Python code and show the incorrect and corrected behavior separately.

For SQL/DAG challenges, teach relational logic, CTEs, joins, windows, temporal/replay semantics, materialization and task dependencies where relevant. Use SQL examples and explain the role of DAG scheduling and task dependencies separately from SQL transformation logic.

The technology-specific wording is the only intended difference in the six-stage learning structure. The conceptual order, semantic meaning, visual treatment and interaction remain shared across all weeks.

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
- [ ] The correct technology-specific template is used (Python or SQL + DAG).
- [ ] Naive and correct execution are separate sections, not combined.
- [ ] The six learning stages use the standard labels and order.
- [ ] The page uses the shared visual tokens and responsive component patterns.
- [ ] A References & provenance section links to the authoritative weekly documentation and README.
- [ ] Search, filters, local progress, GitHub sign-in and cloud progress sync are available.
- [ ] Links, progress controls, filters and account sync still work.
- [ ] HTML is valid, responsive and contains exactly one documented-sample panel.


## 8. Shared visual design system

All weekly pages must look like one product. Use the Week 08–10 visual language as the baseline; Week 11 and any future week must use the same design tokens and component conventions.

### Design tokens

Use these shared CSS custom properties unless an accessibility or browser constraint requires a documented adjustment:

```css
:root {
  color-scheme: dark;
  --bg: #081326;
  --panel: #101f38;
  --line: #28466c;
  --blue: #55aaff;
  --cyan: #42e2c0;
  --green: #35d9a5;
  --red: #ff6475;
  --amber: #ffbd59;
  --muted: #9eb3cf;
  --text: #edf4ff;
}
```

Use Inter where available, with a system sans-serif fallback. Use the same dark navy page background, blue/cyan accents, muted supporting text, bordered panels, rounded cards and consistent spacing. Do not introduce a separate week-specific theme.

### Shared components

Keep the same visual treatment for:
- Week label, page title, introduction and challenge overview.
- Source-to-target challenge-flow diagram.
- Documented sample-data panel and its three subsections.
- Condition list, search/filter toolbar, progress indicator and condition detail.
- Naive/correct execution panels, code blocks, expected-output panels and validation tables.
- References & provenance panel and account/progress controls.

Preserve distinctive diagrams and content that belong to a specific business domain. Standardization applies to their framing, typography, spacing and responsive behavior—not to the diagram's subject matter.

### Responsive and accessible behavior

- Support desktop, tablet and mobile widths without horizontal page overflow.
- Put wide source and target tables in horizontally scrollable containers; never remove required columns or rows to fit a small screen.
- Keep headings in a logical hierarchy, provide accessible names for search/filter controls, and preserve keyboard focus visibility.
- Use semantic buttons and links; do not make non-interactive text look clickable.
- Keep status and progress updates perceivable to assistive technology.

## 9. Shared interactive behavior

Every week must provide the same interaction model while retaining its own condition data:

1. **Search and filters:** search the week's condition content and filter by its documented category/topic. Clearing filters must restore the complete list.
2. **Local learning progress:** allow each condition to be marked understood. Save progress locally so it remains available when signed out or temporarily offline.
3. **GitHub sign-in and cloud sync:** use the established Supabase GitHub OAuth connection and the shared `atlas_progress` table. Scope records by the user's ID, the exact `week_slug`, and `scenario_id`.
4. **Safe import behavior:** offer local-progress import when the signed-in user's cloud progress for that week is empty. Do not silently overwrite existing cloud progress with local state.
5. **Reset behavior:** require an explicit confirmation before clearing progress. A cancelled confirmation must never delete cloud progress.
6. **Graceful fallback:** when Supabase or the network is unavailable, keep the lesson, search, filters and local progress usable, and show a clear status message.

Do not change the existing Supabase project, OAuth configuration, table schema, week slugs or progress-key semantics as part of a visual/content standardization. Do not place a service-role key or other privileged secret in client-side HTML.

## 10. Technology assignment and page inventory

The current repository's technology assignment is:

- **Python:** Weeks 01–04 and 10–11.
- **SQL + DAG:** Weeks 05–09.

Use this mapping when choosing the learning template. If a future challenge changes its implementation stack, update this inventory and document the reason before changing that week's template.

## 11. References and provenance panel

Every week must end its learning content with a clearly labelled **References & provenance** section before the footer. It must link to that week's authoritative `Week_X_DOC.md` and `README.md` files using their exact filenames.

The panel must explain that:
- The official brief and weekly document are authoritative for the business problem, source schema, sample records and expected output.
- README files and implementation/reference code provide supporting context, but do not override the official brief.
- Condition examples must be labelled **DOCUMENTED SAMPLE**, **ILLUSTRATIVE EXAMPLE** or **CONTRACT RULE** according to Section 4.
- Proposed validation examples must not be presented as results from a hidden evaluator unless that evaluator was actually run and the result is documented.
