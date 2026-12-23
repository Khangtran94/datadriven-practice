# Data Contract Skill

## Purpose
Create and maintain one practical, production-style `DATA_CONTRACT.md` for a named DataDriven weekly challenge. The contract formalizes the agreement between a source producer, the data platform/engineering team, and downstream consumers. It is a learning simulation unless a real producer has approved it.

## Trigger
Use this skill when the user asks to create, update, review, or "process Week N" with a Data Contract. For a new week, create:
`weekly/<week-folder>/DATA_CONTRACT.md`.

## Mandatory source-of-truth order
1. The user's supplied `Week_N_DOC.md` is the canonical challenge documentation.
2. The week's official `README.md` and starter/source files are corroborating evidence.
3. `gold_submit.py` / `gold_submit.sql`, `handler.py`, `dag.sql`, `dag.yml`, schema/config files and sample data help clarify implementation/execution, but must not silently override an explicit brief requirement.
4. Existing `GPT_Analysis.md`, `GPT_Challenge_Overview.md`, and Atlas pages are secondary interpretation only.

The user supplies each `Week_N_DOC.md` manually. NEVER create, draft, regenerate, overwrite, rename, or commit that DOC. If it is missing, ask the user to supply it and do not invent a contract from incomplete context.

## Challenge type detection
Detect Python streaming vs SQL/DAG from the actual README, files, and execution contract, never from week number.
- Python: model a record/event stream and handler lifecycle (`process` / `finalize`), output emission, bounded state, identity and idempotency.
- SQL/DAG: model raw source tables, retention/landing cadence, target grain, dependencies, run schedule, materialization, incremental/replay/late-arriving behavior.
- If ambiguous, record the ambiguity and ask one focused question; do not guess.

## Contract content
Every DATA_CONTRACT.md must include:
1. Status and provenance: draft/simulation, version, source references, and what is confirmed vs proposed.
2. Business purpose and producer/consumer interface.
3. Source data contract: source objects/tables, documented fields/types, grain, retention, delivery pattern, and known source limitations.
4. Target data contract: exact output table/record name, grain, complete schema, types, nullability, keys, allowed values, and formatting.
5. Semantic and transformation rules: identity, aliases, normalization, units/currency, timestamps/time zones, business definitions, precedence, joins, aggregation, filtering and exclusions.
6. Data quality and failure behavior: uniqueness, required fields, validity, reconciliation, malformed records, quarantine/reject, retry, duplicate/replay handling.
7. Operational contract: execution cadence and runtime/resource limits only when documented. Freshness SLA, alert time, availability and ownership must be marked TBD / proposed when not specified.
8. Change management: compatibility classification, versioning, notification and consumer migration. Clearly label this as a proposed team policy unless documented by the brief.
9. Open questions / assumptions and a validation checklist.

## Evidence discipline
- Separate **Documented requirement**, **Derived contract rule**, **Proposed operating policy**, **Assumption**, and **Open question**.
- Never invent producer/consumer team names, a physical platform/table, retention, SLA, schema fields, keys, winner precedence, or business meaning.
- Where a key or winner rule is not specified, say so and propose a question; do not fabricate a latest-wins rule.
- Keep source and target schemas distinct. Do not call a proposed normalized target schema a source schema.
- Use exact types, nullability, enums, formats, and target grain from the DOC.
- Distinguish event time, source/write time, load time, and schedule logical date.
- For SQL/DAG, document source retention and how replay/late arrivals/corrections affect historical completeness. Do not prescribe a watermark or incremental key unless evidence supports it.
- For Python, document streaming memory/lifecycle constraints and ensure output emission cannot violate uniqueness.
- Do not turn challenge hidden-data quirks into requirements unless the brief or supplied evidence establishes them.

## Repository safety
- Read the complete canonical DOC and relevant README/source files before writing.
- Create only the missing `DATA_CONTRACT.md` for the named week.
- Never overwrite an existing DATA_CONTRACT.md without explicit approval.
- Never change Week_N_DOC.md, README, starter/submission code, GPT_Analysis.md, GPT_Challenge_Overview.md, Atlas HTML, or unrelated automation/workflow files as part of this task.
- If a contract already exists, review and report differences; ask before replacing it.
- Commit only after checking every schema field against the DOC and verifying the file path and week identity.
- Use a single descriptive commit for a batch of new contracts when feasible; inspect branch head and use a lease/expected SHA before moving main.

## Standard wording
Use this banner near the top:
> **Learning simulation — draft, not a producer-approved production agreement.** Documented requirements are taken from the supplied weekly brief. Proposed controls and open questions are explicitly labelled.

For owners, use role labels such as "Source system owner (TBD)" and "Data Engineering owner (TBD)" rather than invented names.
For unspecified SLA, write "Not specified in brief; to be agreed with producer/consumer."

## Future-week workflow
When the user says e.g. "Look for Week 15 and do the Data Contract":
1. Locate the exact new folder under `weekly/`.
2. Check whether the user has supplied `Week_15_DOC.md` in that folder. If absent, stop the contract phase and ask for it; never generate it.
3. Read the DOC, README and relevant actual source/starter files.
4. Detect Python or SQL/DAG and build the contract specific to that week's grain and semantics.
5. Create `DATA_CONTRACT.md` only if it does not already exist.
6. Validate source/target schemas, key, nullability, rules, operational constraints and assumptions.
7. Commit and report exact file URL, commit SHA, validation performed, and any open questions.
