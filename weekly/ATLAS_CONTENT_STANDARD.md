# Problem Atlas — Content Standard

This document is the source-of-truth checklist for building or updating every weekly `PROBLEM_ATLAS.html`.

## 1. Purpose

The Atlas is the visual learning guide for a weekly data-engineering challenge. It must teach the business problem and the source-to-target contract without changing or inventing the challenge brief. The challenge documentation (the corresponding `Week_X_DOC.md`, README, and official starter/brief where applicable) remains authoritative.

## 2. Required page order

Every weekly Atlas must use the same content sequence:

1. **Challenge overview** — week number, title, domain, concise business context, target objective, DATA SOURCE, and (when applicable) the source-to-target challenge-flow diagram. These elements form one unified overview card; the diagram is embedded after DATA SOURCE, not rendered as a separate section.
2. **Documented sample data** — a visible, dedicated section containing the actual sample from `Week_X_DOC.md`.
3. **Condition handling assessment** — only when a verified assessment exists; identify its source and avoid implying code inspection proves measured recovery.
4. **Learning conditions** — the week’s condition-specific lessons, retaining the six-section learning structure below.
5. **References and provenance** — link the documentation and identify which examples are documented versus illustrative.

The sample-data section must appear before the condition browser so learners can inspect the complete contract before opening individual conditions. The shared page-header sequence is: week breadcrumb, page title, short introduction, then the unified Challenge Overview. Account/sign-in controls, metrics and learning-progress controls must not appear before or interrupt that sequence; place them after the overview. A source-to-target or architecture diagram that belongs to the challenge explanation must be inside the overview card immediately after DATA SOURCE and before its requirements/summary footer. Do not leave such a diagram in a later standalone section. Do not invent a diagram when the official brief and existing Atlas content do not call for one. When a multi-stage pipeline is expressed as a sequence of source → transformations / processing → target, render it as an actual visual flow diagram using connected blocks and directional arrows; a text-only sentence with arrow characters is not a substitute. Label source tables, major processing stages and the target using the terminology supported by the official brief/DOC. Keep the diagram responsive and legible on desktop and mobile.

## 3. Documented sample data section

Use one shared section with the heading **Documented sample data**, and always divide it into these parts, in this exact order.

The corresponding `Week_X_DOC.md` must itself contain the SOURCE INVENTORY required below, generated from the official brief according to `skills/make-weekly-DOC/weekly_DOC_markdown.md`. Treat that DOC inventory as the immediate source for the Atlas inventory. Before building the Atlas, verify that the DOC inventory is consistent with the official brief. If the brief specifies metadata that the DOC omitted or marked unknown, correct the DOC first; do not carry the omission into the Atlas. Mark a detail `Not specified in DOC` only when the official brief itself does not specify it.

### A. SOURCE INVENTORY — TABLE RETENTION AND SAMPLE COUNTS

- Include one inventory row for every source table, file, stream or other independently landed input described by the official documentation.
- Use the shared columns: **Table**, **Contents and retention**, **Full-table rows**, and **Sample rows**.
- **Table:** use the exact source name from the documentation.
- **Contents and retention:** summarize what the source contains and its documented landing/generation frequency, update behavior, and retention policy. Preserve distinctions such as rolling-window retention, daily snapshot overwrite, append-only history, and event-driven file creation when the documentation states them.
- **Full-table rows:** report the documented full-table row count only when the official documentation provides it. Otherwise write `Not specified in DOC`.
- **Sample rows:** report the exact number of sample input rows shown for that source in the documented sample. Count rows from the documentation; do not estimate from screenshots, examples elsewhere, or implementation code.
- If the documentation does not specify a source's contents, frequency, update behavior or retention, state `Not specified in DOC` for that detail. Do not infer operational policies from filenames, sample dates, code, or the challenge's likely design.
- Keep full-table row counts distinct from sample row counts. Never present a sample count as a full-table count.
- Include source tables even when their retention or full-table row count is unknown. Do not omit a source merely because its metadata is incomplete.
- For a source with multiple files or partitions, follow the official documentation's stated counting grain. Explain the grain briefly when a single count could be ambiguous.
- The inventory is a compact source overview; it does not replace the complete source records in subsection C.

### B. COLUMN DICTIONARY

- Show every source table/stream and the target schema.
- Use the exact field names, types, nullability and meanings from the brief.
- If the brief does not specify a source type or meaning, write `Not specified in DOC`; do not infer a type from sample values or implementation code.
- For JSONL or semi-structured sources, show the documented envelope fields and explicitly identify collector/bookkeeping extras.
- Do not infer fields or types from an implementation when the brief defines them.

### C. SOURCE RECORDS

- Show every documented sample input row for every source, not a hand-picked subset.
- Preserve source table names, actual column headers, original row order, duplicate rows, nulls, literal strings such as `"NULL"`, absent fields, leading zeros, whitespace-sensitive values, timestamp text, and numeric formatting.
- Distinguish a missing key (`*not present*`) from a present key with JSON `null`, and from the literal text `"NULL"`.
- For JSONL, preserve the documented record values and show optional/extras when they occur in the sample.
- When a source is too wide, use a horizontally scrollable table; do not omit columns or rows to make it fit.

### D. EXPECTED TARGET OUTPUT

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
| 01–04, 10–11, 14–15 | Python | **Naive Python Execution**, **Correct Python Execution**, **Step-by-Step Python Solution** |
| 05–09, 12–13 | SQL + DAG | **Naive SQL Execution**, **Correct SQL Execution**, **Step-by-Step SQL/DAG Solution** |

For Python challenges, teach parsing, normalization, state, keying, merging, emission and finalization where relevant. Use Python code and show the incorrect and corrected behavior separately.

For SQL/DAG challenges, teach relational logic, CTEs, joins, windows, temporal/replay semantics, materialization and task dependencies where relevant. Use SQL examples and explain the role of DAG scheduling and task dependencies separately from SQL transformation logic.

The technology-specific wording is the only intended difference in the six-stage learning structure. The conceptual order, semantic meaning, visual treatment and interaction remain shared across all weeks.

## 6. Accuracy and consistency rules

- The official brief and `Week_X_DOC.md` take precedence over README summaries, reference code, and prior Atlas wording.
- The SOURCE INVENTORY in `Week_X_DOC.md` is the immediate source for the Atlas inventory, but it must be verified against the official brief. If the DOC omits a fact that the brief documents, correct the DOC before updating the Atlas; do not label that fact `Not specified in DOC`.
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
- [ ] The challenge overview contains the exact `THE CHALLENGE · WEEK XX` kicker above the challenge title, plus the separate technology/domain pill.
- [ ] The corresponding Week_X_DOC.md contains the SOURCE INVENTORY generated under weekly_DOC_markdown.md, and it has been checked against the official brief.
- [ ] Source inventory includes every documented source, its documented contents/retention behavior, full-table row count when available, and exact sample row count; unknown metadata is marked `Not specified in DOC` only when the official brief does not specify it.
- [ ] Any metadata present in the official brief but missing or incorrectly marked unknown in Week_X_DOC.md has been corrected in the DOC before Atlas generation.
- [ ] Column dictionary includes all source and target fields.
- [ ] Every documented source sample row is present.
- [ ] Every expected target row and column is present.
- [ ] Row counts match the documentation.
- [ ] Duplicate, null, absent, literal-text NULL, whitespace and timestamp details are preserved.
- [ ] Every condition has specific business context, a concrete source input, a condition-specific failure mode, corrected logic, an explicit expected result, step-by-step reasoning and meaningful validation cases.
- [ ] Every condition's source/example provenance is labeled DOCUMENTED SAMPLE, ILLUSTRATIVE EXAMPLE or CONTRACT RULE; no illustrative fixture is presented as hidden-dataset data.
- [ ] Every condition has a visible EXPECTED OUTPUT / EXPECTED BEHAVIOR block that shows the result for the same input used in the lesson.
- [ ] Any measured condition assessment is supported by a named source and is visually separate from the learner's personal completion progress.
- [ ] Six learning sections are present, remain separate, and use the standard labels and order.
- [ ] Naive and correct execution are separate sections, not combined.
- [ ] The correct technology-specific template is used (Python or SQL + DAG).
- [ ] Every condition detail uses the shared rounded condition-status pill; no week-specific plain-text ribbon or substitute status styling is introduced.
- [ ] The sidebar shows personal learning completion only; it does not duplicate measured submission labels such as Handled / Needs work.
- [ ] The page uses the shared visual tokens and responsive component patterns.
- [ ] A References & provenance heading is followed by exactly one simple paragraph with inline links—no cards, grid, second note, or separate link list.
- [ ] The references paragraph links to the correct learning overview, that week's README, exact official documentation filename, community challenge brief, and this content standard.
- [ ] Search, filters, local progress, GitHub sign-in and cloud progress sync are available.
- [ ] Links, progress controls, filters and account sync still work.
- [ ] HTML is valid, responsive and contains exactly one documented-sample panel.


## 8. Shared visual design system

All weekly pages must look like one product. **Week 10 is the canonical condition-detail design reference.** Weeks 01–09 and 11 must use the same component hierarchy, visual treatment, spacing, typography, status pill, execution panels, numbered solution steps and validation-table framing. Technology- and domain-specific content may differ, but the shared presentation must not drift. Future weeks must follow this reference from their first implementation.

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
- Documented sample-data panel and its four subsections: SOURCE INVENTORY, COLUMN DICTIONARY, SOURCE RECORDS and EXPECTED TARGET OUTPUT.
- Condition list, search/filter toolbar, progress indicator and condition detail.
- Six consistently styled condition sections with the same dot-led section headings and spacing.
- Separate business-context and technical-root-cause cards when both concepts are available in the source material; never invent a missing explanation merely to fill a card.
- Consistent source-input panels, naive/correct execution cards, code blocks, expected-output treatment, numbered step cards and validation tables. Every condition must show its expected behavior grounded in its documented input and contract.
- The Week 10 rounded `.condition-ribbon` pattern, including its handled/needs variants when an official assessment exists. Do not substitute plain text ribbons or sidebar assessment chips.
- One shared rounded condition-status pill in the detail view, when an official measured assessment exists; personal learning completion remains a separate control in the condition list.
- The simple References & provenance section: a heading followed by one paragraph with inline links (not a card grid or multi-panel layout).
- The References & provenance divider spans the full viewport width. Keep the heading and single paragraph aligned to the normal content container; implement the divider independently of that container so it reaches both viewport edges.
- Account/progress controls.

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

- **Python:** Weeks 01–04 and 10–11.
- **SQL + DAG:** Weeks 05–09 and 12.

Week 12 is assigned to SQL + DAG because its official brief and starter define a scheduled SQL DAG over durable source histories; this is a documented stack change, not a visual-template preference.

### Required challenge label

Every Atlas page must display one concise challenge label in the format:

`TECHNOLOGY · BUSINESS DOMAIN`

### Required challenge section kicker

Every Atlas page must also display the exact section kicker `THE CHALLENGE · WEEK XX`, using a zero-padded week number (for example, `THE CHALLENGE · WEEK 07`). Place it inside the challenge-overview heading, immediately above the challenge title, using the shared `.brief-kicker` treatment. The kicker, challenge title, technology/domain pill, challenge summary and DATA SOURCE must belong to one unified challenge-overview card/section (the shared `.brief` / `.problem-brief` pattern); do not render the kicker as a standalone block or separate it from the overview content. When the challenge has a source-to-target or architecture diagram, embed that diagram inside the same overview card after DATA SOURCE; do not place it as a separate card below the overview or after account/progress controls. Keep the page title, week breadcrumb, shared introduction, challenge overview and diagram in the same order and use the Week 07 page as the structural reference. Metrics and the learning-progress indicator may follow the overview, but must not split its contents. The kicker is separate from the `TECHNOLOGY · BUSINESS DOMAIN` pill; both must be visible. Do not omit the kicker on pages whose header or introduction uses a different layout. Keep the week number synchronized with the page's actual week and title.

- The technology must match the official brief, starter, and the technology assignment above. Use exactly `PYTHON` or `SQL / DAG` as appropriate.
- The business domain must summarize the business scenario in the official challenge brief. Cross-check it against the corresponding `Week_X_DOC.md` and README; do not infer it from a folder name, table name, or file format alone.
- Use the following canonical labels for the existing weeks. Keep wording consistent across the Atlas pages; update this table only when a future official brief introduces a new challenge.

| Week | Required label |
|---|---|
| 01 | `PYTHON · JSON STREAM` |
| 02 | `PYTHON · MEDIA METADATA` |
| 03 | `PYTHON · SMART-METER FEED` |
| 04 | `PYTHON · HL7 / HOSPITAL` |
| 05 | `SQL / DAG · PAYMENTS` |
| 06 | `SQL / DAG · CONTAINER TERMINAL` |
| 07 | `SQL / DAG · TRANSIT` |
| 08 | `SQL / DAG · AD INVENTORY & BILLING` |
| 09 | `SQL / DAG · ORDER & CHARGE RECONCILIATION` |
| 10 | `PYTHON · AVIATION WEATHER` |
| 11 | `PYTHON · TELECOMMUNICATIONS` |
| 12 | `SQL / DAG · PLASTIC MANUFACTURING` |

- Place the label in the Challenge overview, alongside the challenge title/type, using the shared `brief-type` visual treatment where that component exists. On pages using a different header structure, retain the same label wording and pill treatment near the introduction.
- The label is authored Atlas content, not a value dynamically fetched from DataDriven MCP. Its factual source is the official challenge brief, with DOC/README cross-checks.
- The label must not replace or duplicate the separate `DATA SOURCE` description. The latter names the actual source records/tables and must be checked independently against the official documentation.

## 11. References and provenance — single-paragraph format

Every week must end its learning content with a **References & provenance** heading followed by exactly **one paragraph** before the footer. The paragraph is the entire references component.

**Required paragraph content and link order:**

`Learning guide: [Challenge Overview](<week-specific overview path>). Source of truth: [Week N README](<README path>) and [Week N documentation](<exact documentation path>). Illustrative examples are teaching cases, not hidden-dataset records. Proposed validation cases are not claims of hidden-grader execution. [Challenge brief](<official community brief URL>). · [Atlas content standard](<relative path to this file>)`

Adapt the wording only when a statement is not applicable, and never remove the provenance distinction. Every link must point to an existing file or official URL. Use the exact filename and capitalization present in the repository.

Rules:

- Use the week-specific challenge overview that actually exists. The usual filename is `GPT_Challenge_Overview.md`; Week 08 uses `Grok_Challenge_Overview.md`. Do not assume a filename—verify the path before publishing.
- Link to the exact `README.md` and `Week_N_DOC.md` filename in that week's folder. Preserve the actual underscore, capitalization and week-number formatting used by the repository (for example, do not silently change `Week_1_DOC.md` to `Week_01_DOC.md`).
- Link the official community challenge brief for the matching week, not a guessed or copied URL.
- Link the repository's `ATLAS_CONTENT_STANDARD.md` using the correct relative path from the weekly folder.
- The paragraph must distinguish the official brief/document from supporting README and implementation materials, and must state that illustrative examples are not hidden-dataset records and proposed tests are not hidden-grader results unless they were actually run.
- Do **not** use reference cards, two-column grids, separate link rows, multiple provenance notes, source-code panels, or a second paragraph. Keep the component visually light: heading plus one paragraph with inline links.
- Keep the section before the footer and use the same heading and typography on every week.

## 12. Condition lesson specificity and expected results

A condition lesson is not complete merely because all six headings exist. Each condition must teach a concrete transformation or decision using an explicit input and a visible result. Apply this requirement to **every condition in every week**, including future weeks.

For each condition, the six stages must contain the following:

1. **Business Context & Root Cause:** explain the real operational/business situation and the technical reason the naive approach fails. Avoid generic statements that could be copied to any condition.
2. **Condition-specific Source Input:** show the relevant field names and actual values needed to reproduce the scenario. State whether the input is a documented sample, an illustrative fixture, or a contract-only case. Identify the source record/table when documented.
3. **Naive Execution:** describe the tempting but incorrect implementation and show its concrete wrong output, lost row, duplicate, incorrect join, timestamp, amount, classification, or other failure for the displayed input. A generic sentence such as “this may fail” is not sufficient.
4. **Correct Execution:** show the corrected Python or SQL/DAG logic for the same input. Explain the decisive rule and any necessary guard, ordering, state, null handling, keying, timezone, or idempotency semantics. Clearly label pseudocode when it is not executable code.
5. **Step-by-Step Solution:** connect the source fields to the final value in small, ordered steps. The steps must explain why the correction works, not merely repeat the code.
6. **Validation Edge Cases:** include at least two meaningful, condition-specific tests with inputs and expected results. Choose relevant normal, boundary, malformed, null, duplicate, replay, out-of-order, late-arriving, or conflicting cases. Do not pad every condition with the same generic tests.

### Mandatory expected-output block

- Every condition must include an explicit **EXPECTED OUTPUT** or **EXPECTED BEHAVIOR** panel directly within or immediately after the Correct Execution section.
- The panel must show the expected result produced by the exact source input displayed in that condition. For a record transformation, show the resulting target fields/row. For an aggregation, join, stateful stream, or DAG condition, show the resulting row set, key count, aggregate, or materialized behavior that the rule produces.
- Make wrong and correct results easy to compare. When useful, show the naive result next to the corrected result, but never omit the corrected expected result.
- Use exact values where they can be derived from the official contract and displayed input. Where the scenario is illustrative, label the output **ILLUSTRATIVE** and keep it internally consistent with the input and transformation.
- Do not invent a result to fill the panel. If the source contract does not determine a value, explain what is unknown and show only the behavior that is supported.
- Preserve target field names, types, null behavior, ordering/grain and formatting. Do not imply that an illustrative output is a hidden-dataset record or measured score.

### Assessment and personal progress are different things

- A **measured submission assessment** (for example, `Handled` / `Needs work`) describes an observed challenge submission result. Include it only when an authoritative README/result table or verified evaluation supports it.
- A **personal learning completion state** (for example, a learner's checkmark or “understood” count) describes the learner's progress through the Atlas. It is not a measured submission result.
- Never substitute one for the other, merge their counts, or present a measured assessment as the learner's personal progress.
- When an official measured condition assessment exists, keep the status in the condition detail header as the shared rounded pill. Keep the sidebar focused on condition number/title and the learner's personal completion checkmark; do not add a second Handled / Needs work label to each sidebar row.
- If no verified per-condition assessment exists, omit the measured status entirely. Never estimate or infer it from code, lesson completion, sample coverage, or a total score.

## 13. Shared condition pill and pre-publication regression gate

Use one shared condition-status pill for every weekly page. The pill belongs in the condition detail header and must use the same rounded capsule treatment, spacing, typography, dot indicator, border, and status colors across weeks. Its semantic states are:

- **Handled:** shared green/teal pill.
- **Needs work:** shared amber pill.

The exact text remains visible inside the pill (for example, `CONDITION 01 / 24 · Topic · Needs work`). Keep the pill responsive and readable on narrow screens. Do not replace it with an unboxed ribbon, plain text, a rectangular micro-chip, or week-specific styling. If no measured assessment exists, use the shared neutral condition header without a fabricated status.

Before publishing or updating any week, run this regression gate and fix every failure:

- [ ] **References:** exactly one References & provenance section; exactly one paragraph after its heading; all five destinations (overview, README, official DOC, community brief, Atlas standard) exist and resolve correctly.
- [ ] **Lesson completeness:** every condition has all six stages, a specific input, a concrete naive failure, corrected logic, explicit expected output, and at least two meaningful validation cases.
- [ ] **Expected outputs:** expected outputs correspond to the displayed input; calculations, timestamps, keys, nulls, row counts and target field names are internally consistent.
- [ ] **Assessment integrity:** measured statuses match the authoritative source and preserve the original condition order; no unverified status is added.
- [ ] **Progress separation:** the sidebar shows personal progress only; measured status is shown only in the detail pill.
- [ ] **Visual consistency:** condition pills, section headings, panels, typography and mobile behavior match the shared design system.
- [ ] **Functionality:** search, filters, learner checkmarks, local persistence, GitHub sign-in and cloud sync still work.
- [ ] **Technical validity:** HTML structure is balanced, JavaScript parses, all internal links resolve, there are no duplicate IDs, and the page works at desktop and mobile widths.

Do not consider a week ready to publish merely because it looks correct in a screenshot. The content, links, interaction behavior and regression checks above are all release requirements.

## 7. HTML document integrity and cross-week isolation

Every PROBLEM_ATLAS.html is one standalone HTML document. Never append or embed another week's complete page.

Before editing:
- Fetch the exact target week's current file and its current SHA.
- Confirm the target folder, week number, title and week-specific slug from authoritative files.
- Use other weeks only as visual/content references. Never use their entire HTML as the target file's base or concatenate their page-level markup, styles, scripts, initialization or condition data.
- Preserve only the target week's own authentication/progress-sync configuration. Keep its slug, localStorage/progress keys, Supabase identifiers, page title, breadcrumb, footer, sample data and condition data week-specific.

Before committing, verify:
1. Exactly one doctype, one <html> pair, one <head> pair and one <body> pair.
2. No nested or second HTML document and no content after the final </html> except whitespace.
3. No duplicate Supabase library include, initialization block, auth/progress handler, page-level script, condition array, DOM ID or event listener.
4. The configured week slug/title and all sample/condition content match the target week.
5. Search the entire final HTML for the previous week's slug, title, distinctive headings and sample identifiers. Any unexplained cross-week match blocks publication.
6. Inspect the complete diff against the fetched target file. Explain every changed block; reject unexplained large copied sections or wholesale replacement.
7. Re-fetch the committed file and repeat the structural and cross-week checks on the repository version.

If any check fails, do not commit. Rebuild from the correct target-week sources and rerun the checks. Report checks that could not be performed as unverified. Do not repair an existing week unless the user explicitly authorizes that specific update.


## 7. Cross-week condition taxonomy

Every learning condition must use the shared taxonomy defined in [CONDITION_TAXONOMY.md](./CONDITION_TAXONOMY.md). The taxonomy classifies the engineering problem being tested, not the language, SQL function, or implementation pattern.

### Required condition metadata

- **Primary category:** exactly one canonical category ID (for example, `DSR-04`, `BDT-02`, or `DPI-01`), stored as `primaryCategory` in the Atlas condition metadata.
- **Secondary tags:** zero or more canonical category IDs, stored as `secondaryTags` and used only when a second concern is independently relevant to the condition.
- **Legacy topic:** preserve the existing human-readable, week-specific topic/category field and its filter; it must not replace the canonical primary category.
- **Visible label:** show the primary category ID on each condition-list item; show secondary tags where present in the condition detail.
- **Filters:** provide a separate primary-category filter while retaining search and the legacy topic/category filter. Clearing filters must reset both filters.
- **Cross-week discovery:** link the root homepage to `CONDITION_TAXONOMY.html`, which searches all mapped conditions and filters by primary category and week.
- **Condition title:** describe the problem being solved; do not rename conditions solely to fit a taxonomy label.

### Classification rules

1. Classify from the official brief and `Week_X_DOC.md`; use existing Atlas examples only as supporting context. Never infer a requirement from hidden data or a submission's observed score alone.
2. Assign one primary category based on the condition's main failure mode. Add secondary tags only for independently testable cross-cutting requirements.
3. Keep the processing-priority sequence distinct from category assignment: normalize time representation (DSR-04), resolve entity identity (BDT-02), establish row identity and deduplication (DPI-01), then apply the remaining business and processing rules where required.
4. A condition about parsing/converting a timestamp is DSR-04; a condition about which business date, shift, week, or effective rate applies is BDT-05.
5. A condition about resolving a record to a real-world entity is BDT-02; a condition about a stable row key or one-row-per-key behavior is DPI-01.
6. Duplicate identity and replay semantics are distinct. Use DPI-01 for duplicate rows / uniqueness; use DPI-03 for late arrival, replay, ordering, or reprocessing behavior. Use both only when both requirements are independently tested.
7. Preserve the existing condition IDs and progress-storage identifiers. Taxonomy rollout must not renumber conditions or change the Supabase progress key contract.
8. The condition browser must allow filtering by canonical primary category. Existing search and legacy topic filters may remain available.
9. A category must not be added to a condition unless the source requirement supports it. If a mapping is genuinely ambiguous, mark it for review in the rollout catalog instead of silently guessing.

### Rollout and validation

- Maintain a cross-week mapping inventory with week, condition ID, condition title, primary category, secondary tags, and source rationale.
- Verify that every condition has exactly one valid primary category and that every secondary tag is a valid category ID.
- Verify that the number of mapped conditions equals the number of condition records in that week's Atlas.
- Check that category filters, search, selection, and local/cloud learning progress still work after page updates.
- Do not claim browser interaction tests unless they were actually run.
- Apply the taxonomy consistently to all existing and future weekly Atlas pages; do not modify challenge source requirements or rewrite unrelated learning content as part of classification.


## 14. New-week execution entry point

For a newly released challenge, the end-to-end orchestration contract is `skills/weekly-challenge-one-shot-workflow/SKILL.md`. When the user names a new week and asks to do all tasks, use that workflow to coordinate the canonical DOC, challenge overview, submission analysis, optional PostgreSQL companion, Problem Atlas, taxonomy mapping/browser, homepage reconciliation, QA and rollback checkpoints. This entry point does not weaken the existing source-accuracy, no-overwrite, week-isolation, taxonomy, or verification requirements in this standard.
