# Week 15 rollout checkpoints

| Checkpoint | Scope | Commit |
|---|---|---|
| 1 | Challenge overview | `4aab0699961612887f2e12d6c979f015622694b3` |
| 2 | Submission analysis | `3532d0e8ba001b02358ec7646abb945b1c610993` |
| 3 | Initial Problem Atlas | `f6f9ae21f2005dc5eebff629efa7eb8e2c1c9b90` |
| 4 | Documented sample and expected output | `b4c2a6995cb1f30a6782db9d084cbe1c0ef0f7eb` |
| 5 | HTML structure correction | `7b5bcf3e50c8f95cb38ea5a596ec025ccae1c521` |
| 6 | Correct six-stage lesson mapping | `a84c8a51d6d30d809308c66766b34691a33cb00c` |
| 7 | Canonical taxonomy metadata and full category filter | `7319edb1808605583b0f692f781f92fb71a490ff` |
| 8 | Taxonomy definitions | `e19e4164275358627012680307bab27fb086cd01` |
| 9 | Atlas content standard | `45425374f21de73ac4d227cceb40093b5e208894` |
| 10 | Week 15 taxonomy map | `92b68a3ba285a8bcebb61e5da454b112beaaed63` |
| 11 | Cross-week taxonomy browser + Week 15 filter | `c8a7915b67762e87438af35ca94ae94ed0c473d4` |
| 12 | Homepage entry and counts | `6d0456372b7c6b331e2fb6b148fd0e274c420965` |
| 13 | Taxonomy rollout ledger | `61f0b4db5bef6bc68b3bb48a3843bc65b9e8ddd9` |

## Rollback

Each checkpoint is an independent commit on `main`. Prefer a targeted `git revert <commit-sha>` for a published checkpoint; do not rewrite history or force-push. The user-provided `Week_15_DOC.md` is read-only and is not part of these changes.

## Validation status

Static structural and metadata checks are recorded separately from browser/runtime tests. No hidden-grader rerun, Python runtime test, million-row benchmark, or memory profile is claimed.
