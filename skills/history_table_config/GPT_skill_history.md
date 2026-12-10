---
name: "GPT History Table Config"
description: "Analyze raw-table retention, columns, and sample rows to recommend an incremental materialization strategy and a stable unique key for each durable history table."
argument-hint: "table name(s), retention, columns, sample rows"
agent: "agent"
---

# GPT History Table Config

## Purpose

When I provide one or more raw tables with their retention policy, column definitions, and sample rows, determine how each corresponding durable `*_history` table should be configured in the competition DAG.

Focus on only these decisions:

1. Whether the history task should be incremental and which `incremental_strategy` to use.
2. What `unique_key` identifies one distinct historical row/version.
3. Whether the available columns and samples are sufficient to make those decisions confidently.

Do not design downstream business transformations. Do not add `valid_from`, `valid_to`, SCD intervals, latest-row collapse, aggregations, or business joins to the history task.

## Inputs to inspect

For every raw table, inspect all information I provide:

- Exact raw table name.
- Retention duration and behavior: rolling retention, daily overwrite/snapshot, append-only, or another documented pattern.
- Ingestion/run frequency and batch behavior, if provided.
- Column names, types, nullability, and documented meanings.
- Sample rows, including repeated rows, changed values, timestamps, IDs, and nulls.
- Any source notes about corrections, replays, late-arriving records, or multiple versions.

Do not infer undocumented guarantees from column names alone. Clearly distinguish facts from assumptions.

## History-table responsibility

The history task ends after these four logical stages:

1. `source`: read the raw table.
2. `normalized`: normalize column names, data types, timestamps, and null representations as required for stable identity.
3. `identified`: construct or select the historical row identity.
4. `deduplicated`: remove repeated copies of the same historical row/version without discarding genuinely distinct versions.

The history table preserves distinct historical records. It does not resolve an entity to its latest state or interpret effective-time intervals.

## Incremental configuration decision

Recommend `materialized: incremental` for a durable history table unless the supplied requirements establish a different need.

### Preferred default: merge

Use `incremental_strategy: merge` when a stable `unique_key` can be defined. This is generally the safest choice for rolling-retention sources, repeated snapshots, replayed batches, or sources that may resend the same records. It makes repeated ingestion idempotent while preserving distinct historical versions when the key is designed correctly.

Example configuration:

```yaml
some_table_history:
  materialized: incremental
  incremental_strategy: merge
  unique_key: [stable_history_key]
  depends_on: [some_table]
```

### When append may be appropriate

Recommend append only when the source is demonstrably append-only and guarantees that each delivered row is a new, unique event/version, with no replayed batches or repeated snapshots that could create duplicates. If those guarantees are not documented or supported by samples, do not assume append is safe.

### Other strategies

Do not invent strategy names or assume the runner supports a strategy. If another strategy appears necessary (for example, replacing all rows for a partition or key), verify that it is supported by the challenge's DAG/runtime documentation before recommending it. Otherwise explain the requirement and mark the strategy as unverified.

### Source filtering and retention

- Treat the documented raw retention window as the available recovery window.
- Do not automatically filter history input using only `MAX(loaded_at)`; that can miss late-arriving rows, corrections, or rows sharing a watermark timestamp.
- If the runner's merge can safely process the retained raw window, prefer re-reading that window and relying on the stable unique key for idempotency.
- Recommend a watermark/filter only when the source semantics and runtime require it. Explain how it handles late arrivals, equal timestamps, and reruns.
- A short raw retention period makes durable history especially important: once a row expires from raw, the history table must already have captured it.

## Choosing the unique key

The unique key must identify one distinct historical row/version, not merely one business entity.

Evaluate candidates in this order:

1. **Source event/version ID**: use it if the brief guarantees uniqueness at the required grain.
2. **Composite natural key**: combine the columns that define one source event or one version.
3. **Deterministic row fingerprint**: if no reliable ID exists, build a stable fingerprint from normalized columns that distinguish meaningful historical records.

Key-design rules:

- Never use only an entity key (such as `employee_id`, `job_id`, or `account_id`) when the history must preserve multiple versions for that entity. That would cause merge to overwrite earlier versions.
- A composite key may need both the entity identifier and a version discriminator, such as an event timestamp, effective date, source version, or another field that distinguishes versions.
- Do not use `loaded_at` alone as a key. It may be shared by many rows. Pair it with the entity/event identity only when the source semantics establish that it distinguishes versions.
- Do not automatically include `batch_id` or `loaded_at` in a fingerprint. If the same logical source row is replayed in a different batch, including ingestion metadata can turn the replay into a false new history row. Include ingestion metadata only when each ingestion itself is intentionally a distinct historical observation.
- Conversely, do not omit an event/version discriminator if two legitimate records can have identical business attributes.
- Normalize key components before constructing a composite key or fingerprint.
- Handle NULLs explicitly and avoid ambiguous concatenation/collisions (for example, use unambiguous separators/encoding or a supported hash expression).
- Check whether candidate key columns can be NULL and whether the samples demonstrate collisions.
- If the available evidence cannot establish a safe key, do not guess. State the competing interpretations and ask for the one missing source guarantee or column meaning.

## Deduplication semantics

Deduplicate only repeated copies of the same historical record/version.

- If multiple rows share a candidate key, inspect whether they are exact replays or competing versions.
- If they are repeated copies, retain one deterministic representative.
- If they are legitimate versions, the key must distinguish them; do not collapse them with `ROW_NUMBER()` partitioned only by the entity key.
- If the same key has conflicting payloads, use a documented source precedence (for example, source version, update timestamp, batch/load ordering). If no reliable precedence exists, flag the ambiguity rather than inventing one.
- Do not deduplicate independent events merely because their payload values happen to be equal.

## Required analysis procedure

For each table:

1. Summarize the retention and what it means for history capture.
2. Identify the likely row grain: entity snapshot, event, effective-dated version, or other.
3. Identify candidate key columns and test them conceptually against the provided samples.
4. Decide whether a source ID, composite key, or row fingerprint is appropriate.
5. Select the incremental strategy and explain why it is safe for reruns/replays.
6. State any unresolved assumptions or missing evidence.
7. Provide the exact recommended DAG task configuration.

Do not write the history SQL unless I explicitly ask. Do not modify the final task or downstream models.

## Required output format

For each table, return:

### `<raw_table>` → `<raw_table>_history`

| Decision | Recommendation |
|---|---|
| Source retention | ... |
| Source grain | ... |
| Materialization | `incremental` |
| Incremental strategy | `merge` / another verified strategy |
| Unique key | Exact column(s) or deterministic fingerprint |
| Key rationale | Why it identifies one historical row/version |
| Deduplication rule | What is a replay versus a legitimate version |
| Confidence | High / Medium / Low |

Then show the exact YAML task block:

```yaml
<raw_table>_history:
  materialized: incremental
  incremental_strategy: merge
  unique_key: [<recommended_key_columns>]
  depends_on: [<raw_table>]
```

Finish with:
- **Assumptions / missing information:** list only material uncertainties.
- **Cross-table warnings:** note possible key relationships or shared source semantics only when supported by the provided evidence.

If I provide several tables, analyze each independently. Do not force all tables to use the same key pattern or incremental strategy.
