---
name: weekly-challenge-one-shot-workflow
description: End-to-end workflow for a newly released DataDriven weekly challenge, triggered by a single user instruction naming the week.
---

# Weekly Challenge One-Shot Workflow

## Trigger and standing authorization

Repository: `Khangtran94/datadriven-practice`, branch `main`.

When the user says something equivalent to **"look for Week N and do all the tasks"**, **"process Week N"**, or **"Week N is available; handle everything"**, treat it as a request to execute this complete workflow without asking the user to repeat established requirements.

That trigger is explicit authorization to create, update, validate, and commit the new week's workflow artifacts listed below, including `GPT_Analysis.md`. Do not stop for draft approval. This authorization applies only to the named new week and the shared indexes/catalogues that must be updated for it.

Never overwrite an existing artifact merely because the user invoked the workflow. If a target file already exists, inspect it, preserve it, and update it only if the workflow explicitly requires a safe additive update and the user named that week. Never overwrite an existing `GPT_Analysis.md`, `GPT_Challenge_Overview.md`, `Week_N_DOC.md`, or `PROBLEM_ATLAS.html` without an explicit instruction to update that exact artifact. If a required artifact already exists, validate it and report whether it needs a separately scoped correction.

## Phase 0 — Discover and establish source of truth

1. Inspect the repository tree and locate the exact Week N folder; do not assume its slug from the week number.
2. Read the complete README/official brief and all relevant schemas, starter files, reference solutions, sample data, execution configuration, and existing week documentation.
3. Determine challenge type from actual contract/files (Python, SQL/DAG, or another explicitly documented type), never from week number.
4. Identify every named condition and reconcile its count against all authoritative source files.
5. If the official challenge source or essential files are unavailable, do not invent missing facts. Complete only independent tasks that remain evidence-supported and report the blocker precisely.

## Phase 1 — User-provided weekly documentation (no generation)

The user will provide `Week_N_DOC.md` personally. **Never create, draft, regenerate, or overwrite this file as part of the one-shot workflow.**

- Locate and read the exact `Week_N_DOC.md` supplied by the user before creating the Challenge Overview or Problem Atlas.
- Treat it as the canonical weekly documentation for source inventory, sample inputs, target schema, expected sample outputs, notes, and schedule. Cross-check against the official README/brief and repository source files; report discrepancies rather than silently changing the user's DOC.
- If the DOC is not present or cannot be accessed, stop DOC-dependent work and ask the user to provide it. Continue only tasks that are genuinely independent of DOC content and remain supported by authoritative source evidence.
- Preserve the DOC unchanged. If a correction appears necessary, explain the discrepancy and ask the user to update the DOC; do not edit it.

## Phase 2 — Challenge learning overview

Create `GPT_Challenge_Overview.md` when absent, following the existing repository convention and the Weekly Challenge Deep Dive instructions.

- Explain the business problem, output grain, constraints, domains, challenge traps, difficulty, concepts, architecture, testing and a prioritized learning plan.
- Compare the user's submission with the reference implementation using actual files.
- Keep conceptual challenge analysis separate from execution results; do not duplicate score/run diagnosis that belongs in `GPT_Analysis.md`.
- Distinguish evidence from interpretation and heuristic estimates.

## Phase 3 — Submission analysis

Create `GPT_Analysis.md` when absent, following `skills/weekly-de-challenge-review/SKILL.md`.

- Inspect the user's actual submission and the reference solution, README/evaluator feedback and relevant configuration.
- Provide impact-ranked findings, actual before-code, concrete proposed after-code, root-cause reasoning, worked examples, trade-offs, and a contract-derived validation checklist.
- For Python, review lifecycle, retained state, streaming memory, output timing, keying, duplicates, ordering, timestamps and complexity as relevant.
- For SQL/DAG, review grain, keys, joins/cardinality, duplicates, NULLs, casts, timestamps, incremental behavior, idempotency, late data, materialization and task dependencies as relevant.
- Never invent scores, evaluator feedback, tests, line numbers, query plans, runtime metrics or execution outcomes.
- Do not overwrite an existing analysis file or create case-only duplicates.

For SQL/DAG challenges, also create `GPT_gold_submit_Postgres.sql` only when the reference SQL uses a non-PostgreSQL dialect and no companion already exists. Preserve the original `gold_submit.sql`; translate semantics deliberately and state PostgreSQL version/extension requirements. Clearly distinguish static review from actual execution.

## Phase 4 — Problem Atlas and taxonomy

Create `PROBLEM_ATLAS.html` when absent, following `weekly/ATLAS_CONTENT_STANDARD.md` and the active Weekly DE Problem Atlas automation.

- Cover 100% of source conditions, one Atlas condition per source condition, with the standard six learning stages, condition-specific complete source input, naive failure, corrected behavior, expected output and meaningful validation cases.
- Use the actual technology and execution contract. Do not infer stack from week number.
- Preserve the standard page structure, source inventory, column dictionary, complete documented source records, expected target output, responsive design, search, filters, local progress, GitHub sign-in and cloud progress behavior.
- Every condition receives exactly one canonical primary taxonomy category and optional justified secondary tags. Preserve its condition ID, legacy topic, order, progress identifiers and existing semantics.
- Use `weekly/CONDITION_TAXONOMY.md` as the taxonomy definition and `weekly/CONDITION_TAXONOMY_MAP.md` as the cross-week precedent. Classify from the new week's official brief and DOC, not from superficial wording or implementation syntax.
- Apply the priority distinctions consistently: DSR-04 for timestamp representation; BDT-02 for resolving real-world entity identity; DPI-01 for stable row identity/uniqueness/deduplication. Distinguish BDT-05 business-effective time from DSR-04 representation, and DPI-03 replay/order/late arrival from DPI-01 duplicate identity.
- Add the new week's mappings and source rationale to the master map, update the cross-week browser, and update any category totals/source inventory. Keep taxonomy version stable unless the new challenge exposes a genuine category gap; do not casually redefine categories.
- Preserve all existing weekly Atlas pages unless the user explicitly requests a correction to a named existing week.

## Phase 5 — Homepage and cross-week indexes

Reconcile root `index.html` and `weekly/CONDITION_TAXONOMY.html` after the new Atlas is complete.

- Add exactly one correct homepage entry for each verified Atlas, in chronological order.
- Derive counts from actual files/condition records; do not hardcode a guessed week count.
- Preserve existing design and working behavior; make the smallest targeted edits.
- Ensure the cross-week browser includes the new week's conditions and working week/category filters.
- Verify all relative links against actual repository paths.

## Phase 6 — Quality gates

Before publishing, validate all applicable gates:

1. Source inventory includes every independently landed input and exact documented metadata/counts.
2. All documented sample rows and expected output rows are present and exact.
3. Condition count and coverage are one-to-one with the official brief.
4. Every condition has six sections, correct provenance labels, expected output and meaningful validation cases.
5. Every condition has one valid primary taxonomy category; secondary tags are valid; mapping count equals Atlas condition count.
6. Existing IDs, order, legacy topics, progress keys, Supabase configuration and OAuth behavior are preserved.
7. HTML has exactly one doctype/html/head/body structure, no appended page, no duplicate IDs/handlers/condition arrays, correct week-specific slug and no unexplained prior-week content.
8. JavaScript syntax, internal links, search, both taxonomy/legacy filters, clear filters, progress controls and sync behavior are checked as far as the available environment permits.
9. Responsive/browser interaction tests are reported only if actually executed. Static inspection is not a browser test.
10. Re-fetch committed files and re-check key structure, links, mapping consistency and homepage counts.
11. Inspect the complete diff and ensure no unrelated files or challenge starter/submission files changed.

If a gate cannot be executed, record it as unverified. Do not claim deployment or browser success without evidence.

## Phase 7 — Checkpoints and Git publishing

- Commit each logical deliverable or phase separately when practical: overview/analysis, PostgreSQL companion, Atlas, taxonomy map/browser, homepage, and final QA ledger. The user-provided Week_N_DOC.md is read-only and is never a workflow deliverable or commit target.
- After each completed checkpoint, record the commit SHA and scope in a week-specific rollout/checkpoint ledger so it can be reverted independently.
- Never force-push or rewrite Git history. Correct defects with new commits or targeted reverts.
- Work on the latest main branch state. Fetch before edits; use current blob SHAs; on conflicts, re-fetch and reconcile before retrying.
- Do not modify unrelated weeks, unrelated automations, challenge source code, `GPT_Analysis.md` for another week, or shared credentials/configuration.
- If an existing artifact blocks creation, do not silently replace it; report the exact file and propose a scoped correction.

## Completion report

Report the week number, title, detected challenge type, source-condition count, deliverables created/updated/skipped, taxonomy category summary, Atlas/homepage links, each checkpoint commit, validation actually performed, unverified gates, and deployment status (confirmed or not confirmed). The workflow is complete only when all feasible tasks are done and every blocker is explicit.
