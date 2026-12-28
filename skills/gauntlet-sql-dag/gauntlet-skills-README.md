# Gauntlet skills: which one to use

| The week's deliverable | Skill | Start with |
|---|---|---|
| `handler.py` (class Handler, `process(raw)`, `finalize()`) | `gauntlet-python-handler` | `assets/handler_template.py`, then `assets/test_harness.py` |
| `dag.sql` (dag.yml header + one SELECT per task) | `gauntlet-sql-dag` | `assets/dag_template.sql`, then `assets/dag_harness.py` |
| Only the `*_history` table configuration (retention, columns, unique key) | `history_table_config` (existing skill in this repo) | its SKILL.md; then continue with `gauntlet-sql-dag` |
| Comparing your submission with the top-1 afterwards | `weekly-challenge-analysis` (existing skill) | its SKILL.md |

Shared habits for every week (both languages):
1. Read the README as a scoring contract: key, columns, points for right / null / wrong / extra row.
2. Every sentence of the story and the Notes is a hidden condition; write one test per sentence before coding.
3. Never crash, never emit a key twice, prefer null to a guess, never invent a key.
4. Run the harness, including the negative controls (remove a guard, confirm the harness fails).
5. After the score, compare with the README's condition table and extend the catalog of that language.
