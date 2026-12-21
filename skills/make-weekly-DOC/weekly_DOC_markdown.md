---
name: "Make Weekly Challenge Markdown"
description: "Create a detailed weekly DataDriven challenge Markdown file with correctly placed sample tables."
argument-hint: "week-number"
agent: "agent"
---

Create a self-contained Markdown file named `$ARGUMENTS.md` for the DataDriven challenge week identified by `$ARGUMENTS` (for example, `week-12`). Capture the week's tagline, challenge description, and mess description along with the full challenge details.

## Retrieve the source

1. Use the available DataDriven MCP tools to confirm the requested week and retrieve its complete brief, schemas, rules, schedule, and sample input and expected output rows.
2. Prefer `weekly_challenge_text` for a readable full brief. Use `weekly_challenge` when the structured response is useful to recover details or verify schema and sample data.
3. If the DataDriven MCP server or requested week is unavailable, stop and tell me what is missing. Do not invent, infer, fabricate, or silently omit challenge rules or sample values.
4. Do not assume files or context from another PC, workspace, or previous chat are available. If I provide existing weekly files, use them as style references.

## File organization

Create the file in the current workspace. Use these five sections, adjusting only the Section 1 or 2 title to reflect whether the challenge has raw tables or stream input:

1. `## 1) Raw tables` or `## 1) Raw input`
2. `## 2) Target table` (include the target table name when the brief provides one)
3. `## 3) Notes` (include the relevant source team in the heading if useful)
4. `## 4) Expected sample output`
5. `## 5) The schedule` or `## 5) Execution schedule`

Keep each section exactly once and in that order.

### Week introduction

- Immediately after the document title, include the week's tagline as a standalone paragraph, preserving the source wording.
- Include the complete challenge description under `### The challenge` and the complete mess description under `### The mess`, preserving the source wording. Place both before Section 1.
- Retrieve these fields from the challenge brief; do not omit them, paraphrase them, or substitute the tagline for the challenge or mess.
- These introductory headings do not count as additional numbered sections. Keep the five numbered sections below exactly once and in the required order.

### Section 1: Inputs, source inventory and sample rows

Start this section with a dedicated subsection:

#### A. SOURCE INVENTORY — TABLE RETENTION AND SAMPLE COUNTS

Create one inventory row for every raw table, file, stream, or other independently landed input described by the official brief. Use exactly these columns:

| Table | Contents and retention | Full-table rows | Sample rows |
|---|---|---:|---:|

- **Table:** use the exact source name from the brief.
- **Contents and retention:** summarize the source's purpose and documented landing/generation frequency, update behavior, retention policy, or scope. Preserve distinctions such as rolling-window retention, daily snapshot overwrite, append-only history, and event-driven file creation when the brief states them.
- **Full-table rows:** include a full-table row count only when the brief explicitly provides it. Otherwise write `Not specified in DOC`.
- **Sample rows:** count the exact number of sample input rows shown for that source in the brief. Do not estimate or count illustrative examples as source sample rows.
- If the brief does not specify a source's contents, frequency, update behavior, retention, or full-table row count, write `Not specified in DOC` for that detail. Do not infer operational policies or counts from filenames, sample dates, code, or likely design.
- Keep full-table counts distinct from sample counts. Never present a sample count as a full-table count.
- Include every source even when its metadata is incomplete; do not omit a source because some details are unknown.
- For a source represented by multiple files or partitions, follow the brief's stated counting grain. Explain the grain when a single count could be ambiguous.
- If the brief contains the information but the generated DOC does not, retrieve and verify the brief again and correct the DOC. Use `Not specified in DOC` only when the brief itself does not specify the detail.
- This inventory is a compact overview; it does not replace the complete source descriptions and sample records below.

After the inventory, describe every raw table or stream and put each actual input sample table directly with its corresponding input description.
- For database tables, use the documented column names and column order. Preserve sample row order and values. Display SQL/source nulls as `NULL` and preserve source-specific null markers (such as `\N`) when they are literal sample values.
- For JSON-object stream inputs, make a table using the union of keys present across the sample records. Keep fields in first-seen order. Show `*not present*` when a JSON key is absent and `NULL` when it is present with JSON null. Preserve other field values as represented in the source.
- For HL7 or other multiline records, use a Markdown table with wrapper fields as columns and the message in a cell. Separate message segments with `<br>` and preserve segment contents. Keep optional or extra wrapper fields rather than dropping them.
- Include the input sample counts. Do not add a separate “Landed on” list unless I explicitly ask for it.

### Section 2: Target and expected rows

- Describe the target schema: column names, documented types, keys, nullability, constraints, and scoring/correctness rules.
- Put the expected target rows in a Markdown table under this section, after the schema description.
- Order target columns exactly as in the target schema, not in the order of the JSON properties.
- Preserve every output value. Display null values as `NULL`.
- State the expected output row count.

### Section 3: Notes

Summarize the brief's meaningful business rules and edge cases, including normalization, time zones, deduplication, corrections, ordering, status precedence, and exclusions, as applicable. Preserve important distinctions and do not invent rules.

### Section 4: Expected sample output

Briefly report the sample input row count for each input table or stream and the expected target row count. The detailed expected rows belong only under Section 2; do not duplicate them here.

### Section 5: Schedule

Include the run dates and timing, data window, execution model, language/runtime requirements, memory budget, and runtime cap specified by the brief, as applicable. For streaming challenges, describe the handler model rather than inventing calendar dates.

## Validation before finishing

- Check that the SOURCE INVENTORY includes every independently landed source and uses the exact four required columns.
- Check each inventory sample count against the actual documented input rows and keep it distinct from any full-table row count.
- Check that unknown source metadata is explicitly marked `Not specified in DOC`, and that no brief-documented metadata was accidentally omitted.
- Check sample row counts against the brief for every input and the target.
- Check that each Markdown table has a consistent number of columns in its header, separator, and every data row.
- Check that raw samples use the documented columns/order and expected rows use the target-schema order.
- Check that absent JSON keys are distinct from explicit nulls.
- Check that all five headings appear once and in the required order, and that no stale JSONL sample blocks remain when samples are intended to be tables.
- Report the created file path and concise validation results.
- Do not commit or push anything unless I explicitly ask.


## Full weekly workflow integration

When invoked as part of the user's "look for Week N and do all the tasks" / "process Week N" workflow, follow `skills/weekly-challenge-one-shot-workflow/SKILL.md`. That explicit named-week request authorizes committing a newly created `Week_N_DOC.md` as one checkpoint. For standalone DOC-generation requests that do not invoke the complete workflow, retain the normal rule above: do not commit unless the user explicitly asks. Never overwrite an existing DOC without explicit authorization to update that exact file.
