/* Grok Postgres port of gold_submit.sql (original SQLite dialect).
   Mappings applied:
   - GLOB 'pat' / NOT GLOB          → ~ / !~  (POSIX regex)
   - STRFTIME('%s', ts)             → EXTRACT(EPOCH FROM ts::timestamptz)::bigint
   - STRFTIME('%Y-...Z', ep, 'unixepoch') → to_char(to_timestamp(ep), 'YYYY-MM-DD"T"HH24:MI:SS"Z"')
   - CAST(x AS REAL)                → x::float8
   - INSTR(hay, needle)             → STRPOS(hay, needle)
   - LENGTH / SUBSTR / TRIM         → kept (compatible)
   Logic of sensors, history merges, rate-gated 16-bit wrap, cavity SCD and multi-unit scrap is preserved.
*/

/* dag.yml
dag: the_shot
schedule: "0 6,18 * * *"
tasks:
  wait_shot_counts:
    materialized: sensor
    schedule: nightly
    timeout: 22h
    soft_fail: true
    depends_on: [shot_counts]
  wait_scrap_tickets:
    materialized: sensor
    schedule: nightly
    timeout: 22h
    soft_fail: true
    depends_on: [scrap_tickets]
  wait_jobs:
    materialized: sensor
    schedule: nightly
    timeout: 22h
    soft_fail: true
    depends_on: [jobs]
  shot_counts_history:
    materialized: incremental
    schedule: nightly
    incremental_strategy: merge
    unique_key: [machine, read_at_epoch]
    trigger_rule: none_failed
    depends_on: [shot_counts, wait_shot_counts]
  scrap_tickets_history:
    materialized: incremental
    schedule: nightly
    incremental_strategy: merge
    unique_key: [ticket_id]
    trigger_rule: none_failed
    depends_on: [scrap_tickets, wait_scrap_tickets]
  jobs_history:
    materialized: incremental
    incremental_strategy: merge
    unique_key: [job, loaded_epoch]
    trigger_rule: none_failed
    depends_on: [jobs, wait_jobs]
  job_output:
    materialized: table
    schedule: nightly
    trigger_rule: none_failed
    depends_on: [shot_counts_history, scrap_tickets_history, jobs_history]
    tests:
      - unique: job
      - not_null: job
      - not_null: shots
      - not_null: parts_made
      - not_null: scrap_parts
      - not_null: started_at
      - not_null: run_hours
*/
 
-- task: wait_shot_counts
SELECT 1 AS ready
FROM (
    SELECT COUNT(*) AS n
    FROM shot_counts
    WHERE SUBSTRING(REPLACE(TRIM(COALESCE(_batch_id, '')), '/', '-'), 1, 10) = '{{ ds }}'
)
WHERE n > 0;
 
-- task: wait_scrap_tickets
SELECT 1 AS ready
FROM (
    SELECT COUNT(*) AS n
    FROM scrap_tickets
    WHERE SUBSTRING(REPLACE(TRIM(COALESCE(_batch_id, '')), '/', '-'), 1, 10) = '{{ ds }}'
)
WHERE n > 0;
 
-- task: wait_jobs
SELECT 1 AS ready
FROM (
    SELECT COUNT(*) AS n
    FROM jobs
    WHERE SUBSTRING(REPLACE(TRIM(COALESCE(_loaded_at, '')), '/', '-'), 1, 10) >= SUBSTRING('{{ ts }}', 1, 10)
)
WHERE n > 0;
 
-- task: shot_counts_history
WITH raw_pre AS (
    SELECT
        UPPER(TRIM(COALESCE(machine, ''))) AS m0,
        UPPER(TRIM(COALESCE(job, ''))) AS j0,
        REPLACE(REPLACE(UPPER(TRIM(COALESCE(counter, ''))), ',', ''), ' ', '') AS c0,
        UPPER(TRIM(COALESCE(quality, ''))) AS q0,
        TRIM(COALESCE(read_at, '')) AS r0,
        TRIM(COALESCE(_batch_id, '')) AS batch_id,
        TRIM(COALESCE(_loaded_at, '')) AS l0
    FROM shot_counts
    WHERE LOWER(TRIM(COALESCE(machine, ''))) != 'machine'
),
ts_step1 AS (
    SELECT
        m0,
        j0,
        c0,
        q0,
        batch_id,
        r0,
        l0,
        CASE
            WHEN UPPER(r0) LIKE '% UTC' THEN TRIM(SUBSTRING(r0, 1, LENGTH(r0) - 4)) || 'Z'
            WHEN UPPER(r0) LIKE '% GMT' THEN TRIM(SUBSTRING(r0, 1, LENGTH(r0) - 4)) || 'Z'
            WHEN UPPER(r0) LIKE '% EST' THEN TRIM(SUBSTRING(r0, 1, LENGTH(r0) - 4)) || '-05:00'
            WHEN UPPER(r0) LIKE '% EDT' THEN TRIM(SUBSTRING(r0, 1, LENGTH(r0) - 4)) || '-04:00'
            WHEN UPPER(r0) LIKE '% CST' THEN TRIM(SUBSTRING(r0, 1, LENGTH(r0) - 4)) || '-06:00'
            WHEN UPPER(r0) LIKE '% CDT' THEN TRIM(SUBSTRING(r0, 1, LENGTH(r0) - 4)) || '-05:00'
            WHEN UPPER(r0) LIKE '% MST' THEN TRIM(SUBSTRING(r0, 1, LENGTH(r0) - 4)) || '-07:00'
            WHEN UPPER(r0) LIKE '% MDT' THEN TRIM(SUBSTRING(r0, 1, LENGTH(r0) - 4)) || '-06:00'
            WHEN UPPER(r0) LIKE '% PST' THEN TRIM(SUBSTRING(r0, 1, LENGTH(r0) - 4)) || '-08:00'
            WHEN UPPER(r0) LIKE '% PDT' THEN TRIM(SUBSTRING(r0, 1, LENGTH(r0) - 4)) || '-07:00'
            WHEN UPPER(r0) LIKE '% CET' THEN TRIM(SUBSTRING(r0, 1, LENGTH(r0) - 4)) || '+01:00'
            WHEN UPPER(r0) LIKE '% CEST' THEN TRIM(SUBSTRING(r0, 1, LENGTH(r0) - 5)) || '+02:00'
            ELSE r0
        END AS r1,
        CASE
            WHEN UPPER(l0) LIKE '% UTC' THEN TRIM(SUBSTRING(l0, 1, LENGTH(l0) - 4)) || 'Z'
            WHEN UPPER(l0) LIKE '% GMT' THEN TRIM(SUBSTRING(l0, 1, LENGTH(l0) - 4)) || 'Z'
            ELSE l0
        END AS l1
    FROM raw_pre
),
ts_step2 AS (
    SELECT
        m0,
        j0,
        c0,
        q0,
        batch_id,
        r0,
        l0,
        CASE
            WHEN r1 ~ '^[0-9]{4}/[0-9]{2}/[0-9]{2}'
                THEN REPLACE(SUBSTRING(r1, 1, 10), '/', '-') || SUBSTRING(r1, 11)
            WHEN r1 ~ '^[0-9]{2}/[0-9]{2}/[0-9]{4}'
                THEN SUBSTRING(r1, 7, 4) || '-' || SUBSTRING(r1, 1, 2) || '-' || SUBSTRING(r1, 4, 2) || SUBSTRING(r1, 11)
            WHEN r1 ~ '^[0-9]{8}[Tt ][0-9]{6}'
                THEN SUBSTRING(r1, 1, 4) || '-' || SUBSTRING(r1, 5, 2) || '-' || SUBSTRING(r1, 7, 2) || 'T'
                     || SUBSTRING(r1, 10, 2) || ':' || SUBSTRING(r1, 12, 2) || ':' || SUBSTRING(r1, 14, 2) || SUBSTRING(r1, 16)
            WHEN r1 ~ '^[0-9]{14}$'
                AND CAST(SUBSTRING(r1, 1, 4) AS INTEGER) BETWEEN 2020 AND 2030
                THEN SUBSTRING(r1, 1, 4) || '-' || SUBSTRING(r1, 5, 2) || '-' || SUBSTRING(r1, 7, 2) || 'T'
                     || SUBSTRING(r1, 9, 2) || ':' || SUBSTRING(r1, 11, 2) || ':' || SUBSTRING(r1, 13, 2) || 'Z'
            ELSE r1
        END AS r2,
        CASE
            WHEN l1 ~ '^[0-9]{4}/[0-9]{2}/[0-9]{2}'
                THEN REPLACE(SUBSTRING(l1, 1, 10), '/', '-') || SUBSTRING(l1, 11)
            ELSE l1
        END AS l2
    FROM ts_step1
),
parsed AS (
    SELECT
        CASE
            WHEN m0 IN ('', 'NULL', 'NONE', 'N/A', 'NA', '-', '--') THEN NULL
            WHEN m0 ~ '^M-[0-9]' AND SUBSTRING(m0, 3) !~ '[^0-9]' AND LENGTH(m0) > 2
                THEN CASE WHEN LENGTH(SUBSTRING(m0, 3)) <= 3 THEN 'M-' || SUBSTRING('000' || SUBSTRING(m0, 3), -3) ELSE 'M-' || SUBSTRING(m0, 3) END
            WHEN m0 ~ '^M[0-9]' AND SUBSTRING(m0, 2) !~ '[^0-9]' AND LENGTH(m0) > 1
                THEN CASE WHEN LENGTH(SUBSTRING(m0, 2)) <= 3 THEN 'M-' || SUBSTRING('000' || SUBSTRING(m0, 2), -3) ELSE 'M-' || SUBSTRING(m0, 2) END
            WHEN m0 ~ '^M[_ ][0-9]' AND SUBSTRING(m0, 3) !~ '[^0-9]' AND LENGTH(m0) > 2
                THEN CASE WHEN LENGTH(SUBSTRING(m0, 3)) <= 3 THEN 'M-' || SUBSTRING('000' || SUBSTRING(m0, 3), -3) ELSE 'M-' || SUBSTRING(m0, 3) END
            WHEN m0 ~ '^MACHINE[-_ ][0-9]' AND SUBSTRING(m0, 9) !~ '[^0-9]' AND LENGTH(m0) > 8
                THEN CASE WHEN LENGTH(SUBSTRING(m0, 9)) <= 3 THEN 'M-' || SUBSTRING('000' || SUBSTRING(m0, 9), -3) ELSE 'M-' || SUBSTRING(m0, 9) END
            WHEN m0 ~ '^[0-9]' AND m0 !~ '[^0-9]'
                THEN CASE WHEN LENGTH(m0) <= 3 THEN 'M-' || SUBSTRING('000' || m0, -3) ELSE 'M-' || m0 END
            ELSE m0
        END AS machine,
        CASE
            WHEN j0 IN ('', 'NULL', 'NONE', 'N/A', 'NA', 'IDLE', '-', '--', '0', '000000') THEN NULL
            WHEN j0 ~ '^J[0-9]' AND SUBSTRING(j0, 2) !~ '[^0-9]' AND LENGTH(j0) > 1 AND CAST(SUBSTRING(j0, 2) AS INTEGER) > 0
                THEN CASE WHEN LENGTH(SUBSTRING(j0, 2)) <= 6 THEN 'J' || SUBSTRING('000000' || SUBSTRING(j0, 2), -6) ELSE 'J' || SUBSTRING(j0, 2) END
            WHEN j0 ~ '^J[-_ ][0-9]' AND SUBSTRING(j0, 3) !~ '[^0-9]' AND LENGTH(j0) > 2 AND CAST(SUBSTRING(j0, 3) AS INTEGER) > 0
                THEN CASE WHEN LENGTH(SUBSTRING(j0, 3)) <= 6 THEN 'J' || SUBSTRING('000000' || SUBSTRING(j0, 3), -6) ELSE 'J' || SUBSTRING(j0, 3) END
            WHEN j0 ~ '^JOB[0-9]' AND SUBSTRING(j0, 4) !~ '[^0-9]' AND LENGTH(j0) > 3 AND CAST(SUBSTRING(j0, 4) AS INTEGER) > 0
                THEN CASE WHEN LENGTH(SUBSTRING(j0, 4)) <= 6 THEN 'J' || SUBSTRING('000000' || SUBSTRING(j0, 4), -6) ELSE 'J' || SUBSTRING(j0, 4) END
            WHEN j0 ~ '^JOB[-_ ][0-9]' AND SUBSTRING(j0, 5) !~ '[^0-9]' AND LENGTH(j0) > 4 AND CAST(SUBSTRING(j0, 5) AS INTEGER) > 0
                THEN CASE WHEN LENGTH(SUBSTRING(j0, 5)) <= 6 THEN 'J' || SUBSTRING('000000' || SUBSTRING(j0, 5), -6) ELSE 'J' || SUBSTRING(j0, 5) END
            WHEN j0 ~ '^[0-9]' AND j0 !~ '[^0-9]' AND LENGTH(j0) BETWEEN 1 AND 7 AND CAST(j0 AS INTEGER) > 0
                THEN CASE WHEN LENGTH(j0) <= 6 THEN 'J' || SUBSTRING('000000' || j0, -6) ELSE 'J' || j0 END
            ELSE NULL
        END AS job,
        CASE
            WHEN c0 ~ '^0X[0-9A-F]' AND SUBSTRING(c0, 3) !~ '[^0-9A-F]' AND LENGTH(c0) BETWEEN 3 AND 10 THEN
                (STRPOS('0123456789ABCDEF', SUBSTRING(SUBSTRING('0000' || SUBSTRING(c0, 3), -4), 1, 1)) - 1) * 4096
                + (STRPOS('0123456789ABCDEF', SUBSTRING(SUBSTRING('0000' || SUBSTRING(c0, 3), -4), 2, 1)) - 1) * 256
                + (STRPOS('0123456789ABCDEF', SUBSTRING(SUBSTRING('0000' || SUBSTRING(c0, 3), -4), 3, 1)) - 1) * 16
                + (STRPOS('0123456789ABCDEF', SUBSTRING(SUBSTRING('0000' || SUBSTRING(c0, 3), -4), 4, 1)) - 1)
            WHEN c0 ~ '[0-9]'
                AND LTRIM(LTRIM(c0, '+'), '-') !~ '[^0-9.]'
                AND (LENGTH(c0) - LENGTH(REPLACE(c0, '.', ''))) <= 1
                AND (LENGTH(c0) - LENGTH(REPLACE(REPLACE(c0, '+', ''), '-', ''))) <= 1
                AND (c0 NOT LIKE '%+%' OR SUBSTRING(c0, 1, 1) = '+')
                AND (c0 NOT LIKE '%-%' OR SUBSTRING(c0, 1, 1) = '-') THEN
                CASE
                    WHEN CAST(ROUND(CAST(c0 AS float8)) AS INTEGER) BETWEEN -32768 AND -1
                        THEN CAST(ROUND(CAST(c0 AS float8)) AS INTEGER) + 65536
                    WHEN CAST(ROUND(CAST(c0 AS float8)) AS INTEGER) BETWEEN 0 AND 65535
                        THEN CAST(ROUND(CAST(c0 AS float8)) AS INTEGER)
                    WHEN CAST(ROUND(CAST(c0 AS float8)) AS INTEGER) >= 65536
                        THEN CAST(ROUND(CAST(c0 AS float8)) AS INTEGER) % 65536
                    ELSE NULL
                END
            ELSE NULL
        END AS counter_u16,
        CASE
            WHEN q0 IN ('192', '192.0', '192.00', '0XC0', 'GOOD') THEN 1
            ELSE 0
        END AS quality_ok,
        CASE
            WHEN r0 ~ '^[0-9]' AND r0 ~ '[0-9]' AND r0 !~ '[^0-9.]' AND (LENGTH(r0) - LENGTH(REPLACE(r0, '.', ''))) <= 1 AND LENGTH(r0) >= 9
                AND NOT (r0 ~ '^[0-9]{14}$' AND CAST(SUBSTRING(r0, 1, 4) AS INTEGER) BETWEEN 2020 AND 2030) THEN
                CASE
                    WHEN CAST(r0 AS float8) >= 100000000000000.0 THEN CAST(CAST(r0 AS float8) / 1000000.0 AS INTEGER)
                    WHEN CAST(r0 AS float8) >= 100000000000.0 THEN CAST(CAST(r0 AS float8) / 1000.0 AS INTEGER)
                    ELSE CAST(CAST(r0 AS float8) AS INTEGER)
                END
            ELSE CAST(EXTRACT(EPOCH FROM
                CASE
                    WHEN r2 ~ '[+-][0-9]{2}$' THEN (r2 || ':00')::timestamptz
                    WHEN r2 ~ '[+-][0-9]{4}$' THEN (SUBSTRING(r2, 1, LENGTH(r2) - 2) || ':' || SUBSTRING(r2, -2))::timestamptz
                    ELSE r2::timestamptz
                END
            ) AS INTEGER)
        END AS read_at_epoch,
        batch_id,
        COALESCE(
            CASE
                WHEN l0 ~ '^[0-9]' AND l0 ~ '[0-9]' AND l0 !~ '[^0-9.]' AND (LENGTH(l0) - LENGTH(REPLACE(l0, '.', ''))) <= 1 AND LENGTH(l0) >= 9 THEN
                    CASE
                        WHEN CAST(l0 AS float8) >= 100000000000000.0 THEN CAST(CAST(l0 AS float8) / 1000000.0 AS INTEGER)
                        WHEN CAST(l0 AS float8) >= 100000000000.0 THEN CAST(CAST(l0 AS float8) / 1000.0 AS INTEGER)
                        ELSE CAST(CAST(l0 AS float8) AS INTEGER)
                    END
                ELSE CAST(EXTRACT(EPOCH FROM
                    CASE
                        WHEN l2 ~ '[+-][0-9]{2}$' THEN (l2 || ':00')::timestamptz
                        WHEN l2 ~ '[+-][0-9]{4}$' THEN (SUBSTRING(l2, 1, LENGTH(l2) - 2) || ':' || SUBSTRING(l2, -2))::timestamptz
                        ELSE l2::timestamptz
                    END
                ) AS INTEGER)
            END,
            0
        ) AS loaded_epoch
    FROM ts_step2
),
deduped AS (
    SELECT
        machine,
        job,
        counter_u16,
        quality_ok,
        read_at_epoch,
        batch_id,
        loaded_epoch,
        ROW_NUMBER() OVER (
            PARTITION BY machine, read_at_epoch
            ORDER BY
                loaded_epoch DESC,
                batch_id DESC,
                quality_ok DESC,
                CASE WHEN counter_u16 IS NOT NULL THEN 1 ELSE 0 END DESC,
                CASE WHEN job IS NOT NULL THEN 1 ELSE 0 END DESC
        ) AS rn
    FROM parsed
    WHERE machine IS NOT NULL
      AND read_at_epoch BETWEEN 1577836800 AND 1893456000
)
SELECT
    src.machine,
    src.job,
    src.counter_u16,
    src.quality_ok,
    src.read_at_epoch,
    src.batch_id,
    src.loaded_epoch
FROM deduped AS src
{% if is_incremental() %}
LEFT JOIN {{ this }} AS t
  ON t.machine = src.machine
 AND t.read_at_epoch = src.read_at_epoch
{% endif %}
WHERE src.rn = 1
{% if is_incremental() %}
  AND (
      t.machine IS NULL
      OR src.loaded_epoch > t.loaded_epoch
      OR (src.loaded_epoch = t.loaded_epoch AND src.batch_id > t.batch_id)
  )
{% endif %}
;
 
-- task: scrap_tickets_history
WITH raw_pre AS (
    SELECT
        UPPER(TRIM(COALESCE(ticket_id, ''))) AS tid,
        UPPER(TRIM(COALESCE(job, ''))) AS j0,
        LOWER(REPLACE(TRIM(COALESCE(qty, '')), ',', '')) AS q_raw,
        LOWER(TRIM(COALESCE(unit, ''))) AS u_raw,
        TRIM(COALESCE(_batch_id, '')) AS batch_id,
        TRIM(COALESCE(_loaded_at, '')) AS l0
    FROM scrap_tickets
    WHERE LOWER(TRIM(COALESCE(ticket_id, ''))) != 'ticket_id'
),
ts_step AS (
    SELECT
        tid,
        j0,
        REPLACE(
            CASE
                WHEN q_raw LIKE '%pcs' THEN TRIM(SUBSTRING(q_raw, 1, LENGTH(q_raw) - 3))
                WHEN q_raw LIKE '%kg' THEN TRIM(SUBSTRING(q_raw, 1, LENGTH(q_raw) - 2))
                WHEN q_raw LIKE '%lb' THEN TRIM(SUBSTRING(q_raw, 1, LENGTH(q_raw) - 2))
                WHEN q_raw LIKE '%oz' THEN TRIM(SUBSTRING(q_raw, 1, LENGTH(q_raw) - 2))
                WHEN q_raw LIKE '%g' THEN TRIM(SUBSTRING(q_raw, 1, LENGTH(q_raw) - 1))
                ELSE q_raw
            END,
            ' ',
            ''
        ) AS q0,
        CASE
            WHEN u_raw != '' THEN u_raw
            WHEN q_raw LIKE '%pcs' THEN 'pcs'
            WHEN q_raw LIKE '%kg' THEN 'kg'
            WHEN q_raw LIKE '%lb' THEN 'lb'
            WHEN q_raw LIKE '%oz' THEN 'oz'
            WHEN q_raw LIKE '%g' THEN 'g'
            ELSE ''
        END AS u0,
        batch_id,
        l0,
        CASE
            WHEN UPPER(l0) LIKE '% UTC' THEN TRIM(SUBSTRING(l0, 1, LENGTH(l0) - 4)) || 'Z'
            WHEN UPPER(l0) LIKE '% GMT' THEN TRIM(SUBSTRING(l0, 1, LENGTH(l0) - 4)) || 'Z'
            ELSE l0
        END AS l1
    FROM raw_pre
),
parsed AS (
    SELECT
        CASE WHEN tid IN ('', 'NULL', 'NONE', 'N/A', 'NA', '-') THEN NULL ELSE tid END AS ticket_id,
        CASE
            WHEN j0 IN ('', 'NULL', 'NONE', 'N/A', 'NA', 'IDLE', '-', '--', '0', '000000') THEN NULL
            WHEN j0 ~ '^J[0-9]' AND SUBSTRING(j0, 2) !~ '[^0-9]' AND LENGTH(j0) > 1 AND CAST(SUBSTRING(j0, 2) AS INTEGER) > 0
                THEN CASE WHEN LENGTH(SUBSTRING(j0, 2)) <= 6 THEN 'J' || SUBSTRING('000000' || SUBSTRING(j0, 2), -6) ELSE 'J' || SUBSTRING(j0, 2) END
            WHEN j0 ~ '^J[-_ ][0-9]' AND SUBSTRING(j0, 3) !~ '[^0-9]' AND LENGTH(j0) > 2 AND CAST(SUBSTRING(j0, 3) AS INTEGER) > 0
                THEN CASE WHEN LENGTH(SUBSTRING(j0, 3)) <= 6 THEN 'J' || SUBSTRING('000000' || SUBSTRING(j0, 3), -6) ELSE 'J' || SUBSTRING(j0, 3) END
            WHEN j0 ~ '^JOB[0-9]' AND SUBSTRING(j0, 4) !~ '[^0-9]' AND LENGTH(j0) > 3 AND CAST(SUBSTRING(j0, 4) AS INTEGER) > 0
                THEN CASE WHEN LENGTH(SUBSTRING(j0, 4)) <= 6 THEN 'J' || SUBSTRING('000000' || SUBSTRING(j0, 4), -6) ELSE 'J' || SUBSTRING(j0, 4) END
            WHEN j0 ~ '^JOB[-_ ][0-9]' AND SUBSTRING(j0, 5) !~ '[^0-9]' AND LENGTH(j0) > 4 AND CAST(SUBSTRING(j0, 5) AS INTEGER) > 0
                THEN CASE WHEN LENGTH(SUBSTRING(j0, 5)) <= 6 THEN 'J' || SUBSTRING('000000' || SUBSTRING(j0, 5), -6) ELSE 'J' || SUBSTRING(j0, 5) END
            WHEN j0 ~ '^[0-9]' AND j0 !~ '[^0-9]' AND LENGTH(j0) BETWEEN 1 AND 7 AND CAST(j0 AS INTEGER) > 0
                THEN CASE WHEN LENGTH(j0) <= 6 THEN 'J' || SUBSTRING('000000' || j0, -6) ELSE 'J' || j0 END
            ELSE NULL
        END AS job,
        CASE
            WHEN q0 ~ '[0-9]'
                AND LTRIM(LTRIM(q0, '+'), '-') !~ '[^0-9.]'
                AND (LENGTH(q0) - LENGTH(REPLACE(q0, '.', ''))) <= 1
                AND (LENGTH(q0) - LENGTH(REPLACE(REPLACE(q0, '+', ''), '-', ''))) <= 1
                AND (q0 NOT LIKE '%+%' OR SUBSTRING(q0, 1, 1) = '+')
                AND (q0 NOT LIKE '%-%' OR SUBSTRING(q0, 1, 1) = '-')
                THEN CAST(q0 AS float8)
            ELSE NULL
        END AS qty_val,
        CASE
            WHEN u0 IN ('pcs', 'pc', 'piece', 'pieces', 'ea', 'each', 'parts', 'part', 'units', 'unit', 'count', 'ct') THEN 'pcs'
            WHEN u0 IN ('kg', 'kgs', 'kilo', 'kilos', 'kilogram', 'kilograms') THEN 'kg'
            WHEN u0 IN ('g', 'gr', 'gm', 'gms', 'gram', 'grams') THEN 'g'
            WHEN u0 IN ('lb', 'lbs', 'pound', 'pounds') THEN 'lb'
            WHEN u0 IN ('oz', 'ounce', 'ounces') THEN 'oz'
            ELSE NULL
        END AS unit_norm,
        batch_id,
        COALESCE(
            CASE
                WHEN l0 ~ '^[0-9]' AND l0 ~ '[0-9]' AND l0 !~ '[^0-9.]' AND (LENGTH(l0) - LENGTH(REPLACE(l0, '.', ''))) <= 1 AND LENGTH(l0) >= 9 THEN
                    CASE
                        WHEN CAST(l0 AS float8) >= 100000000000000.0 THEN CAST(CAST(l0 AS float8) / 1000000.0 AS INTEGER)
                        WHEN CAST(l0 AS float8) >= 100000000000.0 THEN CAST(CAST(l0 AS float8) / 1000.0 AS INTEGER)
                        ELSE CAST(CAST(l0 AS float8) AS INTEGER)
                    END
                ELSE CAST(EXTRACT(EPOCH FROM
                    CASE
                        WHEN l1 ~ '[+-][0-9]{2}$' THEN (l1 || ':00')::timestamptz
                        WHEN l1 ~ '[+-][0-9]{4}$' THEN (SUBSTRING(l1, 1, LENGTH(l1) - 2) || ':' || SUBSTRING(l1, -2))::timestamptz
                        ELSE l1::timestamptz
                    END
                ) AS INTEGER)
            END,
            0
        ) AS loaded_epoch
    FROM ts_step
),
deduped AS (
    SELECT
        ticket_id,
        job,
        qty_val,
        unit_norm,
        batch_id,
        loaded_epoch,
        ROW_NUMBER() OVER (
            PARTITION BY ticket_id
            ORDER BY
                loaded_epoch DESC,
                batch_id DESC,
                CASE WHEN qty_val IS NOT NULL AND unit_norm IS NOT NULL AND job IS NOT NULL THEN 1 ELSE 0 END DESC
        ) AS rn
    FROM parsed
    WHERE ticket_id IS NOT NULL
)
SELECT
    src.ticket_id,
    src.job,
    src.qty_val,
    src.unit_norm,
    src.batch_id,
    src.loaded_epoch
FROM deduped AS src
{% if is_incremental() %}
LEFT JOIN {{ this }} AS t
  ON t.ticket_id = src.ticket_id
{% endif %}
WHERE src.rn = 1
{% if is_incremental() %}
  AND (
      t.ticket_id IS NULL
      OR src.loaded_epoch > t.loaded_epoch
      OR (src.loaded_epoch = t.loaded_epoch AND src.batch_id > t.batch_id)
  )
{% endif %}
;
 
-- task: jobs_history
WITH raw_pre AS (
    SELECT
        UPPER(TRIM(COALESCE(job, ''))) AS j0,
        TRIM(COALESCE(part, '')) AS part0,
        TRIM(COALESCE(cavities, '')) AS cav0,
        LOWER(TRIM(COALESCE(part_weight_g, ''))) AS pw0,
        LOWER(TRIM(COALESCE(job_type, ''))) AS jt0,
        TRIM(COALESCE(_loaded_at, '')) AS l0
    FROM jobs
    WHERE LOWER(TRIM(COALESCE(job, ''))) != 'job'
),
ts_step AS (
    SELECT
        j0,
        part0,
        cav0,
        pw0,
        jt0,
        l0,
        CASE
            WHEN UPPER(l0) LIKE '% UTC' THEN TRIM(SUBSTRING(l0, 1, LENGTH(l0) - 4)) || 'Z'
            WHEN UPPER(l0) LIKE '% GMT' THEN TRIM(SUBSTRING(l0, 1, LENGTH(l0) - 4)) || 'Z'
            ELSE l0
        END AS l1
    FROM raw_pre
),
parsed AS (
    SELECT
        CASE
            WHEN j0 IN ('', 'NULL', 'NONE', 'N/A', 'NA', 'IDLE', '-', '--', '0', '000000') THEN NULL
            WHEN j0 ~ '^J[0-9]' AND SUBSTRING(j0, 2) !~ '[^0-9]' AND LENGTH(j0) > 1 AND CAST(SUBSTRING(j0, 2) AS INTEGER) > 0
                THEN CASE WHEN LENGTH(SUBSTRING(j0, 2)) <= 6 THEN 'J' || SUBSTRING('000000' || SUBSTRING(j0, 2), -6) ELSE 'J' || SUBSTRING(j0, 2) END
            WHEN j0 ~ '^J[-_ ][0-9]' AND SUBSTRING(j0, 3) !~ '[^0-9]' AND LENGTH(j0) > 2 AND CAST(SUBSTRING(j0, 3) AS INTEGER) > 0
                THEN CASE WHEN LENGTH(SUBSTRING(j0, 3)) <= 6 THEN 'J' || SUBSTRING('000000' || SUBSTRING(j0, 3), -6) ELSE 'J' || SUBSTRING(j0, 3) END
            WHEN j0 ~ '^JOB[0-9]' AND SUBSTRING(j0, 4) !~ '[^0-9]' AND LENGTH(j0) > 3 AND CAST(SUBSTRING(j0, 4) AS INTEGER) > 0
                THEN CASE WHEN LENGTH(SUBSTRING(j0, 4)) <= 6 THEN 'J' || SUBSTRING('000000' || SUBSTRING(j0, 4), -6) ELSE 'J' || SUBSTRING(j0, 4) END
            WHEN j0 ~ '^JOB[-_ ][0-9]' AND SUBSTRING(j0, 5) !~ '[^0-9]' AND LENGTH(j0) > 4 AND CAST(SUBSTRING(j0, 5) AS INTEGER) > 0
                THEN CASE WHEN LENGTH(SUBSTRING(j0, 5)) <= 6 THEN 'J' || SUBSTRING('000000' || SUBSTRING(j0, 5), -6) ELSE 'J' || SUBSTRING(j0, 5) END
            WHEN j0 ~ '^[0-9]' AND j0 !~ '[^0-9]' AND LENGTH(j0) BETWEEN 1 AND 7 AND CAST(j0 AS INTEGER) > 0
                THEN CASE WHEN LENGTH(j0) <= 6 THEN 'J' || SUBSTRING('000000' || j0, -6) ELSE 'J' || j0 END
            ELSE NULL
        END AS job,
        CASE
            WHEN part0 IN ('', 'NULL', 'NONE', 'N/A', 'NA', '-') THEN NULL
            ELSE UPPER(TRIM(part0))
        END AS part,
        CASE
            WHEN cav0 ~ '^[0-9]' AND cav0 !~ '[^0-9.]' AND (LENGTH(cav0) - LENGTH(REPLACE(cav0, '.', ''))) <= 1 THEN
                CAST(ROUND(CAST(cav0 AS float8)) AS INTEGER)
            ELSE NULL
        END AS cavities,
        CASE
            WHEN pw0 ~ '[0-9]' AND LTRIM(LTRIM(pw0, '+'), '-') !~ '[^0-9.]' AND (LENGTH(pw0) - LENGTH(REPLACE(pw0, '.', ''))) <= 1 THEN
                CAST(pw0 AS float8)
            ELSE NULL
        END AS part_weight_g,
        CASE
            WHEN jt0 IN ('', 'NULL', 'NONE', 'N/A', 'NA', '-') THEN NULL
            WHEN jt0 IN ('trial', 'trials', 'test', 'tests', 'sample', 'samples') THEN 'trial'
            ELSE 'production'
        END AS job_type,
        COALESCE(
            CASE
                WHEN l0 ~ '^[0-9]' AND l0 ~ '[0-9]' AND l0 !~ '[^0-9.]' AND (LENGTH(l0) - LENGTH(REPLACE(l0, '.', ''))) <= 1 AND LENGTH(l0) >= 9 THEN
                    CASE
                        WHEN CAST(l0 AS float8) >= 100000000000000.0 THEN CAST(CAST(l0 AS float8) / 1000000.0 AS INTEGER)
                        WHEN CAST(l0 AS float8) >= 100000000000.0 THEN CAST(CAST(l0 AS float8) / 1000.0 AS INTEGER)
                        ELSE CAST(CAST(l0 AS float8) AS INTEGER)
                    END
                ELSE CAST(EXTRACT(EPOCH FROM
                    CASE
                        WHEN l1 ~ '[+-][0-9]{2}$' THEN (l1 || ':00')::timestamptz
                        WHEN l1 ~ '[+-][0-9]{4}$' THEN (SUBSTRING(l1, 1, LENGTH(l1) - 2) || ':' || SUBSTRING(l1, -2))::timestamptz
                        ELSE l1::timestamptz
                    END
                ) AS INTEGER)
            END,
            0
        ) AS loaded_epoch
    FROM ts_step
),
deduped AS (
    SELECT
        job,
        part,
        cavities,
        part_weight_g,
        job_type,
        loaded_epoch,
        ROW_NUMBER() OVER (
            PARTITION BY job, loaded_epoch
            ORDER BY
                CASE WHEN part IS NOT NULL AND cavities IS NOT NULL AND part_weight_g IS NOT NULL THEN 1 ELSE 0 END DESC,
                CASE WHEN job_type IS NOT NULL THEN 1 ELSE 0 END DESC
        ) AS rn
    FROM parsed
    WHERE job IS NOT NULL
)
SELECT
    src.job,
    src.part,
    src.cavities,
    src.part_weight_g,
    src.job_type,
    src.loaded_epoch
FROM deduped AS src
{% if is_incremental() %}
LEFT JOIN {{ this }} AS t
  ON t.job = src.job
 AND t.loaded_epoch = src.loaded_epoch
{% endif %}
WHERE src.rn = 1
{% if is_incremental() %}
  AND (
      t.job IS NULL
      OR src.loaded_epoch > t.loaded_epoch
  )
{% endif %}
;
 
-- task: job_output
WITH job_meta AS (
    SELECT DISTINCT ON (job)
        job,
        part,
        cavities,
        part_weight_g,
        job_type,
        loaded_epoch
    FROM jobs_history
    ORDER BY job, loaded_epoch DESC
),
shot_clean AS (
    SELECT
        machine,
        job,
        counter_u16,
        quality_ok,
        read_at_epoch,
        LAG(counter_u16) OVER (PARTITION BY machine ORDER BY read_at_epoch) AS prev_counter,
        LAG(read_at_epoch) OVER (PARTITION BY machine ORDER BY read_at_epoch) AS prev_epoch,
        LAG(job) OVER (PARTITION BY machine ORDER BY read_at_epoch) AS prev_job
    FROM shot_counts_history
    WHERE quality_ok = 1
      AND counter_u16 IS NOT NULL
),
shot_deltas AS (
    SELECT
        machine,
        job,
        read_at_epoch,
        prev_epoch,
        CASE
            WHEN prev_counter IS NULL THEN 0
            WHEN counter_u16 >= prev_counter THEN counter_u16 - prev_counter
            WHEN (counter_u16 + 65536 - prev_counter) <= 2000 AND (read_at_epoch - prev_epoch) <= 14400 THEN counter_u16 + 65536 - prev_counter
            ELSE 0
        END AS delta_shots,
        CASE
            WHEN prev_epoch IS NULL THEN 0
            WHEN counter_u16 < prev_counter AND NOT ((counter_u16 + 65536 - prev_counter) <= 2000 AND (read_at_epoch - prev_epoch) <= 14400) THEN 0
            ELSE read_at_epoch - prev_epoch
        END AS delta_seconds
    FROM shot_clean
    WHERE job IS NOT NULL
),
job_prod AS (
    SELECT
        job,
        SUM(delta_shots) AS shots,
        SUM(delta_shots * COALESCE(m.cavities, 1)) AS parts_made,
        SUM(delta_seconds) AS total_dt_s
    FROM shot_deltas AS d
    LEFT JOIN job_meta AS m ON m.job = d.job
    GROUP BY job
),
job_first_read AS (
    SELECT
        job,
        MIN(read_at_epoch) AS first_read_epoch
    FROM shot_counts_history
    WHERE job IS NOT NULL
      AND quality_ok = 1
    GROUP BY job
),
scrap_norm AS (
    SELECT
        t.job,
        t.qty_val,
        t.unit_norm,
        CASE
            WHEN t.unit_norm = 'pcs' THEN t.qty_val
            WHEN t.unit_norm = 'kg' AND m.part_weight_g > 0 THEN (t.qty_val * 1000.0) / m.part_weight_g
            WHEN t.unit_norm = 'g' AND m.part_weight_g > 0 THEN t.qty_val / m.part_weight_g
            WHEN t.unit_norm = 'lb' AND m.part_weight_g > 0 THEN (t.qty_val * 453.592) / m.part_weight_g
            WHEN t.unit_norm = 'oz' AND m.part_weight_g > 0 THEN (t.qty_val * 28.3495) / m.part_weight_g
            ELSE NULL
        END AS scrap_parts_est
    FROM scrap_tickets_history AS t
    LEFT JOIN job_meta AS m ON m.job = t.job
    WHERE t.job IS NOT NULL
      AND t.qty_val IS NOT NULL
      AND t.unit_norm IS NOT NULL
),
job_scrap AS (
    SELECT
        job,
        SUM(scrap_parts_est) AS scrap_parts
    FROM scrap_norm
    WHERE scrap_parts_est IS NOT NULL
    GROUP BY job
)
SELECT
    f.job AS job,
    m.part AS part,
    CAST(COALESCE(p.shots, 0) AS INTEGER) AS shots,
    CAST(COALESCE(p.parts_made, 0) AS INTEGER) AS parts_made,
    CAST(CASE WHEN COALESCE(sc.scrap_parts, 0) < 0 THEN 0 ELSE COALESCE(sc.scrap_parts, 0) END AS INTEGER) AS scrap_parts,
    to_char(to_timestamp(f.first_read_epoch), 'YYYY-MM-DD"T"HH24:MI:SS"Z"') AS started_at,
    ROUND(COALESCE(p.total_dt_s, 0) / 3600.0, 2) AS run_hours
FROM job_first_read AS f
JOIN job_meta AS m ON m.job = f.job
LEFT JOIN job_prod AS p ON p.job = f.job
LEFT JOIN job_scrap AS sc ON sc.job = f.job
WHERE COALESCE(m.job_type, 'production') != 'trial'
ORDER BY f.first_read_epoch, f.job;
