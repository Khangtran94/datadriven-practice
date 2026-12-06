/* dag.yml
dag: the_shot
schedule: "0 6 * * *"
start_date: "2026-11-06"
end_date: "2026-12-05"
catchup: true
tasks:
  shot_counts_history:
    materialized: incremental
    depends_on: [shot_counts]
    incremental_strategy: merge
    unique_key: ['machine', 'read_at_utc']
  scrap_tickets_history:
    materialized: incremental
    depends_on: [scrap_tickets]
    incremental_strategy: merge
    unique_key: ['ticket_key']
  jobs_history:
    materialized: incremental
    depends_on: [jobs]
    incremental_strategy: merge
    unique_key: ['job', 'loaded_at_utc']
  job_output:
    materialized: table
    depends_on: [shot_counts_history, scrap_tickets_history, jobs_history]
    schedule: "0 6 * * *"
*/

-- each file is 1 SELECT, built into a table of the file's name; dag.yml says what it runs after

-- task: shot_counts_history
WITH source_rows AS (
    SELECT NULLIF(trim(machine), '') AS machine,
           NULLIF(trim(job), '') AS job,
           NULLIF(trim(counter), '') AS counter_text,
           NULLIF(trim(quality), '') AS quality,
           NULLIF(trim(read_at), '') AS read_at_text,
           NULLIF(trim(_batch_id), '') AS batch_id,
           NULLIF(trim(_loaded_at), '') AS loaded_at_text
    FROM shot_counts
),
clean AS (
    SELECT CASE WHEN substr(machine, 1, 2) = '="' THEN replace(substr(machine, 3), '"', '') WHEN substr(machine, 1, 1) = char(39) THEN substr(machine, 2) ELSE machine END AS machine_text,
           CASE WHEN substr(job, 1, 2) = '="' THEN replace(substr(job, 3), '"', '') WHEN substr(job, 1, 1) = char(39) THEN substr(job, 2) ELSE job END AS job_text,
           CASE WHEN substr(counter_text, 1, 2) = '="' THEN replace(substr(counter_text, 3), '"', '') WHEN substr(counter_text, 1, 1) = char(39) THEN substr(counter_text, 2) ELSE counter_text END AS counter_text,
           CASE WHEN substr(quality, 1, 2) = '="' THEN replace(substr(quality, 3), '"', '') WHEN substr(quality, 1, 1) = char(39) THEN substr(quality, 2) ELSE quality END AS quality,
           CASE WHEN substr(read_at_text, 1, 2) = '="' THEN replace(substr(read_at_text, 3), '"', '') WHEN substr(read_at_text, 1, 1) = char(39) THEN substr(read_at_text, 2) ELSE read_at_text END AS read_at_text,
           CASE WHEN substr(batch_id, 1, 2) = '="' THEN replace(substr(batch_id, 3), '"', '') WHEN substr(batch_id, 1, 1) = char(39) THEN substr(batch_id, 2) ELSE batch_id END AS batch_id,
           CASE WHEN substr(loaded_at_text, 1, 2) = '="' THEN replace(substr(loaded_at_text, 3), '"', '') WHEN substr(loaded_at_text, 1, 1) = char(39) THEN substr(loaded_at_text, 2) ELSE loaded_at_text END AS loaded_at_text
    FROM source_rows
),
parsed AS (
    SELECT CASE WHEN upper(machine_text) IN ('NULL', 'NONE', 'NA', 'N/A', '-') THEN NULL WHEN substr(machine_text, -2) = '.0' AND TRY_CAST(substr(machine_text, 1, CAST(length(machine_text) - 2 AS BIGINT)) AS BIGINT) IS NOT NULL THEN substr(machine_text, 1, CAST(length(machine_text) - 2 AS BIGINT)) ELSE machine_text END AS machine,
           CASE WHEN upper(job_text) IN ('NULL', 'NONE', 'NA', 'N/A', '-') THEN NULL WHEN substr(job_text, -2) = '.0' AND TRY_CAST(substr(job_text, 1, CAST(length(job_text) - 2 AS BIGINT)) AS BIGINT) IS NOT NULL THEN substr(job_text, 1, CAST(length(job_text) - 2 AS BIGINT)) ELSE job_text END AS job,
           CASE WHEN substr(counter_text, -2) = '.0' THEN TRY_CAST(substr(counter_text, 1, CAST(length(counter_text) - 2 AS BIGINT)) AS INTEGER) ELSE TRY_CAST(counter_text AS INTEGER) END AS counter,
           CASE WHEN substr(quality, -2) = '.0' THEN substr(quality, 1, CAST(length(quality) - 2 AS BIGINT)) ELSE quality END AS quality,
           CASE
               WHEN length(read_at_text) = 8 AND TRY_CAST(read_at_text AS BIGINT) IS NOT NULL THEN strftime('%Y-%m-%dT%H:%M:%SZ', substr(read_at_text, 1, 4) || '-' || substr(read_at_text, 5, 2) || '-' || substr(read_at_text, 7, 2))
               WHEN length(read_at_text) = 10 AND TRY_CAST(read_at_text AS BIGINT) IS NOT NULL THEN strftime('%Y-%m-%dT%H:%M:%SZ', CAST(read_at_text AS REAL), 'unixepoch')
               WHEN length(read_at_text) = 13 AND TRY_CAST(read_at_text AS DOUBLE) IS NOT NULL THEN strftime('%Y-%m-%dT%H:%M:%SZ', CAST(read_at_text AS REAL) / 1000.0, 'unixepoch')
               WHEN length(read_at_text) = 16 AND TRY_CAST(read_at_text AS DOUBLE) IS NOT NULL THEN strftime('%Y-%m-%dT%H:%M:%SZ', CAST(read_at_text AS REAL) / 1000000.0, 'unixepoch')
               WHEN length(read_at_text) = 19 AND TRY_CAST(read_at_text AS DOUBLE) IS NOT NULL THEN strftime('%Y-%m-%dT%H:%M:%SZ', CAST(read_at_text AS REAL) / 1000000000.0, 'unixepoch')
               WHEN substr(read_at_text, -1) = 'Z' THEN replace(read_at_text, ' ', 'T')
               WHEN substr(read_at_text, -6) IN ('+00:00', '-00:00') THEN replace(substr(read_at_text, 1, CAST(length(read_at_text) - 6 AS BIGINT)), ' ', 'T') || 'Z'
               WHEN substr(read_at_text, -5) IN ('+0000', '-0000') THEN replace(substr(read_at_text, 1, CAST(length(read_at_text) - 5 AS BIGINT)), ' ', 'T') || 'Z'
               WHEN substr(read_at_text, -3) IN ('+00', '-00') THEN replace(substr(read_at_text, 1, CAST(length(read_at_text) - 3 AS BIGINT)), ' ', 'T') || 'Z'
               ELSE strftime('%Y-%m-%dT%H:%M:%SZ', CASE WHEN upper(read_at_text) LIKE '% UTC' THEN substr(read_at_text, 1, CAST(length(read_at_text) - 4 AS BIGINT)) WHEN upper(read_at_text) LIKE '% GMT' THEN substr(read_at_text, 1, CAST(length(read_at_text) - 4 AS BIGINT)) ELSE replace(read_at_text, 'T', ' ') END)
           END AS read_at_utc,
           CASE WHEN length(batch_id) = 8 AND TRY_CAST(batch_id AS BIGINT) IS NOT NULL THEN substr(batch_id, 1, 4) || '-' || substr(batch_id, 5, 2) || '-' || substr(batch_id, 7, 2) WHEN substr(batch_id, 5, 1) = '/' THEN replace(substr(batch_id, 1, 10), '/', '-') ELSE substr(batch_id, 1, 10) END AS batch_id,
           CASE
               WHEN length(loaded_at_text) = 8 AND TRY_CAST(loaded_at_text AS BIGINT) IS NOT NULL THEN strftime('%Y-%m-%dT%H:%M:%SZ', substr(loaded_at_text, 1, 4) || '-' || substr(loaded_at_text, 5, 2) || '-' || substr(loaded_at_text, 7, 2))
               WHEN length(loaded_at_text) = 10 AND TRY_CAST(loaded_at_text AS BIGINT) IS NOT NULL THEN strftime('%Y-%m-%dT%H:%M:%SZ', CAST(loaded_at_text AS REAL), 'unixepoch')
               WHEN length(loaded_at_text) = 13 AND TRY_CAST(loaded_at_text AS DOUBLE) IS NOT NULL THEN strftime('%Y-%m-%dT%H:%M:%SZ', CAST(loaded_at_text AS REAL) / 1000.0, 'unixepoch')
               WHEN length(loaded_at_text) = 16 AND TRY_CAST(loaded_at_text AS DOUBLE) IS NOT NULL THEN strftime('%Y-%m-%dT%H:%M:%SZ', CAST(loaded_at_text AS REAL) / 1000000.0, 'unixepoch')
               WHEN length(loaded_at_text) = 19 AND TRY_CAST(loaded_at_text AS DOUBLE) IS NOT NULL THEN strftime('%Y-%m-%dT%H:%M:%SZ', CAST(loaded_at_text AS REAL) / 1000000000.0, 'unixepoch')
               WHEN substr(loaded_at_text, -1) = 'Z' THEN replace(loaded_at_text, ' ', 'T')
               WHEN substr(loaded_at_text, -6) IN ('+00:00', '-00:00') THEN replace(substr(loaded_at_text, 1, CAST(length(loaded_at_text) - 6 AS BIGINT)), ' ', 'T') || 'Z'
               WHEN substr(loaded_at_text, -5) IN ('+0000', '-0000') THEN replace(substr(loaded_at_text, 1, CAST(length(loaded_at_text) - 5 AS BIGINT)), ' ', 'T') || 'Z'
               WHEN substr(loaded_at_text, -3) IN ('+00', '-00') THEN replace(substr(loaded_at_text, 1, CAST(length(loaded_at_text) - 3 AS BIGINT)), ' ', 'T') || 'Z'
               ELSE strftime('%Y-%m-%dT%H:%M:%SZ', CASE WHEN upper(loaded_at_text) LIKE '% UTC' THEN substr(loaded_at_text, 1, CAST(length(loaded_at_text) - 4 AS BIGINT)) WHEN upper(loaded_at_text) LIKE '% GMT' THEN substr(loaded_at_text, 1, CAST(length(loaded_at_text) - 4 AS BIGINT)) ELSE replace(loaded_at_text, 'T', ' ') END)
           END AS loaded_at_utc
    FROM clean
),
ranked AS (
    SELECT parsed.*, ROW_NUMBER() OVER (PARTITION BY machine, read_at_utc ORDER BY COALESCE(batch_id, '') DESC, COALESCE(loaded_at_utc, '') DESC, COALESCE(job, '') DESC, COALESCE(counter, -1) DESC) AS version_rank
    FROM parsed
    WHERE machine IS NOT NULL AND read_at_utc IS NOT NULL
)
SELECT machine, job, counter, quality, read_at_utc, batch_id, loaded_at_utc
FROM ranked
WHERE version_rank = 1

-- task: scrap_tickets_history
WITH normalized AS (
    SELECT
        CASE
            WHEN substr(trim(ticket_id), 1, 2) = '="' THEN trim(replace(substr(trim(ticket_id), 3), '"', ''))
            WHEN substr(trim(ticket_id), 1, 1) = char(39) THEN trim(substr(trim(ticket_id), 2))
            ELSE trim(ticket_id)
        END AS ticket_id,
        CASE
            WHEN substr(trim(job), 1, 2) = '="' THEN trim(replace(substr(trim(job), 3), '"', ''))
            WHEN substr(trim(job), 1, 1) = char(39) THEN trim(substr(trim(job), 2))
            ELSE trim(job)
        END AS job,
        TRY_CAST(
            CASE
                WHEN substr(trim(qty), 1, 2) = '="' THEN replace(substr(trim(qty), 3), '"', '')
                WHEN substr(trim(qty), 1, 1) = char(39) THEN substr(trim(qty), 2)
                ELSE trim(qty)
            END AS DECIMAL(18, 6)
        ) AS qty,
        lower(
            CASE
                WHEN substr(trim(unit), 1, 2) = '="' THEN trim(replace(substr(trim(unit), 3), '"', ''))
                WHEN substr(trim(unit), 1, 1) = char(39) THEN trim(substr(trim(unit), 2))
                ELSE trim(unit)
            END
        ) AS unit,
        CASE
            WHEN substr(trim(booked_at), -1) = 'Z' THEN replace(trim(booked_at), ' ', 'T')
            WHEN substr(trim(booked_at), -6) IN ('+00:00', '-00:00') THEN replace(substr(trim(booked_at), 1, CAST(length(trim(booked_at)) - 6 AS BIGINT)), ' ', 'T') || 'Z'
            WHEN substr(trim(booked_at), -5) IN ('+0000', '-0000') THEN replace(substr(trim(booked_at), 1, CAST(length(trim(booked_at)) - 5 AS BIGINT)), ' ', 'T') || 'Z'
            WHEN substr(trim(booked_at), -3) IN ('+00', '-00') THEN replace(substr(trim(booked_at), 1, CAST(length(trim(booked_at)) - 3 AS BIGINT)), ' ', 'T') || 'Z'
            ELSE trim(booked_at)
        END AS booked_at_utc,
        CASE
            WHEN substr(trim(_batch_id), 5, 1) = '/' THEN replace(substr(trim(_batch_id), 1, 10), '/', '-')
            ELSE substr(trim(_batch_id), 1, 10)
        END AS batch_id,
        CASE
            WHEN substr(trim(_loaded_at), -1) = 'Z' THEN replace(trim(_loaded_at), ' ', 'T')
            WHEN substr(trim(_loaded_at), -6) IN ('+00:00', '-00:00') THEN replace(substr(trim(_loaded_at), 1, CAST(length(trim(_loaded_at)) - 6 AS BIGINT)), ' ', 'T') || 'Z'
            WHEN substr(trim(_loaded_at), -5) IN ('+0000', '-0000') THEN replace(substr(trim(_loaded_at), 1, CAST(length(trim(_loaded_at)) - 5 AS BIGINT)), ' ', 'T') || 'Z'
            WHEN substr(trim(_loaded_at), -3) IN ('+00', '-00') THEN replace(substr(trim(_loaded_at), 1, CAST(length(trim(_loaded_at)) - 3 AS BIGINT)), ' ', 'T') || 'Z'
            ELSE trim(_loaded_at)
        END AS loaded_at_utc
    FROM scrap_tickets
),
cleaned AS (
    SELECT
        CASE WHEN upper(ticket_id) IN ('', 'NULL', 'N/A', '-') THEN NULL ELSE ticket_id END AS ticket_id,
        CASE WHEN upper(job) IN ('', 'NULL', 'N/A', '-') THEN NULL ELSE job END AS job,
        qty,
        unit,
        booked_at_utc,
        batch_id,
        loaded_at_utc
    FROM normalized
),
keyed AS (
    SELECT cleaned.*,
           COALESCE(ticket_id, 'anon:' || COALESCE(job, '') || '|' || COALESCE(booked_at_utc, '') || '|' || COALESCE(CAST(qty AS VARCHAR), '') || '|' || COALESCE(unit, '')) AS ticket_key
    FROM cleaned
),
ranked AS (
    SELECT keyed.*,
           ROW_NUMBER() OVER (
               PARTITION BY ticket_key
               ORDER BY COALESCE(batch_id, '') DESC, COALESCE(loaded_at_utc, '') DESC
           ) AS version_rank
    FROM keyed
)
SELECT ticket_key, ticket_id, job, qty, unit, booked_at_utc, batch_id, loaded_at_utc
FROM ranked
WHERE version_rank = 1

-- task: jobs_history
WITH source_rows AS (
    SELECT
        NULLIF(trim(job, ' ' || char(9) || char(10) || char(13) || char(160)), '') AS job,
        NULLIF(trim(part, ' ' || char(9) || char(10) || char(13) || char(160)), '') AS part,
        NULLIF(trim(cavities, ' ' || char(9) || char(10) || char(13) || char(160)), '') AS cavities_text,
        NULLIF(trim(part_weight_g, ' ' || char(9) || char(10) || char(13) || char(160)), '') AS part_weight_text,
        lower(NULLIF(trim(job_type, ' ' || char(9) || char(10) || char(13) || char(160)), '')) AS job_type,
        NULLIF(trim(_loaded_at, ' ' || char(9) || char(10) || char(13) || char(160)), '') AS loaded_at_text
    FROM jobs
),
id_text AS (
    SELECT source_rows.*,
           CASE
               WHEN substr(job, 1, 2) = '="' AND substr(job, -1) = '"'
               THEN substr(job, 3, length(job) - 3)
               WHEN substr(job, 1, 1) = char(39) THEN substr(job, 2)
               ELSE job
           END AS job_unwrapped,
           CASE
               WHEN substr(part, 1, 2) = '="' AND substr(part, -1) = '"'
               THEN substr(part, 3, length(part) - 3)
               WHEN substr(part, 1, 1) = char(39) THEN substr(part, 2)
               ELSE part
           END AS part_unwrapped,
           CASE
               WHEN substr(cavities_text, 1, 2) = '="' AND substr(cavities_text, -1) = '"'
               THEN substr(cavities_text, 3, length(cavities_text) - 3)
               WHEN substr(cavities_text, 1, 1) = char(39) THEN substr(cavities_text, 2)
               ELSE cavities_text
           END AS cavities_unwrapped,
           CASE
               WHEN substr(part_weight_text, 1, 2) = '="' AND substr(part_weight_text, -1) = '"'
               THEN substr(part_weight_text, 3, length(part_weight_text) - 3)
               WHEN substr(part_weight_text, 1, 1) = char(39) THEN substr(part_weight_text, 2)
               ELSE part_weight_text
           END AS part_weight_unwrapped,
           CASE
               WHEN substr(job_type, 1, 2) = '="' AND substr(job_type, -1) = '"'
               THEN substr(job_type, 3, length(job_type) - 3)
               WHEN substr(job_type, 1, 1) = char(39) THEN substr(job_type, 2)
               ELSE job_type
           END AS job_type_unwrapped,
           CASE
               WHEN substr(loaded_at_text, 1, 2) = '="' AND substr(loaded_at_text, -1) = '"'
               THEN substr(loaded_at_text, 3, length(loaded_at_text) - 3)
               WHEN substr(loaded_at_text, 1, 1) = char(39) THEN substr(loaded_at_text, 2)
               ELSE loaded_at_text
           END AS loaded_at_unwrapped
    FROM source_rows
),
parsed AS (
    SELECT
        CASE
            WHEN upper(job_unwrapped) IN (
                'NULL', 'NONE', 'NIL', 'NA', 'N/A', 'NAN', 'NAT', 'N.A.',
                '(NULL)', '<NULL>', 'UNDEFINED', '#N/A', 'MISSING', '-', '--', '?',
                char(92) || 'N', char(92) || char(92) || 'N'
            ) THEN NULL
            WHEN regexp_like(job_unwrapped, '^[0-9]+[.]0+$')
            THEN substr(job_unwrapped, 1, instr(job_unwrapped, '.') - 1)
            ELSE job_unwrapped
        END AS job,
        CASE
            WHEN upper(part_unwrapped) IN (
                'NULL', 'NONE', 'NIL', 'NA', 'N/A', 'NAN', 'NAT', 'N.A.',
                '(NULL)', '<NULL>', 'UNDEFINED', '#N/A', 'MISSING', '-', '--', '?',
                char(92) || 'N', char(92) || char(92) || 'N'
            ) THEN NULL
            ELSE part_unwrapped
        END AS part,
        CASE
            WHEN regexp_like(cavities_unwrapped, '^[0-9]{1,9}([.]0+)?$')
            THEN CAST(
                CASE WHEN instr(cavities_unwrapped, '.') > 0
                     THEN substr(cavities_unwrapped, 1, instr(cavities_unwrapped, '.') - 1)
                     ELSE cavities_unwrapped END AS INTEGER
            )
            ELSE NULL
        END AS cavities,
        CASE
            WHEN regexp_like(part_weight_unwrapped, '^[0-9]{1,12}([.][0-9]{1,6})?$')
            THEN CAST(part_weight_unwrapped AS DECIMAL(18, 6))
            ELSE NULL
        END AS part_weight_g,
        lower(job_type_unwrapped) AS job_type,
        CASE
            WHEN regexp_like(loaded_at_unwrapped, '^[0-9]{8}$')
            THEN strftime('%Y-%m-%dT%H:%M:%SZ',
                substr(loaded_at_unwrapped, 1, 4) || '-' || substr(loaded_at_unwrapped, 5, 2) || '-' || substr(loaded_at_unwrapped, 7, 2))
            WHEN regexp_like(loaded_at_unwrapped, '^[0-9]{10}$')
            THEN strftime('%Y-%m-%dT%H:%M:%SZ', CAST(loaded_at_unwrapped AS REAL), 'unixepoch')
            WHEN regexp_like(loaded_at_unwrapped, '^[0-9]{13}$')
            THEN strftime('%Y-%m-%dT%H:%M:%SZ', CAST(loaded_at_unwrapped AS REAL) / 1000.0, 'unixepoch')
            WHEN regexp_like(loaded_at_unwrapped, '^[0-9]{16}$')
            THEN strftime('%Y-%m-%dT%H:%M:%SZ', CAST(loaded_at_unwrapped AS REAL) / 1000000.0, 'unixepoch')
            WHEN regexp_like(loaded_at_unwrapped, '^[0-9]{19}$')
            THEN strftime('%Y-%m-%dT%H:%M:%SZ', CAST(loaded_at_unwrapped AS REAL) / 1000000000.0, 'unixepoch')
            ELSE strftime('%Y-%m-%dT%H:%M:%SZ',
                CASE
                    WHEN regexp_like(loaded_at_unwrapped, '.*[+-][0-9]{4}$')
                    THEN substr(loaded_at_unwrapped, 1, length(loaded_at_unwrapped) - 2) || ':' || substr(loaded_at_unwrapped, -2)
                    WHEN regexp_like(loaded_at_unwrapped, '.*[+-][0-9]{2}$')
                    THEN loaded_at_unwrapped || ':00'
                    WHEN upper(loaded_at_unwrapped) LIKE '% UTC' THEN substr(loaded_at_unwrapped, 1, length(loaded_at_unwrapped) - 4)
                    WHEN upper(loaded_at_unwrapped) LIKE '% GMT' THEN substr(loaded_at_unwrapped, 1, length(loaded_at_unwrapped) - 4)
                    WHEN regexp_like(loaded_at_unwrapped, '^[0-9]{4}/[0-9]{2}/[0-9]{2}')
                    THEN replace(replace(loaded_at_unwrapped, '/', '-'), 'T', ' ')
                    ELSE replace(replace(loaded_at_unwrapped, 'T', ' '), 't', ' ')
                END)
        END AS loaded_at_utc
    FROM id_text
),
ranked AS (
    SELECT parsed.*,
           ROW_NUMBER() OVER (
               PARTITION BY job, loaded_at_utc
               ORDER BY COALESCE(part, '') DESC,
                        COALESCE(cavities, -1) DESC,
                        COALESCE(part_weight_g, -1) DESC,
                        COALESCE(job_type, '') DESC
           ) AS version_rank
    FROM parsed
    WHERE job IS NOT NULL
      AND loaded_at_utc IS NOT NULL
)
SELECT job, part, cavities, part_weight_g, job_type, loaded_at_utc
FROM ranked
WHERE version_rank = 1

-- task: job_output
WITH valid_reads AS (
    SELECT machine, job, counter, read_at_utc
    FROM shot_counts_history
    WHERE quality = '192'
      AND read_at_utc >= '2026-11-06T06:00:00Z'
      AND read_at_utc <  '2026-12-06T06:00:00Z'
),
jobs_valid AS (
    SELECT job, part, cavities, part_weight_g, job_type, loaded_at_utc,
           CASE
               WHEN LAG(loaded_at_utc) OVER (PARTITION BY job ORDER BY loaded_at_utc) IS NULL
               THEN '0000-01-01T00:00:00Z'
               ELSE loaded_at_utc
           END AS valid_from,
           LEAD(loaded_at_utc) OVER (
               PARTITION BY job ORDER BY loaded_at_utc
           ) AS next_loaded_at_utc
    FROM jobs_history
),
first_reads AS (
    SELECT job, MIN(read_at_utc) AS started_at
    FROM valid_reads
    WHERE job IS NOT NULL
    GROUP BY job
),
job_context AS (
    SELECT f.job, f.started_at, j.part
    FROM first_reads f
    JOIN jobs_valid j
      ON j.job = f.job
     AND j.valid_from <= f.started_at
     AND (j.next_loaded_at_utc IS NULL OR f.started_at < j.next_loaded_at_utc)
    WHERE j.job_type = 'production'
),
sequenced_reads AS (
    SELECT machine, job, counter, read_at_utc,
           LAG(job) OVER (PARTITION BY machine ORDER BY read_at_utc) AS previous_job,
           LAG(counter) OVER (PARTITION BY machine ORDER BY read_at_utc) AS previous_counter,
           LAG(read_at_utc) OVER (PARTITION BY machine ORDER BY read_at_utc) AS previous_read_at
    FROM valid_reads
    WHERE counter IS NOT NULL
),
eligible_intervals AS (
    SELECT s.machine, s.job, s.read_at_utc,
           CASE
               WHEN s.counter >= s.previous_counter THEN s.counter - s.previous_counter
               WHEN s.counter = 0 AND s.previous_counter < 65535 THEN 0
               ELSE (s.counter - s.previous_counter + 65536) % 65536
           END AS interval_shots,
           CAST(strftime('%s', s.read_at_utc) AS INTEGER)
             - CAST(strftime('%s', s.previous_read_at) AS INTEGER) AS interval_seconds
    FROM sequenced_reads s
    WHERE s.job IS NOT NULL
      AND s.job = s.previous_job
      AND s.previous_counter IS NOT NULL
      AND s.previous_read_at IS NOT NULL
      AND s.job IN (SELECT job FROM job_context)
),
interval_totals AS (
    SELECT job,
           SUM(interval_shots) AS shots,
           SUM(interval_seconds) AS run_seconds
    FROM eligible_intervals
    GROUP BY job
),
parts_totals AS (
    SELECT i.job,
           SUM(i.interval_shots * COALESCE(j.cavities, 0)) AS parts_made
    FROM eligible_intervals i
    JOIN jobs_valid j
      ON j.job = i.job
     AND j.valid_from <= i.read_at_utc
     AND (j.next_loaded_at_utc IS NULL OR i.read_at_utc < j.next_loaded_at_utc)
    GROUP BY i.job
),
scrap_by_job AS (
    SELECT s.job,
           SUM(
               CASE
                   WHEN s.unit = 'pcs' THEN CAST(ROUND(s.qty) AS INTEGER)
                   WHEN s.unit = 'kg'
                        AND j.part_weight_g IS NOT NULL
                        AND j.part_weight_g > 0
                   THEN CAST(ROUND(s.qty * 1000.0 / j.part_weight_g) AS INTEGER)
                   ELSE 0
               END
           ) AS scrap_parts
    FROM scrap_tickets_history s
    LEFT JOIN jobs_valid j
      ON j.job = s.job
     AND j.valid_from <= s.booked_at_utc
     AND (j.next_loaded_at_utc IS NULL OR s.booked_at_utc < j.next_loaded_at_utc)
    WHERE s.job IS NOT NULL
      AND s.job IN (SELECT job FROM job_context)
      AND s.booked_at_utc >= '2026-11-06T06:00:00Z'
      AND s.booked_at_utc <  '2026-12-06T06:00:00Z'
      AND s.qty IS NOT NULL
      AND s.unit IN ('pcs', 'kg')
    GROUP BY s.job
)
SELECT c.job,
       c.part,
       CAST(COALESCE(i.shots, 0) AS INTEGER) AS shots,
       CAST(COALESCE(p.parts_made, 0) AS INTEGER) AS parts_made,
       CAST(COALESCE(s.scrap_parts, 0) AS INTEGER) AS scrap_parts,
       c.started_at,
       ROUND(COALESCE(i.run_seconds, 0) / 3600.0, 2) AS run_hours
FROM job_context c
LEFT JOIN interval_totals i ON i.job = c.job
LEFT JOIN parts_totals p ON p.job = c.job
LEFT JOIN scrap_by_job s ON s.job = c.job
