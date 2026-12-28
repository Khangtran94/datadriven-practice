# Gauntlet skills: which one to use
 
| The week's deliverable | Skill | Start with |
|---|---|---|
| `handler.py` (class Handler, `process(raw)`, `finalize()`) | `gauntlet-python-handler` | `assets/handler_template.py`, then `assets/test_harness.py` |
| `dag.sql` (dag.yml header + one SELECT per task) | `gauntlet-sql-dag` | `assets/dag_template.sql`, then `assets/dag_harness.py` |
| Only the `*_history` table configuration (retention, columns, unique key) | `history_table_config` (existing skill in this repo) | its SKILL.md; then continue with `gauntlet-sql-dag` |
| Comparing your submission with the top-1 afterwards | `weekly-challenge-analysis` (existing skill) | its SKILL.md |
 
Shared habits for every week (both languages):
1. Read the DOC as a scoring contract: key, columns, points for right / null / wrong / extra row.
2. Every sentence of the story and the Notes is a hidden condition; write one test per sentence before coding.
3. Never crash, never emit a key twice, prefer null to a guess, never invent a key.
4. Run the harness, including the negative controls (remove a guard, confirm the harness fails).
5. After the score, compare with the platform README's condition table (published only after grading) and extend the catalog of that language.
 
## Two phases of every week
 
| Phase | What you have | What to do |
|---|---|---|
| Before submitting | only `Week_N_DOC.md` (story with "the mess", source inventory, target contract, Notes, 10 sample rows, scoring, schedule) | infer the hidden conditions from every clause, write one test per clause, build, run the harness |
| After grading | the platform README with the result and the table of conditions in the data | compare with your tests, add every miss to the catalog of that language, commit |
 
