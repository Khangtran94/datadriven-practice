/* dag.yml
dag: the_timecard
schedule: nightly           # 06:00 UTC
tasks:
  punches_history:
    materialized: incremental
    incremental_strategy: merge
    unique_key: [punch_id]
    depends_on: [punches]

  timecard_edits_history:
    materialized: incremental
    incremental_strategy: merge
    unique_key: [edit_id]
    depends_on: [timecard_edits]

  staff_history:
    materialized: incremental
    incremental_strategy: merge
    unique_key: [employee_id, rate_from, badge]
    depends_on: [staff]
    
  resolved_punches:
    materialized: table
    depends_on: [punches_history, staff_history]
  punch_events:
    materialized: table
    depends_on: [resolved_punches, timecard_edits_history]
  shift_events:
    materialized: table
    depends_on: [punch_events]
    
  timecards:
    materialized: table
    depends_on: [shift_events, staff_history]
*/

-- each file is 1 SELECT, built into a table of the file's name; dag.yml says what it runs after

-- task: punches_history
-- Incremental merge history. Re-read the complete rolling source window every run:
-- punches only retains the last 3 nights, so a strict _loaded_at watermark could miss
-- late copies/replays still present in that window.
-- Timestamp output is UTC ISO-8601 text at millisecond precision (SQLite strftime %f).

WITH source_rows AS (
    SELECT
        punch_id,
        clock_id,
        badge,
        direction,
        punched_at,
        _batch_id,
        _loaded_at
    FROM punches
),
cleaned_rows AS (
    SELECT
        CASE WHEN lower(trim(CAST(punch_id AS TEXT), ' '||char(9)||char(10)||char(13))) IN
            ('', 'null', 'none', 'nil', 'n/a', 'na', 'nan', 'nat', '(null)', '<null>', 'undefined', '#n/a', 'missing', '-', '--', '?', char(92)||'n')
            THEN NULL ELSE trim(CAST(punch_id AS TEXT), ' '||char(9)||char(10)||char(13)) END AS punch_id,
        CASE WHEN lower(trim(CAST(clock_id AS TEXT), ' '||char(9)||char(10)||char(13))) IN
            ('', 'null', 'none', 'nil', 'n/a', 'na', 'nan', 'nat', '(null)', '<null>', 'undefined', '#n/a', 'missing', '-', '--', '?', char(92)||'n')
            THEN NULL ELSE trim(CAST(clock_id AS TEXT), ' '||char(9)||char(10)||char(13)) END AS clock_id,
        CASE WHEN lower(trim(CAST(badge AS TEXT), ' '||char(9)||char(10)||char(13))) IN
            ('', 'null', 'none', 'nil', 'n/a', 'na', 'nan', 'nat', '(null)', '<null>', 'undefined', '#n/a', 'missing', '-', '--', '?', char(92)||'n')
            THEN NULL ELSE trim(CAST(badge AS TEXT), ' '||char(9)||char(10)||char(13)) END AS badge,
        direction AS direction_raw,
        CASE WHEN lower(trim(CAST(direction AS TEXT), ' '||char(9)||char(10)||char(13))) IN
            ('', 'null', 'none', 'nil', 'n/a', 'na', 'nan', 'nat', '(null)', '<null>', 'undefined', '#n/a', 'missing', '-', '--', '?', char(92)||'n')
            THEN NULL ELSE trim(CAST(direction AS TEXT), ' '||char(9)||char(10)||char(13)) END AS direction,
        punched_at AS punched_at_raw,
        CASE WHEN lower(trim(CAST(punched_at AS TEXT), ' '||char(9)||char(10)||char(13))) IN
            ('', 'null', 'none', 'nil', 'n/a', 'na', 'nan', 'nat', '(null)', '<null>', 'undefined', '#n/a', 'missing', '-', '--', '?', char(92)||'n')
            THEN NULL ELSE trim(CAST(punched_at AS TEXT), ' '||char(9)||char(10)||char(13)) END AS punched_at,
        CASE WHEN lower(trim(CAST(_batch_id AS TEXT), ' '||char(9)||char(10)||char(13))) IN
            ('', 'null', 'none', 'nil', 'n/a', 'na', 'nan', 'nat', '(null)', '<null>', 'undefined', '#n/a', 'missing', '-', '--', '?', char(92)||'n')
            THEN NULL ELSE trim(CAST(_batch_id AS TEXT), ' '||char(9)||char(10)||char(13)) END AS _batch_id,
        _loaded_at AS _loaded_at_raw,
        CASE WHEN lower(trim(CAST(_loaded_at AS TEXT), ' '||char(9)||char(10)||char(13))) IN
            ('', 'null', 'none', 'nil', 'n/a', 'na', 'nan', 'nat', '(null)', '<null>', 'undefined', '#n/a', 'missing', '-', '--', '?', char(92)||'n')
            THEN NULL ELSE trim(CAST(_loaded_at AS TEXT), ' '||char(9)||char(10)||char(13)) END AS _loaded_at
    FROM source_rows
),
normalized_inputs AS (
    SELECT
        punch_id,
        clock_id,
        badge,
        direction_raw,
        upper(trim(replace(replace(replace(replace(direction, '-', ' '), '_', ' '), '  ', ' '), '  ', ' '))) AS direction_norm,
        punched_at_raw,
        _batch_id,
        _loaded_at_raw,
        CASE
        WHEN NULLIF(trim(CAST(_loaded_at AS TEXT)), '') IS NULL OR lower(NULLIF(trim(CAST(_loaded_at AS TEXT)), '')) IN ('null', 'none', 'n/a', 'na', 'nan', 'nat')
            THEN NULL
        WHEN trim(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), '0123456789') = '' AND length(NULLIF(trim(CAST(_loaded_at AS TEXT)), '')) = 10
            THEN strftime('%Y-%m-%dT%H:%M:%fZ', CAST(NULLIF(trim(CAST(_loaded_at AS TEXT)), '') AS REAL), 'unixepoch')
        WHEN trim(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), '0123456789') = '' AND length(NULLIF(trim(CAST(_loaded_at AS TEXT)), '')) = 13
            THEN strftime('%Y-%m-%dT%H:%M:%fZ', CAST(NULLIF(trim(CAST(_loaded_at AS TEXT)), '') AS REAL) / 1000.0, 'unixepoch')
        WHEN trim(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), '0123456789') = '' AND length(NULLIF(trim(CAST(_loaded_at AS TEXT)), '')) = 16
            THEN strftime('%Y-%m-%dT%H:%M:%fZ', CAST(NULLIF(trim(CAST(_loaded_at AS TEXT)), '') AS REAL) / 1000000.0, 'unixepoch')
        WHEN trim(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), '0123456789') = '' AND length(NULLIF(trim(CAST(_loaded_at AS TEXT)), '')) = 19
            THEN strftime('%Y-%m-%dT%H:%M:%fZ', CAST(NULLIF(trim(CAST(_loaded_at AS TEXT)), '') AS REAL) / 1000000000.0, 'unixepoch')
        WHEN trim(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), '0123456789') = '' AND length(NULLIF(trim(CAST(_loaded_at AS TEXT)), '')) = 14
            THEN strftime('%Y-%m-%dT%H:%M:%fZ',
                substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''),1,4)||'-'||substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''),5,2)||'-'||substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''),7,2)||' '||
                substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''),9,2)||':'||substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''),11,2)||':'||substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''),13,2))
        WHEN trim(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), '0123456789') = '' AND length(NULLIF(trim(CAST(_loaded_at AS TEXT)), '')) = 17
            THEN strftime('%Y-%m-%dT%H:%M:%fZ',
                substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''),1,4)||'-'||substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''),5,2)||'-'||substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''),7,2)||' '||
                substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''),9,2)||':'||substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''),11,2)||':'||substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''),13,2)||'.'||substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''),15,3))
        WHEN substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), 3, 1) = '/'
             AND substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), 6, 1) = '/'
             AND upper(substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), -2)) IN ('AM', 'PM')
            THEN strftime('%Y-%m-%dT%H:%M:%fZ',
                substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), 7, 4)||'-'||
                substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), 1, 2)||'-'||
                substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), 4, 2)||' '||
                printf('%02d', CASE
                    WHEN upper(substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), -2)) = 'AM'
                         AND CAST(substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), 12, 2) AS INTEGER) = 12 THEN 0
                    WHEN upper(substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), -2)) = 'PM'
                         AND CAST(substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), 12, 2) AS INTEGER) < 12
                        THEN CAST(substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), 12, 2) AS INTEGER) + 12
                    ELSE CAST(substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), 12, 2) AS INTEGER)
                END)||':'||substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), 15, 2)||':00')
        ELSE strftime('%Y-%m-%dT%H:%M:%fZ', CASE
        WHEN upper(NULLIF(trim(CAST(_loaded_at AS TEXT)), '')) LIKE '%Z' THEN substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), 1, length(NULLIF(trim(CAST(_loaded_at AS TEXT)), '')) - 1) || '+00:00'
        WHEN NULLIF(trim(CAST(_loaded_at AS TEXT)), '') GLOB '*[+-][0-9][0-9][0-9][0-9]'
             THEN substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), 1, length(NULLIF(trim(CAST(_loaded_at AS TEXT)), '')) - 2) || ':' || substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), -2)
        WHEN NULLIF(trim(CAST(_loaded_at AS TEXT)), '') GLOB '*[+-][0-9][0-9]'
             THEN NULLIF(trim(CAST(_loaded_at AS TEXT)), '') || ':00'
        WHEN substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), 1, 10) GLOB '????/??/??'
             THEN replace(substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), 1, 10), '/', '-') || substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), 11)
        ELSE NULLIF(trim(CAST(_loaded_at AS TEXT)), '')
    END)
    END AS _loaded_at,
        CASE
        WHEN NULLIF(trim(CAST(punched_at AS TEXT)), '') IS NULL OR lower(NULLIF(trim(CAST(punched_at AS TEXT)), '')) IN ('null', 'none', 'n/a', 'na', 'nan', 'nat')
            THEN NULL
        WHEN trim(NULLIF(trim(CAST(punched_at AS TEXT)), ''), '0123456789') = '' AND length(NULLIF(trim(CAST(punched_at AS TEXT)), '')) = 10
            THEN strftime('%Y-%m-%dT%H:%M:%fZ', CAST(NULLIF(trim(CAST(punched_at AS TEXT)), '') AS REAL), 'unixepoch')
        WHEN trim(NULLIF(trim(CAST(punched_at AS TEXT)), ''), '0123456789') = '' AND length(NULLIF(trim(CAST(punched_at AS TEXT)), '')) = 13
            THEN strftime('%Y-%m-%dT%H:%M:%fZ', CAST(NULLIF(trim(CAST(punched_at AS TEXT)), '') AS REAL) / 1000.0, 'unixepoch')
        WHEN trim(NULLIF(trim(CAST(punched_at AS TEXT)), ''), '0123456789') = '' AND length(NULLIF(trim(CAST(punched_at AS TEXT)), '')) = 16
            THEN strftime('%Y-%m-%dT%H:%M:%fZ', CAST(NULLIF(trim(CAST(punched_at AS TEXT)), '') AS REAL) / 1000000.0, 'unixepoch')
        WHEN trim(NULLIF(trim(CAST(punched_at AS TEXT)), ''), '0123456789') = '' AND length(NULLIF(trim(CAST(punched_at AS TEXT)), '')) = 19
            THEN strftime('%Y-%m-%dT%H:%M:%fZ', CAST(NULLIF(trim(CAST(punched_at AS TEXT)), '') AS REAL) / 1000000000.0, 'unixepoch')
        WHEN trim(NULLIF(trim(CAST(punched_at AS TEXT)), ''), '0123456789') = '' AND length(NULLIF(trim(CAST(punched_at AS TEXT)), '')) = 14
            THEN strftime('%Y-%m-%dT%H:%M:%fZ',
                substr(NULLIF(trim(CAST(punched_at AS TEXT)), ''),1,4)||'-'||substr(NULLIF(trim(CAST(punched_at AS TEXT)), ''),5,2)||'-'||substr(NULLIF(trim(CAST(punched_at AS TEXT)), ''),7,2)||' '||
                substr(NULLIF(trim(CAST(punched_at AS TEXT)), ''),9,2)||':'||substr(NULLIF(trim(CAST(punched_at AS TEXT)), ''),11,2)||':'||substr(NULLIF(trim(CAST(punched_at AS TEXT)), ''),13,2))
        WHEN trim(NULLIF(trim(CAST(punched_at AS TEXT)), ''), '0123456789') = '' AND length(NULLIF(trim(CAST(punched_at AS TEXT)), '')) = 17
            THEN strftime('%Y-%m-%dT%H:%M:%fZ',
                substr(NULLIF(trim(CAST(punched_at AS TEXT)), ''),1,4)||'-'||substr(NULLIF(trim(CAST(punched_at AS TEXT)), ''),5,2)||'-'||substr(NULLIF(trim(CAST(punched_at AS TEXT)), ''),7,2)||' '||
                substr(NULLIF(trim(CAST(punched_at AS TEXT)), ''),9,2)||':'||substr(NULLIF(trim(CAST(punched_at AS TEXT)), ''),11,2)||':'||substr(NULLIF(trim(CAST(punched_at AS TEXT)), ''),13,2)||'.'||substr(NULLIF(trim(CAST(punched_at AS TEXT)), ''),15,3))
        WHEN substr(NULLIF(trim(CAST(punched_at AS TEXT)), ''), 3, 1) = '/'
             AND substr(NULLIF(trim(CAST(punched_at AS TEXT)), ''), 6, 1) = '/'
             AND upper(substr(NULLIF(trim(CAST(punched_at AS TEXT)), ''), -2)) IN ('AM', 'PM')
            THEN strftime('%Y-%m-%dT%H:%M:%fZ',
                substr(NULLIF(trim(CAST(punched_at AS TEXT)), ''), 7, 4)||'-'||
                substr(NULLIF(trim(CAST(punched_at AS TEXT)), ''), 1, 2)||'-'||
                substr(NULLIF(trim(CAST(punched_at AS TEXT)), ''), 4, 2)||' '||
                printf('%02d', CASE
                    WHEN upper(substr(NULLIF(trim(CAST(punched_at AS TEXT)), ''), -2)) = 'AM'
                         AND CAST(substr(NULLIF(trim(CAST(punched_at AS TEXT)), ''), 12, 2) AS INTEGER) = 12 THEN 0
                    WHEN upper(substr(NULLIF(trim(CAST(punched_at AS TEXT)), ''), -2)) = 'PM'
                         AND CAST(substr(NULLIF(trim(CAST(punched_at AS TEXT)), ''), 12, 2) AS INTEGER) < 12
                        THEN CAST(substr(NULLIF(trim(CAST(punched_at AS TEXT)), ''), 12, 2) AS INTEGER) + 12
                    ELSE CAST(substr(NULLIF(trim(CAST(punched_at AS TEXT)), ''), 12, 2) AS INTEGER)
                END)||':'||substr(NULLIF(trim(CAST(punched_at AS TEXT)), ''), 15, 2)||':00')
        ELSE strftime('%Y-%m-%dT%H:%M:%fZ', CASE
        WHEN upper(NULLIF(trim(CAST(punched_at AS TEXT)), '')) LIKE '%Z' THEN substr(NULLIF(trim(CAST(punched_at AS TEXT)), ''), 1, length(NULLIF(trim(CAST(punched_at AS TEXT)), '')) - 1) || '+00:00'
        WHEN NULLIF(trim(CAST(punched_at AS TEXT)), '') GLOB '*[+-][0-9][0-9][0-9][0-9]'
             THEN substr(NULLIF(trim(CAST(punched_at AS TEXT)), ''), 1, length(NULLIF(trim(CAST(punched_at AS TEXT)), '')) - 2) || ':' || substr(NULLIF(trim(CAST(punched_at AS TEXT)), ''), -2)
        WHEN NULLIF(trim(CAST(punched_at AS TEXT)), '') GLOB '*[+-][0-9][0-9]'
             THEN NULLIF(trim(CAST(punched_at AS TEXT)), '') || ':00'
        WHEN substr(NULLIF(trim(CAST(punched_at AS TEXT)), ''), 1, 10) GLOB '????/??/??'
             THEN replace(substr(NULLIF(trim(CAST(punched_at AS TEXT)), ''), 1, 10), '/', '-') || substr(NULLIF(trim(CAST(punched_at AS TEXT)), ''), 11)
        ELSE NULLIF(trim(CAST(punched_at AS TEXT)), '')
    END)
    END AS punched_at
    FROM cleaned_rows
),
canonicalized AS (
    SELECT
        punch_id,
        clock_id,
        badge,
        direction_raw,
        CASE direction_norm
        WHEN 'IN' THEN 'IN'
        WHEN 'CLOCK IN' THEN 'IN' WHEN 'CLOCKIN' THEN 'IN'
        WHEN 'PUNCH IN' THEN 'IN' WHEN 'PUNCHIN' THEN 'IN'
        WHEN 'CHECK IN' THEN 'IN' WHEN 'CHECKIN' THEN 'IN'
        WHEN 'TIME IN' THEN 'IN' WHEN 'TIMEIN' THEN 'IN'
        WHEN 'SIGN IN' THEN 'IN' WHEN 'SIGNIN' THEN 'IN'
        WHEN 'START SHIFT' THEN 'IN' WHEN 'SHIFT START' THEN 'IN'
        WHEN 'ON DUTY' THEN 'IN'
        WHEN 'OUT' THEN 'OUT'
        WHEN 'CLOCK OUT' THEN 'OUT' WHEN 'CLOCKOUT' THEN 'OUT'
        WHEN 'PUNCH OUT' THEN 'OUT' WHEN 'PUNCHOUT' THEN 'OUT'
        WHEN 'CHECK OUT' THEN 'OUT' WHEN 'CHECKOUT' THEN 'OUT'
        WHEN 'TIME OUT' THEN 'OUT' WHEN 'TIMEOUT' THEN 'OUT'
        WHEN 'SIGN OUT' THEN 'OUT' WHEN 'SIGNOUT' THEN 'OUT'
        WHEN 'END SHIFT' THEN 'OUT' WHEN 'SHIFT END' THEN 'OUT'
        WHEN 'OFF DUTY' THEN 'OUT'
        WHEN 'MEAL' THEN 'MEAL'
        WHEN 'LUNCH' THEN 'MEAL' WHEN 'LUNCH BREAK' THEN 'MEAL'
        WHEN 'MEAL BREAK' THEN 'MEAL' WHEN 'MEAL PERIOD' THEN 'MEAL'
        WHEN 'MEAL TIME' THEN 'MEAL' WHEN 'DINNER BREAK' THEN 'MEAL'
        WHEN 'BREAK FOR LUNCH' THEN 'MEAL'
        WHEN 'START MEAL' THEN 'MEAL' WHEN 'END MEAL' THEN 'MEAL'
        WHEN 'START LUNCH' THEN 'MEAL' WHEN 'END LUNCH' THEN 'MEAL'
        WHEN 'BREAK' THEN 'BREAK'
        WHEN 'REST BREAK' THEN 'BREAK' WHEN 'SHORT BREAK' THEN 'BREAK'
        WHEN 'COFFEE BREAK' THEN 'BREAK' WHEN 'TEA BREAK' THEN 'BREAK'
        WHEN 'SMOKE BREAK' THEN 'BREAK' WHEN 'PERSONAL BREAK' THEN 'BREAK'
        WHEN 'START BREAK' THEN 'BREAK' WHEN 'END BREAK' THEN 'BREAK'
        WHEN 'BREAK START' THEN 'BREAK' WHEN 'BREAK END' THEN 'BREAK'
        ELSE NULL
    END AS direction,
        punched_at_raw,
        punched_at,
        _batch_id,
        _loaded_at_raw,
        _loaded_at
    FROM normalized_inputs
),
deduplicated AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY punch_id
            ORDER BY _loaded_at DESC, _batch_id DESC,
                     json_array(clock_id, badge, direction_raw, punched_at_raw) DESC
        ) AS _rn
    FROM canonicalized
    WHERE punch_id IS NOT NULL AND punch_id <> ''
)
SELECT
    punch_id,
    clock_id,
    badge,
    direction_raw,
    direction,
    punched_at_raw,
    punched_at,
    _batch_id,
    _loaded_at_raw,
    _loaded_at
FROM deduplicated
WHERE _rn = 1;

-- task: timecard_edits_history
-- Re-read the full 3-night rolling landing on every run. An edit can be entered now
-- while referring to a punch_time from several days earlier; do not watermark by punch_time.
-- Timestamp output is UTC ISO-8601 text at millisecond precision (SQLite strftime %f).

WITH source_rows AS (
    SELECT
        edit_id,
        employee_id,
        action,
        direction,
        punch_time,
        entered_at,
        _batch_id,
        _loaded_at
    FROM timecard_edits
),
cleaned_rows AS (
    SELECT
        CASE WHEN lower(trim(CAST(edit_id AS TEXT), ' '||char(9)||char(10)||char(13))) IN
            ('', 'null', 'none', 'nil', 'n/a', 'na', 'nan', 'nat', '(null)', '<null>', 'undefined', '#n/a', 'missing', '-', '--', '?', char(92)||'n')
            THEN NULL ELSE trim(CAST(edit_id AS TEXT), ' '||char(9)||char(10)||char(13)) END AS edit_id,
        CASE WHEN lower(trim(CAST(employee_id AS TEXT), ' '||char(9)||char(10)||char(13))) IN
            ('', 'null', 'none', 'nil', 'n/a', 'na', 'nan', 'nat', '(null)', '<null>', 'undefined', '#n/a', 'missing', '-', '--', '?', char(92)||'n')
            THEN NULL ELSE trim(CAST(employee_id AS TEXT), ' '||char(9)||char(10)||char(13)) END AS employee_id,
        action AS action_raw,
        CASE WHEN lower(trim(CAST(action AS TEXT), ' '||char(9)||char(10)||char(13))) IN
            ('', 'null', 'none', 'nil', 'n/a', 'na', 'nan', 'nat', '(null)', '<null>', 'undefined', '#n/a', 'missing', '-', '--', '?', char(92)||'n')
            THEN NULL ELSE trim(CAST(action AS TEXT), ' '||char(9)||char(10)||char(13)) END AS action,
        direction AS direction_raw,
        CASE WHEN lower(trim(CAST(direction AS TEXT), ' '||char(9)||char(10)||char(13))) IN
            ('', 'null', 'none', 'nil', 'n/a', 'na', 'nan', 'nat', '(null)', '<null>', 'undefined', '#n/a', 'missing', '-', '--', '?', char(92)||'n')
            THEN NULL ELSE trim(CAST(direction AS TEXT), ' '||char(9)||char(10)||char(13)) END AS direction,
        punch_time AS punch_time_raw,
        CASE WHEN lower(trim(CAST(punch_time AS TEXT), ' '||char(9)||char(10)||char(13))) IN
            ('', 'null', 'none', 'nil', 'n/a', 'na', 'nan', 'nat', '(null)', '<null>', 'undefined', '#n/a', 'missing', '-', '--', '?', char(92)||'n')
            THEN NULL ELSE trim(CAST(punch_time AS TEXT), ' '||char(9)||char(10)||char(13)) END AS punch_time,
        entered_at AS entered_at_raw,
        CASE WHEN lower(trim(CAST(entered_at AS TEXT), ' '||char(9)||char(10)||char(13))) IN
            ('', 'null', 'none', 'nil', 'n/a', 'na', 'nan', 'nat', '(null)', '<null>', 'undefined', '#n/a', 'missing', '-', '--', '?', char(92)||'n')
            THEN NULL ELSE trim(CAST(entered_at AS TEXT), ' '||char(9)||char(10)||char(13)) END AS entered_at,
        CASE WHEN lower(trim(CAST(_batch_id AS TEXT), ' '||char(9)||char(10)||char(13))) IN
            ('', 'null', 'none', 'nil', 'n/a', 'na', 'nan', 'nat', '(null)', '<null>', 'undefined', '#n/a', 'missing', '-', '--', '?', char(92)||'n')
            THEN NULL ELSE trim(CAST(_batch_id AS TEXT), ' '||char(9)||char(10)||char(13)) END AS _batch_id,
        _loaded_at AS _loaded_at_raw,
        CASE WHEN lower(trim(CAST(_loaded_at AS TEXT), ' '||char(9)||char(10)||char(13))) IN
            ('', 'null', 'none', 'nil', 'n/a', 'na', 'nan', 'nat', '(null)', '<null>', 'undefined', '#n/a', 'missing', '-', '--', '?', char(92)||'n')
            THEN NULL ELSE trim(CAST(_loaded_at AS TEXT), ' '||char(9)||char(10)||char(13)) END AS _loaded_at
    FROM source_rows
),
normalized_inputs AS (
    SELECT
        edit_id,
        employee_id,
        action_raw,
        upper(trim(replace(replace(replace(replace(action, '-', ' '), '_', ' '), '  ', ' '), '  ', ' '))) AS action_norm,
        direction_raw,
        upper(trim(replace(replace(replace(replace(direction, '-', ' '), '_', ' '), '  ', ' '), '  ', ' '))) AS direction_norm,
        punch_time_raw,
        entered_at_raw,
        _batch_id,
        _loaded_at_raw,
        CASE
        WHEN NULLIF(trim(CAST(_loaded_at AS TEXT)), '') IS NULL OR lower(NULLIF(trim(CAST(_loaded_at AS TEXT)), '')) IN ('null', 'none', 'n/a', 'na', 'nan', 'nat')
            THEN NULL
        WHEN trim(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), '0123456789') = '' AND length(NULLIF(trim(CAST(_loaded_at AS TEXT)), '')) = 10
            THEN strftime('%Y-%m-%dT%H:%M:%fZ', CAST(NULLIF(trim(CAST(_loaded_at AS TEXT)), '') AS REAL), 'unixepoch')
        WHEN trim(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), '0123456789') = '' AND length(NULLIF(trim(CAST(_loaded_at AS TEXT)), '')) = 13
            THEN strftime('%Y-%m-%dT%H:%M:%fZ', CAST(NULLIF(trim(CAST(_loaded_at AS TEXT)), '') AS REAL) / 1000.0, 'unixepoch')
        WHEN trim(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), '0123456789') = '' AND length(NULLIF(trim(CAST(_loaded_at AS TEXT)), '')) = 16
            THEN strftime('%Y-%m-%dT%H:%M:%fZ', CAST(NULLIF(trim(CAST(_loaded_at AS TEXT)), '') AS REAL) / 1000000.0, 'unixepoch')
        WHEN trim(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), '0123456789') = '' AND length(NULLIF(trim(CAST(_loaded_at AS TEXT)), '')) = 19
            THEN strftime('%Y-%m-%dT%H:%M:%fZ', CAST(NULLIF(trim(CAST(_loaded_at AS TEXT)), '') AS REAL) / 1000000000.0, 'unixepoch')
        WHEN trim(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), '0123456789') = '' AND length(NULLIF(trim(CAST(_loaded_at AS TEXT)), '')) = 14
            THEN strftime('%Y-%m-%dT%H:%M:%fZ',
                substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''),1,4)||'-'||substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''),5,2)||'-'||substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''),7,2)||' '||
                substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''),9,2)||':'||substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''),11,2)||':'||substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''),13,2))
        WHEN trim(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), '0123456789') = '' AND length(NULLIF(trim(CAST(_loaded_at AS TEXT)), '')) = 17
            THEN strftime('%Y-%m-%dT%H:%M:%fZ',
                substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''),1,4)||'-'||substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''),5,2)||'-'||substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''),7,2)||' '||
                substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''),9,2)||':'||substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''),11,2)||':'||substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''),13,2)||'.'||substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''),15,3))
        WHEN substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), 3, 1) = '/'
             AND substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), 6, 1) = '/'
             AND upper(substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), -2)) IN ('AM', 'PM')
            THEN strftime('%Y-%m-%dT%H:%M:%fZ',
                substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), 7, 4)||'-'||
                substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), 1, 2)||'-'||
                substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), 4, 2)||' '||
                printf('%02d', CASE
                    WHEN upper(substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), -2)) = 'AM'
                         AND CAST(substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), 12, 2) AS INTEGER) = 12 THEN 0
                    WHEN upper(substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), -2)) = 'PM'
                         AND CAST(substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), 12, 2) AS INTEGER) < 12
                        THEN CAST(substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), 12, 2) AS INTEGER) + 12
                    ELSE CAST(substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), 12, 2) AS INTEGER)
                END)||':'||substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), 15, 2)||':00')
        ELSE strftime('%Y-%m-%dT%H:%M:%fZ', CASE
        WHEN upper(NULLIF(trim(CAST(_loaded_at AS TEXT)), '')) LIKE '%Z' THEN substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), 1, length(NULLIF(trim(CAST(_loaded_at AS TEXT)), '')) - 1) || '+00:00'
        WHEN NULLIF(trim(CAST(_loaded_at AS TEXT)), '') GLOB '*[+-][0-9][0-9][0-9][0-9]'
             THEN substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), 1, length(NULLIF(trim(CAST(_loaded_at AS TEXT)), '')) - 2) || ':' || substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), -2)
        WHEN NULLIF(trim(CAST(_loaded_at AS TEXT)), '') GLOB '*[+-][0-9][0-9]'
             THEN NULLIF(trim(CAST(_loaded_at AS TEXT)), '') || ':00'
        WHEN substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), 1, 10) GLOB '????/??/??'
             THEN replace(substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), 1, 10), '/', '-') || substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), 11)
        ELSE NULLIF(trim(CAST(_loaded_at AS TEXT)), '')
    END)
    END AS _loaded_at,
        CASE
        WHEN NULLIF(trim(CAST(punch_time AS TEXT)), '') IS NULL OR lower(NULLIF(trim(CAST(punch_time AS TEXT)), '')) IN ('null', 'none', 'n/a', 'na', 'nan', 'nat')
            THEN NULL
        WHEN trim(NULLIF(trim(CAST(punch_time AS TEXT)), ''), '0123456789') = '' AND length(NULLIF(trim(CAST(punch_time AS TEXT)), '')) = 10
            THEN strftime('%Y-%m-%dT%H:%M:%fZ', CAST(NULLIF(trim(CAST(punch_time AS TEXT)), '') AS REAL), 'unixepoch')
        WHEN trim(NULLIF(trim(CAST(punch_time AS TEXT)), ''), '0123456789') = '' AND length(NULLIF(trim(CAST(punch_time AS TEXT)), '')) = 13
            THEN strftime('%Y-%m-%dT%H:%M:%fZ', CAST(NULLIF(trim(CAST(punch_time AS TEXT)), '') AS REAL) / 1000.0, 'unixepoch')
        WHEN trim(NULLIF(trim(CAST(punch_time AS TEXT)), ''), '0123456789') = '' AND length(NULLIF(trim(CAST(punch_time AS TEXT)), '')) = 16
            THEN strftime('%Y-%m-%dT%H:%M:%fZ', CAST(NULLIF(trim(CAST(punch_time AS TEXT)), '') AS REAL) / 1000000.0, 'unixepoch')
        WHEN trim(NULLIF(trim(CAST(punch_time AS TEXT)), ''), '0123456789') = '' AND length(NULLIF(trim(CAST(punch_time AS TEXT)), '')) = 19
            THEN strftime('%Y-%m-%dT%H:%M:%fZ', CAST(NULLIF(trim(CAST(punch_time AS TEXT)), '') AS REAL) / 1000000000.0, 'unixepoch')
        WHEN trim(NULLIF(trim(CAST(punch_time AS TEXT)), ''), '0123456789') = '' AND length(NULLIF(trim(CAST(punch_time AS TEXT)), '')) = 14
            THEN strftime('%Y-%m-%dT%H:%M:%fZ',
                substr(NULLIF(trim(CAST(punch_time AS TEXT)), ''),1,4)||'-'||substr(NULLIF(trim(CAST(punch_time AS TEXT)), ''),5,2)||'-'||substr(NULLIF(trim(CAST(punch_time AS TEXT)), ''),7,2)||' '||
                substr(NULLIF(trim(CAST(punch_time AS TEXT)), ''),9,2)||':'||substr(NULLIF(trim(CAST(punch_time AS TEXT)), ''),11,2)||':'||substr(NULLIF(trim(CAST(punch_time AS TEXT)), ''),13,2))
        WHEN trim(NULLIF(trim(CAST(punch_time AS TEXT)), ''), '0123456789') = '' AND length(NULLIF(trim(CAST(punch_time AS TEXT)), '')) = 17
            THEN strftime('%Y-%m-%dT%H:%M:%fZ',
                substr(NULLIF(trim(CAST(punch_time AS TEXT)), ''),1,4)||'-'||substr(NULLIF(trim(CAST(punch_time AS TEXT)), ''),5,2)||'-'||substr(NULLIF(trim(CAST(punch_time AS TEXT)), ''),7,2)||' '||
                substr(NULLIF(trim(CAST(punch_time AS TEXT)), ''),9,2)||':'||substr(NULLIF(trim(CAST(punch_time AS TEXT)), ''),11,2)||':'||substr(NULLIF(trim(CAST(punch_time AS TEXT)), ''),13,2)||'.'||substr(NULLIF(trim(CAST(punch_time AS TEXT)), ''),15,3))
        WHEN substr(NULLIF(trim(CAST(punch_time AS TEXT)), ''), 3, 1) = '/'
             AND substr(NULLIF(trim(CAST(punch_time AS TEXT)), ''), 6, 1) = '/'
             AND upper(substr(NULLIF(trim(CAST(punch_time AS TEXT)), ''), -2)) IN ('AM', 'PM')
            THEN strftime('%Y-%m-%dT%H:%M:%fZ',
                substr(NULLIF(trim(CAST(punch_time AS TEXT)), ''), 7, 4)||'-'||
                substr(NULLIF(trim(CAST(punch_time AS TEXT)), ''), 1, 2)||'-'||
                substr(NULLIF(trim(CAST(punch_time AS TEXT)), ''), 4, 2)||' '||
                printf('%02d', CASE
                    WHEN upper(substr(NULLIF(trim(CAST(punch_time AS TEXT)), ''), -2)) = 'AM'
                         AND CAST(substr(NULLIF(trim(CAST(punch_time AS TEXT)), ''), 12, 2) AS INTEGER) = 12 THEN 0
                    WHEN upper(substr(NULLIF(trim(CAST(punch_time AS TEXT)), ''), -2)) = 'PM'
                         AND CAST(substr(NULLIF(trim(CAST(punch_time AS TEXT)), ''), 12, 2) AS INTEGER) < 12
                        THEN CAST(substr(NULLIF(trim(CAST(punch_time AS TEXT)), ''), 12, 2) AS INTEGER) + 12
                    ELSE CAST(substr(NULLIF(trim(CAST(punch_time AS TEXT)), ''), 12, 2) AS INTEGER)
                END)||':'||substr(NULLIF(trim(CAST(punch_time AS TEXT)), ''), 15, 2)||':00')
        ELSE strftime('%Y-%m-%dT%H:%M:%fZ', CASE
        WHEN upper(NULLIF(trim(CAST(punch_time AS TEXT)), '')) LIKE '%Z' THEN substr(NULLIF(trim(CAST(punch_time AS TEXT)), ''), 1, length(NULLIF(trim(CAST(punch_time AS TEXT)), '')) - 1) || '+00:00'
        WHEN NULLIF(trim(CAST(punch_time AS TEXT)), '') GLOB '*[+-][0-9][0-9][0-9][0-9]'
             THEN substr(NULLIF(trim(CAST(punch_time AS TEXT)), ''), 1, length(NULLIF(trim(CAST(punch_time AS TEXT)), '')) - 2) || ':' || substr(NULLIF(trim(CAST(punch_time AS TEXT)), ''), -2)
        WHEN NULLIF(trim(CAST(punch_time AS TEXT)), '') GLOB '*[+-][0-9][0-9]'
             THEN NULLIF(trim(CAST(punch_time AS TEXT)), '') || ':00'
        WHEN substr(NULLIF(trim(CAST(punch_time AS TEXT)), ''), 1, 10) GLOB '????/??/??'
             THEN replace(substr(NULLIF(trim(CAST(punch_time AS TEXT)), ''), 1, 10), '/', '-') || substr(NULLIF(trim(CAST(punch_time AS TEXT)), ''), 11)
        ELSE NULLIF(trim(CAST(punch_time AS TEXT)), '')
    END)
    END AS punch_time,
                CASE
                WHEN NULLIF(trim(CAST(entered_at AS TEXT)), '') IS NULL OR lower(NULLIF(trim(CAST(entered_at AS TEXT)), '')) IN ('null', 'none', 'n/a', 'na', 'nan', 'nat')
                    THEN NULL
                WHEN trim(NULLIF(trim(CAST(entered_at AS TEXT)), ''), '0123456789') = '' AND length(NULLIF(trim(CAST(entered_at AS TEXT)), '')) = 10
                    THEN strftime('%Y-%m-%dT%H:%M:%fZ', CAST(NULLIF(trim(CAST(entered_at AS TEXT)), '') AS REAL), 'unixepoch')
                WHEN trim(NULLIF(trim(CAST(entered_at AS TEXT)), ''), '0123456789') = '' AND length(NULLIF(trim(CAST(entered_at AS TEXT)), '')) = 13
                    THEN strftime('%Y-%m-%dT%H:%M:%fZ', CAST(NULLIF(trim(CAST(entered_at AS TEXT)), '') AS REAL) / 1000.0, 'unixepoch')
                WHEN trim(NULLIF(trim(CAST(entered_at AS TEXT)), ''), '0123456789') = '' AND length(NULLIF(trim(CAST(entered_at AS TEXT)), '')) = 16
            THEN strftime('%Y-%m-%dT%H:%M:%fZ', CAST(NULLIF(trim(CAST(entered_at AS TEXT)), '') AS REAL) / 1000000.0, 'unixepoch')
        WHEN trim(NULLIF(trim(CAST(entered_at AS TEXT)), ''), '0123456789') = '' AND length(NULLIF(trim(CAST(entered_at AS TEXT)), '')) = 19
            THEN strftime('%Y-%m-%dT%H:%M:%fZ', CAST(NULLIF(trim(CAST(entered_at AS TEXT)), '') AS REAL) / 1000000000.0, 'unixepoch')
        WHEN trim(NULLIF(trim(CAST(entered_at AS TEXT)), ''), '0123456789') = '' AND length(NULLIF(trim(CAST(entered_at AS TEXT)), '')) = 14
            THEN strftime('%Y-%m-%dT%H:%M:%fZ',
                substr(NULLIF(trim(CAST(entered_at AS TEXT)), ''),1,4)||'-'||substr(NULLIF(trim(CAST(entered_at AS TEXT)), ''),5,2)||'-'||substr(NULLIF(trim(CAST(entered_at AS TEXT)), ''),7,2)||' '||
                substr(NULLIF(trim(CAST(entered_at AS TEXT)), ''),9,2)||':'||substr(NULLIF(trim(CAST(entered_at AS TEXT)), ''),11,2)||':'||substr(NULLIF(trim(CAST(entered_at AS TEXT)), ''),13,2))
        WHEN trim(NULLIF(trim(CAST(entered_at AS TEXT)), ''), '0123456789') = '' AND length(NULLIF(trim(CAST(entered_at AS TEXT)), '')) = 17
            THEN strftime('%Y-%m-%dT%H:%M:%fZ',
                substr(NULLIF(trim(CAST(entered_at AS TEXT)), ''),1,4)||'-'||substr(NULLIF(trim(CAST(entered_at AS TEXT)), ''),5,2)||'-'||substr(NULLIF(trim(CAST(entered_at AS TEXT)), ''),7,2)||' '||
                substr(NULLIF(trim(CAST(entered_at AS TEXT)), ''),9,2)||':'||substr(NULLIF(trim(CAST(entered_at AS TEXT)), ''),11,2)||':'||substr(NULLIF(trim(CAST(entered_at AS TEXT)), ''),13,2)||'.'||substr(NULLIF(trim(CAST(entered_at AS TEXT)), ''),15,3))
        WHEN substr(NULLIF(trim(CAST(entered_at AS TEXT)), ''), 3, 1) = '/'
             AND substr(NULLIF(trim(CAST(entered_at AS TEXT)), ''), 6, 1) = '/'
             AND upper(substr(NULLIF(trim(CAST(entered_at AS TEXT)), ''), -2)) IN ('AM', 'PM')
            THEN strftime('%Y-%m-%dT%H:%M:%fZ',
                substr(NULLIF(trim(CAST(entered_at AS TEXT)), ''), 7, 4)||'-'||
                substr(NULLIF(trim(CAST(entered_at AS TEXT)), ''), 1, 2)||'-'||
                substr(NULLIF(trim(CAST(entered_at AS TEXT)), ''), 4, 2)||' '||
                printf('%02d', CASE
                    WHEN upper(substr(NULLIF(trim(CAST(entered_at AS TEXT)), ''), -2)) = 'AM'
                         AND CAST(substr(NULLIF(trim(CAST(entered_at AS TEXT)), ''), 12, 2) AS INTEGER) = 12 THEN 0
                    WHEN upper(substr(NULLIF(trim(CAST(entered_at AS TEXT)), ''), -2)) = 'PM'
                         AND CAST(substr(NULLIF(trim(CAST(entered_at AS TEXT)), ''), 12, 2) AS INTEGER) < 12
                        THEN CAST(substr(NULLIF(trim(CAST(entered_at AS TEXT)), ''), 12, 2) AS INTEGER) + 12
                    ELSE CAST(substr(NULLIF(trim(CAST(entered_at AS TEXT)), ''), 12, 2) AS INTEGER)
                END)||':'||substr(NULLIF(trim(CAST(entered_at AS TEXT)), ''), 15, 2)||':00')
        ELSE strftime('%Y-%m-%dT%H:%M:%fZ', CASE
        WHEN upper(NULLIF(trim(CAST(entered_at AS TEXT)), '')) LIKE '%Z' THEN substr(NULLIF(trim(CAST(entered_at AS TEXT)), ''), 1, length(NULLIF(trim(CAST(entered_at AS TEXT)), '')) - 1) || '+00:00'
        WHEN NULLIF(trim(CAST(entered_at AS TEXT)), '') GLOB '*[+-][0-9][0-9][0-9][0-9]'
             THEN substr(NULLIF(trim(CAST(entered_at AS TEXT)), ''), 1, length(NULLIF(trim(CAST(entered_at AS TEXT)), '')) - 2) || ':' || substr(NULLIF(trim(CAST(entered_at AS TEXT)), ''), -2)
        WHEN NULLIF(trim(CAST(entered_at AS TEXT)), '') GLOB '*[+-][0-9][0-9]'
             THEN NULLIF(trim(CAST(entered_at AS TEXT)), '') || ':00'
        WHEN substr(NULLIF(trim(CAST(entered_at AS TEXT)), ''), 1, 10) GLOB '????/??/??'
             THEN replace(substr(NULLIF(trim(CAST(entered_at AS TEXT)), ''), 1, 10), '/', '-') || substr(NULLIF(trim(CAST(entered_at AS TEXT)), ''), 11)
        ELSE NULLIF(trim(CAST(entered_at AS TEXT)), '')
    END)
    END AS entered_at
    FROM cleaned_rows
),
canonicalized AS (
    SELECT
        edit_id,
        employee_id,
        action_raw,
        CASE action_norm
        WHEN 'ADD' THEN 'ADD' WHEN 'ADDED' THEN 'ADD'
        WHEN 'INSERT' THEN 'ADD' WHEN 'INSERTED' THEN 'ADD'
        WHEN 'CREATE' THEN 'ADD' WHEN 'CREATED' THEN 'ADD'
        WHEN 'NEW' THEN 'ADD' WHEN 'ADD PUNCH' THEN 'ADD'
        WHEN 'MANUAL ADD' THEN 'ADD'
        WHEN 'DELETE' THEN 'DELETE' WHEN 'DELETED' THEN 'DELETE'
        WHEN 'REMOVE' THEN 'DELETE' WHEN 'REMOVED' THEN 'DELETE'
        WHEN 'ERASE' THEN 'DELETE' WHEN 'ERASED' THEN 'DELETE'
        WHEN 'DELETE PUNCH' THEN 'DELETE' WHEN 'REMOVE PUNCH' THEN 'DELETE'
        WHEN 'MANUAL DELETE' THEN 'DELETE'
        ELSE NULL
    END AS action,
        direction_raw,
        CASE direction_norm
        WHEN 'IN' THEN 'IN'
        WHEN 'CLOCK IN' THEN 'IN' WHEN 'CLOCKIN' THEN 'IN'
        WHEN 'PUNCH IN' THEN 'IN' WHEN 'PUNCHIN' THEN 'IN'
        WHEN 'CHECK IN' THEN 'IN' WHEN 'CHECKIN' THEN 'IN'
        WHEN 'TIME IN' THEN 'IN' WHEN 'TIMEIN' THEN 'IN'
        WHEN 'SIGN IN' THEN 'IN' WHEN 'SIGNIN' THEN 'IN'
        WHEN 'START SHIFT' THEN 'IN' WHEN 'SHIFT START' THEN 'IN'
        WHEN 'ON DUTY' THEN 'IN'
        WHEN 'OUT' THEN 'OUT'
        WHEN 'CLOCK OUT' THEN 'OUT' WHEN 'CLOCKOUT' THEN 'OUT'
        WHEN 'PUNCH OUT' THEN 'OUT' WHEN 'PUNCHOUT' THEN 'OUT'
        WHEN 'CHECK OUT' THEN 'OUT' WHEN 'CHECKOUT' THEN 'OUT'
        WHEN 'TIME OUT' THEN 'OUT' WHEN 'TIMEOUT' THEN 'OUT'
        WHEN 'SIGN OUT' THEN 'OUT' WHEN 'SIGNOUT' THEN 'OUT'
        WHEN 'END SHIFT' THEN 'OUT' WHEN 'SHIFT END' THEN 'OUT'
        WHEN 'OFF DUTY' THEN 'OUT'
        WHEN 'MEAL' THEN 'MEAL'
        WHEN 'LUNCH' THEN 'MEAL' WHEN 'LUNCH BREAK' THEN 'MEAL'
        WHEN 'MEAL BREAK' THEN 'MEAL' WHEN 'MEAL PERIOD' THEN 'MEAL'
        WHEN 'MEAL TIME' THEN 'MEAL' WHEN 'DINNER BREAK' THEN 'MEAL'
        WHEN 'BREAK FOR LUNCH' THEN 'MEAL'
        WHEN 'START MEAL' THEN 'MEAL' WHEN 'END MEAL' THEN 'MEAL'
        WHEN 'START LUNCH' THEN 'MEAL' WHEN 'END LUNCH' THEN 'MEAL'
        WHEN 'BREAK' THEN 'BREAK'
        WHEN 'REST BREAK' THEN 'BREAK' WHEN 'SHORT BREAK' THEN 'BREAK'
        WHEN 'COFFEE BREAK' THEN 'BREAK' WHEN 'TEA BREAK' THEN 'BREAK'
        WHEN 'SMOKE BREAK' THEN 'BREAK' WHEN 'PERSONAL BREAK' THEN 'BREAK'
        WHEN 'START BREAK' THEN 'BREAK' WHEN 'END BREAK' THEN 'BREAK'
        WHEN 'BREAK START' THEN 'BREAK' WHEN 'BREAK END' THEN 'BREAK'
        ELSE NULL
    END AS direction,
        punch_time_raw,
        punch_time,
        entered_at_raw,
        entered_at,
        _batch_id,
        _loaded_at_raw,
        _loaded_at
    FROM normalized_inputs
),
deduplicated AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY edit_id
            ORDER BY _loaded_at DESC, _batch_id DESC,
                     json_array(employee_id, action_raw, direction_raw,
                                punch_time_raw, entered_at_raw) DESC
        ) AS _rn
    FROM canonicalized
    WHERE edit_id IS NOT NULL AND edit_id <> ''
)
SELECT
    edit_id,
    employee_id,
    action_raw,
    action,
    direction_raw,
    direction,
    punch_time_raw,
    punch_time,
    entered_at_raw,
    entered_at,
    _batch_id,
    _loaded_at_raw,
    _loaded_at
FROM deduplicated
WHERE _rn = 1;

-- task: staff_history
-- staff is a latest-only full snapshot: scan the complete snapshot each run and merge
-- by the agreed employee-version identity. rate_from remains a DATE, not a timestamp.
-- _loaded_at is observation metadata and is not part of the unique key.

WITH source_rows AS (
    SELECT
        employee_id,
        badge,
        pay_type,
        hourly_rate,
        rate_from,
        _loaded_at AS _loaded_at_raw,
        _loaded_at
    FROM staff
),
cleaned_rows AS (
    SELECT
        CASE WHEN lower(trim(CAST(employee_id AS TEXT), ' '||char(9)||char(10)||char(13))) IN
            ('', 'null', 'none', 'nil', 'n/a', 'na', 'nan', 'nat', '(null)', '<null>', 'undefined', '#n/a', 'missing', '-', '--', '?', char(92)||'n')
            THEN NULL ELSE trim(CAST(employee_id AS TEXT), ' '||char(9)||char(10)||char(13)) END AS employee_id,
        CASE WHEN lower(trim(CAST(badge AS TEXT), ' '||char(9)||char(10)||char(13))) IN
            ('', 'null', 'none', 'nil', 'n/a', 'na', 'nan', 'nat', '(null)', '<null>', 'undefined', '#n/a', 'missing', '-', '--', '?', char(92)||'n')
            THEN NULL ELSE trim(CAST(badge AS TEXT), ' '||char(9)||char(10)||char(13)) END AS badge,
        CASE WHEN lower(trim(CAST(pay_type AS TEXT), ' '||char(9)||char(10)||char(13))) IN
            ('', 'null', 'none', 'nil', 'n/a', 'na', 'nan', 'nat', '(null)', '<null>', 'undefined', '#n/a', 'missing', '-', '--', '?', char(92)||'n')
            THEN NULL ELSE trim(CAST(pay_type AS TEXT), ' '||char(9)||char(10)||char(13)) END AS pay_type,
        pay_type AS pay_type_raw,
        CASE WHEN lower(trim(CAST(hourly_rate AS TEXT), ' '||char(9)||char(10)||char(13))) IN
            ('', 'null', 'none', 'nil', 'n/a', 'na', 'nan', 'nat', '(null)', '<null>', 'undefined', '#n/a', 'missing', '-', '--', '?', char(92)||'n')
            THEN NULL ELSE trim(CAST(hourly_rate AS TEXT), ' '||char(9)||char(10)||char(13)) END AS hourly_rate,
        CASE WHEN lower(trim(CAST(rate_from AS TEXT), ' '||char(9)||char(10)||char(13))) IN
            ('', 'null', 'none', 'nil', 'n/a', 'na', 'nan', 'nat', '(null)', '<null>', 'undefined', '#n/a', 'missing', '-', '--', '?', char(92)||'n')
            THEN NULL ELSE trim(CAST(rate_from AS TEXT), ' '||char(9)||char(10)||char(13)) END AS rate_from,
        _loaded_at_raw,
        CASE WHEN lower(trim(CAST(_loaded_at AS TEXT), ' '||char(9)||char(10)||char(13))) IN
            ('', 'null', 'none', 'nil', 'n/a', 'na', 'nan', 'nat', '(null)', '<null>', 'undefined', '#n/a', 'missing', '-', '--', '?', char(92)||'n')
            THEN NULL ELSE trim(CAST(_loaded_at AS TEXT), ' '||char(9)||char(10)||char(13)) END AS _loaded_at
    FROM source_rows
),
normalized_inputs AS (
    SELECT
        employee_id,
        badge,
        pay_type,
        pay_type_raw,
        hourly_rate,
        rate_from,
        _loaded_at_raw,
        CASE
        WHEN NULLIF(trim(CAST(_loaded_at AS TEXT)), '') IS NULL OR lower(NULLIF(trim(CAST(_loaded_at AS TEXT)), '')) IN ('null', 'none', 'n/a', 'na', 'nan', 'nat')
            THEN NULL
        WHEN trim(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), '0123456789') = '' AND length(NULLIF(trim(CAST(_loaded_at AS TEXT)), '')) = 10
            THEN strftime('%Y-%m-%dT%H:%M:%fZ', CAST(NULLIF(trim(CAST(_loaded_at AS TEXT)), '') AS REAL), 'unixepoch')
        WHEN trim(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), '0123456789') = '' AND length(NULLIF(trim(CAST(_loaded_at AS TEXT)), '')) = 13
            THEN strftime('%Y-%m-%dT%H:%M:%fZ', CAST(NULLIF(trim(CAST(_loaded_at AS TEXT)), '') AS REAL) / 1000.0, 'unixepoch')
        WHEN trim(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), '0123456789') = '' AND length(NULLIF(trim(CAST(_loaded_at AS TEXT)), '')) = 16
            THEN strftime('%Y-%m-%dT%H:%M:%fZ', CAST(NULLIF(trim(CAST(_loaded_at AS TEXT)), '') AS REAL) / 1000000.0, 'unixepoch')
        WHEN trim(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), '0123456789') = '' AND length(NULLIF(trim(CAST(_loaded_at AS TEXT)), '')) = 19
            THEN strftime('%Y-%m-%dT%H:%M:%fZ', CAST(NULLIF(trim(CAST(_loaded_at AS TEXT)), '') AS REAL) / 1000000000.0, 'unixepoch')
        WHEN trim(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), '0123456789') = '' AND length(NULLIF(trim(CAST(_loaded_at AS TEXT)), '')) = 14
            THEN strftime('%Y-%m-%dT%H:%M:%fZ',
                substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''),1,4)||'-'||substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''),5,2)||'-'||substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''),7,2)||' '||
                substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''),9,2)||':'||substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''),11,2)||':'||substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''),13,2))
        WHEN trim(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), '0123456789') = '' AND length(NULLIF(trim(CAST(_loaded_at AS TEXT)), '')) = 17
            THEN strftime('%Y-%m-%dT%H:%M:%fZ',
                substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''),1,4)||'-'||substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''),5,2)||'-'||substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''),7,2)||' '||
                substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''),9,2)||':'||substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''),11,2)||':'||substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''),13,2)||'.'||substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''),15,3))
        ELSE strftime('%Y-%m-%dT%H:%M:%fZ', CASE
        WHEN upper(NULLIF(trim(CAST(_loaded_at AS TEXT)), '')) LIKE '%Z' THEN substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), 1, length(NULLIF(trim(CAST(_loaded_at AS TEXT)), '')) - 1) || '+00:00'
        WHEN NULLIF(trim(CAST(_loaded_at AS TEXT)), '') GLOB '*[+-][0-9][0-9][0-9][0-9]'
             THEN substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), 1, length(NULLIF(trim(CAST(_loaded_at AS TEXT)), '')) - 2) || ':' || substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), -2)
        WHEN NULLIF(trim(CAST(_loaded_at AS TEXT)), '') GLOB '*[+-][0-9][0-9]'
             THEN NULLIF(trim(CAST(_loaded_at AS TEXT)), '') || ':00'
        WHEN substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), 1, 10) GLOB '????/??/??'
             THEN replace(substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), 1, 10), '/', '-') || substr(NULLIF(trim(CAST(_loaded_at AS TEXT)), ''), 11)
        ELSE NULLIF(trim(CAST(_loaded_at AS TEXT)), '')
    END)
    END AS _loaded_at
    FROM cleaned_rows
),
deduplicated AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY employee_id, rate_from, badge
            ORDER BY _loaded_at DESC,
                     json_array(pay_type_raw, hourly_rate, _loaded_at_raw) DESC
        ) AS _rn
    FROM normalized_inputs
    WHERE employee_id IS NOT NULL AND employee_id <> ''
)
SELECT
    employee_id,
    badge,
    CASE upper(trim(pay_type))
        WHEN 'HOURLY' THEN 'HOURLY'
        WHEN 'HOUR' THEN 'HOURLY'
        WHEN 'HOUR RATE' THEN 'HOURLY'
        WHEN 'HOURLY PAID' THEN 'HOURLY'
        WHEN 'PAID HOURLY' THEN 'HOURLY'
        WHEN 'PER HOUR' THEN 'HOURLY'
        WHEN 'SALARIED' THEN 'SALARIED'
        WHEN 'SALARY' THEN 'SALARIED'
        WHEN 'ANNUAL SALARY' THEN 'SALARIED'
        WHEN 'FIXED SALARY' THEN 'SALARIED'
        WHEN 'PAID SALARY' THEN 'SALARIED'
        WHEN 'MONTHLY SALARY' THEN 'SALARIED'
        ELSE NULL
    END AS pay_type,
    pay_type_raw,
    hourly_rate,
    rate_from,
    _loaded_at_raw,
    _loaded_at
FROM deduplicated
WHERE _rn = 1;

-- task: resolved_punches
WITH badge_owners AS (
    SELECT badge, COUNT(DISTINCT employee_id) AS owner_count
    FROM staff_history
    WHERE badge IS NOT NULL AND employee_id IS NOT NULL
    GROUP BY badge
),
cand AS (
    SELECT
        p.punch_id, p.clock_id, p.badge, p.direction, p.punched_at, p._loaded_at,
        s.employee_id,
        ROW_NUMBER() OVER (
            PARTITION BY p.punch_id
            ORDER BY
                CASE WHEN s._loaded_at <= p.punched_at THEN 0 ELSE 1 END,
                CASE WHEN s._loaded_at <= p.punched_at THEN s._loaded_at END DESC,
                CASE WHEN s._loaded_at > p.punched_at THEN s._loaded_at END ASC,
                s.rate_from DESC, s.employee_id
        ) AS owner_rank
    FROM punches_history p
    JOIN badge_owners b ON b.badge = p.badge
    JOIN staff_history s
      ON s.badge = p.badge
     AND (s._loaded_at <= p.punched_at OR b.owner_count = 1)
    WHERE p.punched_at >= '2026-11-13'      -- lọc cửa sổ sớm
      AND p.punched_at <  '2026-12-14'
      AND s.employee_id IS NOT NULL
)
SELECT punch_id, clock_id, badge, employee_id, direction, punched_at, _loaded_at
FROM cand WHERE owner_rank = 1;

-- task: punch_events
WITH ranked_physical AS (
    SELECT *, ROW_NUMBER() OVER (
        PARTITION BY employee_id, direction, punched_at ORDER BY punch_id) AS duplicate_rank
    FROM resolved_punches
    WHERE direction IN ('IN','OUT')
),
ranked_delete AS (
    SELECT employee_id, direction, punch_time, edit_id,
           ROW_NUMBER() OVER (
               PARTITION BY employee_id, direction, punch_time
               ORDER BY entered_at, edit_id) AS duplicate_rank
    FROM timecard_edits_history
    WHERE action = 'DELETE' AND direction IN ('IN','OUT') AND punch_time IS NOT NULL
      AND punch_time >= '2026-11-13' AND punch_time < '2026-12-14'
),
remaining AS (
    SELECT p.*
    FROM resolved_punches p
    LEFT JOIN ranked_physical rp ON rp.punch_id = p.punch_id
    LEFT JOIN ranked_delete d
      ON d.employee_id = rp.employee_id AND d.direction = rp.direction
     AND d.punch_time = rp.punched_at AND d.duplicate_rank = rp.duplicate_rank
    WHERE rp.punch_id IS NULL OR d.edit_id IS NULL
),
dedup AS (
    SELECT * FROM (
        SELECT *, ROW_NUMBER() OVER (
            PARTITION BY employee_id, clock_id, badge, direction, punched_at
            ORDER BY punch_id) AS event_rank
        FROM remaining
        WHERE direction IN ('IN','OUT','MEAL','BREAK')
    ) WHERE event_rank = 1
)
SELECT employee_id, punch_id AS event_id, direction, punched_at AS event_at, 0 AS event_source
FROM dedup
UNION ALL
SELECT employee_id, edit_id, direction, punch_time, 1
FROM timecard_edits_history
WHERE action = 'ADD' AND direction IN ('IN','OUT')
  AND employee_id IS NOT NULL AND punch_time IS NOT NULL
  AND punch_time >= '2026-11-13' AND punch_time < '2026-12-14';

-- task: shift_events
WITH ordered AS (
    SELECT *,
        CAST(strftime('%s', event_at) AS INTEGER) * 1000
            + CAST(substr(event_at, 21, 3) AS INTEGER) AS event_ms,
        ROW_NUMBER() OVER (
            PARTITION BY employee_id
            ORDER BY event_at,
                CASE WHEN direction='IN' THEN 1 WHEN direction IN ('OUT','MEAL') THEN 2 ELSE 3 END,
                event_source, event_id) AS event_order
    FROM punch_events
),
prior AS (
    SELECT *,
        COALESCE(SUM(CASE WHEN direction='IN' THEN 1 ELSE 0 END) OVER (
            PARTITION BY employee_id ORDER BY event_order
            ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING), 0) AS prior_in_count,
        MAX(CASE WHEN direction IN ('OUT','MEAL') THEN event_ms END) OVER (
            PARTITION BY employee_id ORDER BY event_order
            ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING) AS prior_close_ms
    FROM ordered
),
flags AS (
    SELECT *, CASE WHEN direction='IN' AND (prior_in_count = 0
              OR (prior_close_ms IS NOT NULL AND event_ms - prior_close_ms > 10800000))
              THEN 1 ELSE 0 END AS starts_new_shift
    FROM prior
),
shifted AS (
    SELECT *, SUM(starts_new_shift) OVER (
        PARTITION BY employee_id ORDER BY event_order
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS shift_id
    FROM flags
),
counts AS (
    SELECT *,
        MAX(CASE WHEN starts_new_shift=1 THEN event_ms END) OVER (
            PARTITION BY employee_id, shift_id) AS shift_start_event_ms,
        SUM(CASE WHEN direction='IN' THEN 1 ELSE 0 END) OVER (
            PARTITION BY employee_id, shift_id ORDER BY event_order
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS in_count,
        SUM(CASE WHEN direction IN ('OUT','MEAL') THEN 1 ELSE 0 END) OVER (
            PARTITION BY employee_id, shift_id ORDER BY event_order
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS close_count
    FROM shifted
),
bal AS (
    SELECT *, MAX(MAX(close_count - in_count, 0)) OVER (
        PARTITION BY employee_id, shift_id ORDER BY event_order
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS orphan_close_count
    FROM counts
),
mp AS (
    SELECT *, close_count - orphan_close_count AS matched_close_count
    FROM bal
)
SELECT employee_id, event_id, direction, event_at, event_ms, starts_new_shift,
       shift_id, shift_start_event_ms, in_count, matched_close_count,
       LAG(matched_close_count, 1, 0) OVER (
           PARTITION BY employee_id, shift_id ORDER BY event_order) AS prior_matched_close_count,
       MAX(matched_close_count) OVER (
           PARTITION BY employee_id, shift_id) AS total_matched_closes
FROM mp;

-- task: timecards
WITH paired_closes AS (
    SELECT employee_id, shift_id, matched_close_count AS in_number, event_ms AS close_ms
    FROM shift_events
    WHERE direction IN ('OUT','MEAL')
      AND matched_close_count > prior_matched_close_count
),
paired_intervals AS (
    SELECT i.employee_id, i.shift_start_event_ms AS shift_start_ms,
           c.close_ms - i.event_ms AS paid_ms
    FROM shift_events i
    JOIN paired_closes c
      ON c.employee_id = i.employee_id AND c.shift_id = i.shift_id
     AND c.in_number = i.in_count
    WHERE i.direction = 'IN' AND i.shift_start_event_ms IS NOT NULL
      AND c.close_ms >= i.event_ms AND c.close_ms - i.event_ms > 0
),
shift_start_weeks AS (
    SELECT DISTINCT employee_id,
        date(substr(event_at,1,10), '-' || strftime('%w', substr(event_at,1,10)) || ' days') AS week_start
    FROM shift_events WHERE starts_new_shift = 1
),
-- paid_hours_by_week giữ nguyên
unpaired_events AS (
    SELECT employee_id, event_at FROM shift_events
    WHERE direction='IN' AND in_count > total_matched_closes
    UNION ALL
    SELECT employee_id, event_at FROM shift_events
    WHERE direction='OUT' AND matched_close_count = prior_matched_close_count
),
-- unpaired_by_week, weekly_keys, weekly_totals, ranked_staff_rates,
-- hourly_timecards, final_timecards và SELECT

paid_hours_by_week AS (
    SELECT
        employee_id,
        date(
            date(CAST(shift_start_ms / 1000 AS INTEGER), 'unixepoch'),
            '-' || strftime(
                '%w',
                date(CAST(shift_start_ms / 1000 AS INTEGER), 'unixepoch')
            ) || ' days'
        ) AS week_start,
        SUM(paid_ms) AS paid_ms,
        COUNT(DISTINCT date(CAST(shift_start_ms / 1000 AS INTEGER), 'unixepoch'))
            AS days_worked
    FROM paired_intervals
    GROUP BY employee_id, week_start
),

unpaired_by_week AS (
    SELECT
        employee_id,
        date(
            substr(event_at, 1, 10),
            '-' || strftime('%w', substr(event_at, 1, 10)) || ' days'
        ) AS week_start,
        COUNT(*) AS unpaired_punches
    FROM unpaired_events
    GROUP BY employee_id, week_start
),

weekly_keys AS (
    SELECT employee_id, week_start
    FROM shift_start_weeks

    UNION

    SELECT employee_id, week_start
    FROM unpaired_by_week
),

weekly_totals AS (
    SELECT
        k.employee_id,
        k.week_start,
        COALESCE(p.paid_ms, 0) AS paid_ms,
        COALESCE(p.days_worked, 0) AS days_worked,
        COALESCE(u.unpaired_punches, 0) AS unpaired_punches
    FROM weekly_keys AS k
    LEFT JOIN paid_hours_by_week AS p
      ON p.employee_id = k.employee_id
     AND p.week_start = k.week_start
    LEFT JOIN unpaired_by_week AS u
      ON u.employee_id = k.employee_id
     AND u.week_start = k.week_start
),

ranked_staff_rates AS (
    SELECT
        w.employee_id,
        w.week_start,
        w.paid_ms,
        w.days_worked,
        w.unpaired_punches,
        s.pay_type,
        s.hourly_rate,
        ROW_NUMBER() OVER (
            PARTITION BY w.employee_id, w.week_start
            ORDER BY s.rate_from DESC, s._loaded_at DESC, s.badge DESC
        ) AS rate_rank
    FROM weekly_totals AS w
    JOIN staff_history AS s
      ON s.employee_id = w.employee_id
     AND s.rate_from <= w.week_start
),

hourly_timecards AS (
    SELECT
        employee_id,
        week_start,
        days_worked,
        ROUND(paid_ms / 3600000.0, 2) AS hours_worked,
        unpaired_punches,
        CAST(hourly_rate AS REAL) AS hourly_rate
    FROM ranked_staff_rates
    WHERE rate_rank = 1
      AND pay_type = 'HOURLY'
),

final_timecards AS (
    SELECT
        employee_id,
        week_start,
        days_worked,
        hours_worked,
        ROUND(
            CASE WHEN hours_worked > 40.00
                 THEN hours_worked - 40.00
                 ELSE 0.00
            END,
            2
        ) AS overtime_hours,
        unpaired_punches,
        hourly_rate
    FROM hourly_timecards
)

SELECT
    employee_id,
    week_start,
    days_worked,
    hours_worked,
    overtime_hours,
    unpaired_punches,
    hourly_rate
FROM final_timecards
WHERE week_start BETWEEN '2026-11-15' AND '2026-12-06'
ORDER BY week_start, employee_id;
