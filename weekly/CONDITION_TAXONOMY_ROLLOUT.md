# Condition Taxonomy Rollout — Checkpoint Ledger

This file records durable Git checkpoints so a later review can return to a known-good state without reconstructing prior work.

## Rollout objective

Apply the shared 15-category condition taxonomy consistently to all 380 documented conditions across Weeks 01–14, add usable category filtering to every weekly Problem Atlas, update the homepage discovery experience, and validate the result without changing condition IDs, source requirements, progress keys, or unrelated learning content.

## Checkpoint ledger

| Checkpoint | Scope | Commit | State |
|---|---|---|---|
| CP-00 | Initial taxonomy pilot and category definitions | `0b1a310d3c6a56bbe1641eabf28aee868fa4fdd0` | Saved |
| CP-00a | Processing-priority clarification (DSR-04 → BDT-02 → DPI-01) | `147d2e0` (see Git history) | Saved |
| CP-00b | Shared Atlas content standard | `32d778438d801c7d7ba166879538731de56d6c47` | Saved |
| CP-01 | First complete mapping inventory, all 380 conditions | `67cf6bed6658b7429f34d301a45ff10d596c1e18` | Superseded by CP-02 |
| CP-02 | Refined first-pass mapping inventory, all 380 conditions | `fe02a7615972536707a4ca1e98f6c5050e46f747` | Current mapping checkpoint |

## Rollback policy

- Each completed weekly Atlas integration is committed separately; the commit is the rollback point for that week.
- Do not force-push or rewrite history. A correction should be a new commit based on the last verified state.
- If a review finds a defect, revert or amend only the affected checkpoint's files, then rerun the validation gates.
- Keep the taxonomy definitions, mapping inventory, weekly HTML, and homepage changes in separate commits where practical.

## Current status

- [x] Shared taxonomy defined (15 categories).
- [x] Processing-priority clarification saved.
- [x] Atlas content standard updated.
- [x] All 14 weekly Atlas condition arrays inventoried (380 total).
- [x] First-pass primary categories assigned to all 380 conditions.
- [ ] Review primary classifications against official weekly DOCs, prioritizing DSR-04, BDT-02, and DPI-01.
- [ ] Add taxonomy metadata to all 14 weekly Atlas pages.
- [ ] Add primary-category filters without removing legacy-topic search/filter behavior.
- [ ] Update homepage taxonomy discovery.
- [ ] Run structural, count, link, and interaction-regression checks.

## Invariants

- Preserve every week-local condition ID and the order of conditions.
- Preserve existing legacy topic/category labels and all challenge/sample content.
- Preserve Supabase identifiers, local progress keys, and authentication configuration.
- Do not modify `GPT_Analysis.md`.
- Never infer hidden-dataset behavior or claim browser testing that was not run.
