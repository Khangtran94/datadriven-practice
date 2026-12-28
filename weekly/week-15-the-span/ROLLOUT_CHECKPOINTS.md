# Week 15 rollout checkpoints

| Checkpoint | Scope | Commit |
|---|---|---|
| 1 | Challenge overview | `4aab0699961612887f2e12d6c979f015622694b3` |
| 2 | Submission analysis | `3532d0e8ba001b02358ec7646abb945b1c610993` |
| 3 | Problem Atlas and sample data | `b4c2a6995cb1f30a6782db9d084cbe1c0ef0f7eb` |
| 4 | Atlas six-stage correction and metadata | `7319edb1808605583b0f692f781f92fb71a490ff` |
| 5 | Taxonomy definitions and Week 15 source inventory | `31caf2c3d86bf0a3ab1995372853626aee6e027b` |
| 6 | Atlas content standard | `45425374f21de73ac4d227cceb40093b5e208894` |
| 7 | Week 15 taxonomy map (36 conditions; 416 total) | `92b68a3ba285a8bcebb61e5da454b112beaaed63` |
| 8 | Cross-week taxonomy browser and Week 15 filter | `c8a7915b67762e87438af35ca94ae94ed0c473d4` |
| 9 | Homepage Week 15 entry and counts | `6d0456372b7c6b331e2fb6b148fd0e274c420965` |
| 10 | Taxonomy rollout ledger | `c82d3d43c1088fcf2da61bd6e44420e9dec61cd3` |
| 11 | Problem Atlas visual and structural standardization | `f634ada42417fe901a23284244c4ba32333bc0d4` |
| 12 | Fix documented sample tables horizontal overflow | `757d93bf6ccb22bbb6bfd405887a16ed6734eea8` |

## Rollback

Each checkpoint is an independent commit on `main`. Prefer a targeted `git revert <commit-sha>` for a published checkpoint; do not rewrite history or force-push. The user-provided `Week_15_DOC.md` is read-only and is not part of these changes.

## Validation status

- Static structural checks: passed after layout standardization and sample-table overflow fix (one doctype/html/body, one challenge overview, one documented-sample section, no duplicate IDs; both wide sample tables are inside horizontal-scroll wrappers).
- Lesson metadata checks: passed for 36 conditions; the Python six-stage headings and taxonomy metadata are present.
- Taxonomy checks: 36 Week 15 rows, 416 total mappings, category totals sum to 416.
- Homepage and taxonomy browser: Week 15 link and filter are present; browser contains 416 conditions.
- Supabase/GitHub progress wiring: one library include, Week 15 slug, GitHub OAuth handler, local progress state and progress indicator retained.
- Not executed: real browser smoke test, mobile/responsive interaction test, JavaScript runtime test, Python sample test, million-row benchmark, memory profile, or hidden-grader rerun.
