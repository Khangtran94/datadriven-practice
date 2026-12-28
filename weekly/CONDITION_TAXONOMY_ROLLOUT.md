# Condition Taxonomy Rollout — Checkpoint Ledger

This file records durable Git checkpoints so a later review can return to a known-good state without reconstructing prior work.

## Rollout objective

Apply the shared 15-category condition taxonomy consistently to all 416 documented conditions across Weeks 01–15, add usable category filtering to every weekly Problem Atlas, update the homepage discovery experience, and validate the result without changing condition IDs, source requirements, progress keys, or unrelated learning content.

## Week 15 extension

Week 15 — The Span adds 36 Python streaming conditions. Its source-grounded mapping and Atlas are included in the current v1.0 inventory; no taxonomy category was added. The category definitions and processing priority (DSR-04 → BDT-02 → DPI-01) remain unchanged.

## Checkpoint ledger

| Checkpoint | Scope | Commit | State |
|---|---|---|---|
| CP-00 | Initial taxonomy pilot and category definitions | `0b1a310d3c6a56bbe1641eabf28aee868fa4fdd0` | Saved |
| CP-00a | Processing-priority clarification (DSR-04 → BDT-02 → DPI-01) | `147d2e0` (see Git history) | Saved |
| CP-00b | Shared Atlas content standard | `32d778438d801c7d7ba166879538731de56d6c47` | Saved |
| CP-01 | First complete mapping inventory, all 380 conditions | `67cf6bed6658b7429f34d301a45ff10d596c1e18` | Superseded by CP-02 |
| CP-02 | Refined first-pass mapping inventory, all 380 conditions | `fe02a7615972536707a4ca1e98f6c5050e46f747` | Superseded by CP-03 |
| CP-03 | Priority classification review + v1.0 mapping for all 380 conditions | `a6939e8819eeb65a9e6c8a84c8f552a53b34f27d` | Saved |
| CP-04 | Weekly Atlas taxonomy metadata/filter integration — Week 01 | `b6d406bc3979e2be359fcc84a2560de1b39d724d` | Saved |
| CP-04 | Weekly Atlas taxonomy metadata/filter integration — Week 02 | `29f4a8d8aca4a09a5ceddd074bbfa2c1e4fcb277` | Saved |
| CP-04 | Weekly Atlas taxonomy metadata/filter integration — Week 03 | `4a2cd7ead9c418da43b3834d07af65867bc79ce8` | Saved |
| CP-04 | Weekly Atlas taxonomy metadata/filter integration — Week 04 | `b81df839587ff2fb694c5bc9f66b272b15faad6f` | Saved |
| CP-04 | Weekly Atlas taxonomy metadata/filter integration — Week 05 | `3bada79b9d9b799aac3cf478faa7c5cf3bae4526` | Saved |
| CP-04 | Weekly Atlas taxonomy metadata/filter integration — Week 06 | `ecad2981319552c0f98f175fadbad7e39817b378` | Saved |
| CP-04 | Weekly Atlas taxonomy metadata/filter integration — Week 07 | `f049621b78d257e3a0d7dd44f18f6cfe738336c8` | Saved |
| CP-04 | Weekly Atlas taxonomy metadata/filter integration — Week 08 | `0eb3463f0804db17449ac7c043d89dada5ec8651` | Saved |
| CP-04 | Weekly Atlas taxonomy metadata/filter integration — Week 09 | `74b1940a5ebaa5e65c84fdb0c1ee81361f461b14` | Saved |
| CP-04 | Weekly Atlas taxonomy metadata/filter integration — Week 10 | `e4da0d5f7419670c5ad52e8a9e6e20c1e24f147a` | Saved |
| CP-04 | Weekly Atlas taxonomy metadata/filter integration — Week 11 | `7bc986b24427020a2a7aec3fed88fb8c5ed811bb` | Saved |
| CP-04 | Weekly Atlas taxonomy metadata/filter integration — Week 12 | `e4d803333102fd50a53ee63157501b98c4461f1c` | Saved |
| CP-04 | Weekly Atlas taxonomy metadata/filter integration — Week 13 | `487ac7d4492e46a3209154da08690b834d07db69` | Saved |
| CP-04 | Weekly Atlas taxonomy metadata/filter integration — Week 14 | `96e0d01c1616c50a3ea7d4aff7e5e85e10c84e1d` | Saved |
| CP-05 | Cross-week taxonomy browser | `a8d528eca851ec35204a4556af7637b30000d20f` | Superseded by CP-05b |
| CP-05b | Sync cross-week browser with final reviewed mapping | `a52cbd0bf56bc1a414b6619b74a752f975e002a2` | Saved |
| CP-06 | Homepage taxonomy discovery link | `2ef873fcfed388e887e2d89977653edf1a02c4fd` | Saved |
| CP-07 | Taxonomy v1.0 definitions and 14 source-DOC references | `4869c6e5e345c92796d9059faae0e6471c04b981` | Saved |
| CP-08 | Atlas content standard updated for visible labels and dual filters | `ccea0fd43c82f53c317e7677532366b2a508aa94` | Saved |
| CP-09 | Final mapping/browser/page sync verification | `77f187926b1aa7d691463e7d947938373e23913e` | Saved |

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
- [x] All 380 conditions have one primary category and optional secondary tags in `CONDITION_TAXONOMY_MAP.md`.
- [x] Priority review completed for DSR-04, BDT-02, and DPI-01; source-driven refinements applied to other categories.
- [x] All 14 weekly Atlas pages have synchronized taxonomy metadata, visible primary labels, and a dedicated primary-category filter.
- [x] Existing legacy-topic filters and search remain in place.
- [x] Cross-week taxonomy browser created with category and week filters.
- [x] Homepage links to the cross-week browser and retains the 380 / 14-week count.
- [x] Static structure and mapping consistency checks passed: 380 mapping rows; each page's map matches its week inventory; 15 category options per page.
- [x] Re-fetched and compared the map object embedded in every weekly Atlas against the mapping file; all 14 matched exactly.
- [x] Verified each weekly page has one doctype/html/head/body structure, 15 category options, a primary-category filter, a visible category-label template, and a change listener.
- [x] Verified the global browser contains exactly 380 mapped records and the homepage links to it.
- [ ] Real-browser interaction/responsive smoke test remains unverified because the current environment cannot load the repository pages into a browser; no browser test is claimed.

## Invariants

- Preserve every week-local condition ID and the order of conditions.
- Preserve existing legacy topic/category labels and all challenge/sample content.
- Preserve Supabase identifiers, local progress keys, and authentication configuration.
- Do not modify `GPT_Analysis.md`.
- Never infer hidden-dataset behavior or claim browser testing that was not run.


## CP-10 — One-shot weekly workflow

| Checkpoint | Scope | Commit | State |
|---|---|---|---|
| CP-10a | Add reusable end-to-end weekly workflow skill | `2d861906e55eaf1fc91434ec5934be51b17403ec` | Saved |
| CP-10b | Integrate DOC skill with one-shot workflow authorization | `65fa934ccf6b84a9057f0c0cdd242e359c8ec7c4` | Saved |
| CP-10c | Integrate challenge-review skill and explicit named-week approval override | `cc5c12012ba1049048b26b3502104303d36b8e48` | Saved |
| CP-10d | Add one-shot workflow entry point to Atlas content standard | `5669d7d6d05179156d74ae10196d5f575883eb34` | Saved |

The three ChatGPT automations (Weekly DE Problem Atlas, Weekly Challenge Deep Dive, and Weekly DE Challenge Review) were updated separately to delegate named-week "do all tasks" requests to the master skill. Their existing schedules, timezone settings, enabled/paused states, and other settings were preserved. These automation configuration changes are stored in ChatGPT, not as Git commits.

### One-line invocation

"Look for Week N and do all the tasks."

This phrase authorizes the full named-week workflow and commits for newly created deliverables. It does not authorize overwriting existing artifacts or modifying unrelated weeks/files.


## Week 15 checkpoints

| Deliverable | Commit | State |
|---|---|---|
| Challenge overview | `4aab0699961612887f2e12d6c979f015622694b3` | Saved |
| Submission analysis | `3532d0e8ba001b02358ec7646abb945b1c610993` | Saved |
| Problem Atlas + documented sample + taxonomy metadata | `7319edb1808605583b0f692f781f92fb71a490ff` | Saved; static checks passed |
| Taxonomy map | `92b68a3ba285a8bcebb61e5da454b112beaaed63` | Saved |
| Taxonomy definitions | `31caf2c3d86bf0a3ab1995372853626aee6e027b` | Saved |
| Atlas content standard | `45425374f21de73ac4d227cceb40093b5e208894` | Saved |
| Taxonomy browser | `c8a7915b67762e87438af35ca94ae94ed0c473d4` | Saved; static checks pending |
| Homepage | `6d0456372b7c6b331e2fb6b148fd0e274c420965` | Saved |\n| QA and checkpoint ledger | `245923118350aea4fc9eaa388a4735e655d53dff` | Static checks passed; runtime/browser checks not executed |
