/* dag.yml
dag: the_timecard
schedule: nightly
tasks:
  punches_history:
    materialized: incremental
    depends_on: [punches]
  timecard_edits_history:
    materialized: incremental
    depends_on: [timecard_edits]
  staff_history:
    materialized: incremental
    depends_on: [staff]
  timecards:
    materialized: table
    depends_on: [punches_history, timecard_edits_history, staff_history]
*/
 
-- task: punches_history
SELECT * FROM punches
{% if is_incremental() %}
EXCEPT SELECT * FROM {{ this }}
{% endif %}
;
 
-- task: timecard_edits_history
SELECT * FROM timecard_edits
{% if is_incremental() %}
EXCEPT SELECT * FROM {{ this }}
{% endif %}
;
 
-- task: staff_history
SELECT * FROM staff
{% if is_incremental() %}
EXCEPT SELECT * FROM {{ this }}
{% endif %}
;
 
-- task: timecards
WITH staff_raw_normalized AS (
  -- Prepare raw staff fields and safely parse the hourly rate and load timestamp.
  SELECT upper(trim(employee_id)) AS e0,
         trim(CAST(badge AS TEXT)) AS b0,
         lower(trim(pay_type)) AS pt,
         CAST(nullif(replace(replace(replace(trim(hourly_rate),'$',''),',',''),' ',''),'') AS REAL) AS rate,
         trim(rate_from) AS rf0,
         coalesce(datetime(trim(_loaded_at)), datetime(substr(trim(_loaded_at),1,19))) AS la
  FROM staff_history
),
staff_records_cleaned AS (
  -- Standardize employee IDs, badges, pay types, rates, and rate-effective dates.
  SELECT DISTINCT
    CASE WHEN e0 NOT GLOB '*[^0-9]*' AND e0 <> '' THEN 'E' || printf('%06d', CAST(e0 AS INTEGER)) ELSE e0 END AS emp,
    nullif(ltrim(CASE WHEN b0 LIKE '%.0' THEN substr(b0,1,length(b0)-2) ELSE b0 END, 'ABCDEFGHIJKLMNOPQRSTUVWXYZ-_#: 0'), '') AS b,
    pt, rate,
    CASE WHEN rf0 GLOB '[0-9]*/[0-9]*/[0-9][0-9][0-9][0-9]*' THEN
      printf('%04d-%02d-%02d',
        CAST(substr(substr(rf0, instr(rf0,'/')+1), instr(substr(rf0, instr(rf0,'/')+1),'/')+1, 4) AS INTEGER),
        CAST(substr(rf0,1,instr(rf0,'/')-1) AS INTEGER),
        CAST(substr(substr(rf0, instr(rf0,'/')+1), 1, instr(substr(rf0, instr(rf0,'/')+1),'/')-1) AS INTEGER))
    ELSE date(substr(rf0,1,10)) END AS rf,
    la
  FROM staff_raw_normalized
  WHERE e0 IS NOT NULL AND e0 <> ''
),
badge_employee_first_seen AS (
  -- Find the first observed load time for each badge-to-employee relationship.
  SELECT b, emp, min(la) AS first_la FROM staff_records_cleaned WHERE b IS NOT NULL GROUP BY b, emp
),
badge_assignment_candidates AS (
  -- Collect badge assignment observations with their first-seen timestamps.
  SELECT DISTINCT staff_records_cleaned.b, staff_records_cleaned.la, staff_records_cleaned.emp, badge_employee_first_seen.first_la FROM staff_records_cleaned JOIN badge_employee_first_seen ON badge_employee_first_seen.b = staff_records_cleaned.b AND badge_employee_first_seen.emp = staff_records_cleaned.emp
),
resolved_badge_assignments AS (
  -- Resolve overlapping badge assignments at each load timestamp to one employee.
  SELECT b, la, emp FROM (
    SELECT *, row_number() OVER (PARTITION BY b, la ORDER BY first_la DESC, emp DESC) AS r FROM badge_assignment_candidates
  ) WHERE r = 1
),
badge_assignment_periods AS (
  -- Build each badge's assignment timeline, including the next assignment boundary.
  SELECT b, emp, la,
         lead(la) OVER (PARTITION BY b ORDER BY la) AS nla,
         row_number() OVER (PARTITION BY b ORDER BY la) AS k
  FROM resolved_badge_assignments
),
punch_raw_fields AS (
  -- Extract and trim the raw badge, punch direction, and punch timestamp.
  SELECT trim(CAST(badge AS TEXT)) AS b0,
         upper(trim(direction)) AS d0,
         trim(CAST(punched_at AS TEXT)) AS a
  FROM punches_history
),
punch_date_parts AS (
  -- Split slash-formatted punch dates into month and remaining date text.
  SELECT b0, d0, a,
    CASE WHEN a GLOB '[0-9]*/[0-9]*/[0-9]*' THEN substr(a,1,instr(a,'/')-1) END AS mm,
    CASE WHEN a GLOB '[0-9]*/[0-9]*/[0-9]*' THEN substr(a,instr(a,'/')+1) END AS r1
  FROM punch_raw_fields
),
punch_day_parts AS (
  -- Separate the day and year portions of slash-formatted dates.
  SELECT *, substr(r1,1,instr(r1,'/')-1) AS dd, substr(r1,instr(r1,'/')+1) AS r2 FROM punch_date_parts
),
punch_year_time_parts AS (
  -- Extract the year and time portion from the punch date string.
  SELECT *, substr(r2,1,4) AS yy, trim(substr(r2,5)) AS tm FROM punch_day_parts
),
punch_time_components AS (
  -- Parse hour, minute, and second components from the time text.
  SELECT b0, d0, a, mm, dd, yy, tm,
    CAST(substr(tm,1,instr(tm,':')-1) AS INTEGER) AS hh,
    substr(tm,instr(tm,':')+1,2) AS mi,
    CASE WHEN substr(tm,instr(tm,':')+3,1) = ':' THEN substr(tm,instr(tm,':')+4,2) ELSE '00' END AS ss
  FROM punch_year_time_parts
),
punches_normalized AS (
  -- Normalize badge IDs and punch directions, and convert supported timestamp formats to datetimes.
  SELECT DISTINCT
    nullif(ltrim(CASE WHEN b0 LIKE '%.0' THEN substr(b0,1,length(b0)-2) ELSE b0 END, 'ABCDEFGHIJKLMNOPQRSTUVWXYZ-_#: 0'), '') AS b,
    CASE substr(d0,1,1) WHEN 'I' THEN 'IN' WHEN 'O' THEN 'OUT' WHEN 'M' THEN 'MEAL' WHEN 'B' THEN 'BREAK' WHEN 'R' THEN 'BREAK' END AS dir,
    CASE
      WHEN mm IS NOT NULL THEN
        datetime(printf('%04d-%02d-%02d %02d:%s:%s', CAST(yy AS INTEGER), CAST(mm AS INTEGER), CAST(dd AS INTEGER),
          CASE WHEN upper(tm) LIKE '%PM' THEN (hh % 12) + 12 WHEN upper(tm) LIKE '%AM' THEN hh % 12 ELSE hh END, mi, ss))
      WHEN a <> '' AND a NOT GLOB '*[^0-9]*' THEN
        CASE WHEN length(a) >= 12 THEN datetime(CAST(a AS INTEGER) / 1000, 'unixepoch') ELSE datetime(CAST(a AS INTEGER), 'unixepoch') END
      ELSE coalesce(datetime(a), datetime(substr(a,1,19)), datetime(substr(a,1,16)))
    END AS ts
  FROM punch_time_components
),
punches_matched_to_employees AS (
  -- Match each normalized punch to the employee assigned to that badge at the punch time.
  SELECT badge_assignment_periods.emp, punches_normalized.dir, punches_normalized.ts
  FROM punches_normalized JOIN badge_assignment_periods ON badge_assignment_periods.b = punches_normalized.b
   AND (punches_normalized.ts >= badge_assignment_periods.la OR badge_assignment_periods.k = 1)
   AND (badge_assignment_periods.nla IS NULL OR punches_normalized.ts < badge_assignment_periods.nla)
  WHERE punches_normalized.ts IS NOT NULL AND punches_normalized.dir IS NOT NULL
),
edits_ranked_latest AS (
  -- Normalize raw edit fields and rank duplicate edit IDs by latest load time.
  SELECT upper(trim(employee_id)) AS e0,
    lower(trim(action)) AS act,
    upper(trim(direction)) AS d0,
    trim(punch_time) AS a,
    coalesce(datetime(trim(entered_at)), datetime(substr(trim(entered_at),1,19))) AS ea,
    row_number() OVER (PARTITION BY edit_id ORDER BY _loaded_at DESC) AS rn
  FROM timecard_edits_history
),
edits_normalized AS (
  -- Standardize employee IDs, edit actions, directions, timestamps, and entry times.
  SELECT
    CASE WHEN e0 NOT GLOB '*[^0-9]*' AND e0 <> '' THEN 'E' || printf('%06d', CAST(e0 AS INTEGER)) ELSE e0 END AS emp,
    CASE WHEN act LIKE 'add%' OR act LIKE 'ins%' THEN 'add' WHEN act LIKE 'del%' OR act LIKE 'rem%' THEN 'delete' END AS act,
    CASE substr(d0,1,1) WHEN 'I' THEN 'IN' WHEN 'O' THEN 'OUT' WHEN 'M' THEN 'MEAL' WHEN 'B' THEN 'BREAK' WHEN 'R' THEN 'BREAK' END AS dir,
    coalesce(datetime(a), datetime(substr(a,1,19)), datetime(substr(a,1,16))) AS ts,
    ea
  FROM edits_ranked_latest WHERE rn = 1
),
valid_edits AS (
  -- Keep only edits with recognized actions, directions, and valid timestamps.SELECT * FROM edits_normalized WHERE ts IS NOT NULL AND dir IS NOT NULL AND act IS NOT NULL),
latest_edit_per_minute AS (
  -- Choose the latest edit action for each employee, direction, and minute.
  SELECT emp, dir, m, act FROM (
    SELECT emp, dir, substr(ts,1,16) AS m, act,
           row_number() OVER (PARTITION BY emp, dir, substr(ts,1,16) ORDER BY ea DESC, act) AS r
    FROM valid_edits) WHERE r = 1
),
combined_punch_and_added_events AS (
  -- Combine badge-matched punches with manually added punch events.
  SELECT emp, dir, ts FROM punches_matched_to_employees
  UNION ALL
  SELECT emp, dir, ts FROM valid_edits WHERE act = 'add'
),
events_after_edit_resolution AS (
  -- Apply the latest edit decision and collapse same-minute events to one timestamp.
  SELECT a.emp, a.dir, min(a.ts) AS ts
  FROM combined_punch_and_added_events a
  LEFT JOIN latest_edit_per_minute l ON l.emp = a.emp AND l.dir = a.dir AND l.m = substr(a.ts,1,16)
  WHERE coalesce(l.act, 'add') = 'add'
  GROUP BY a.emp, a.dir, substr(a.ts,1,16)
),
events_with_previous_direction AS (
  -- Attach the previous event direction for each employee.
  SELECT *, lag(dir) OVER (PARTITION BY emp ORDER BY ts, dir) AS pdir FROM events_after_edit_resolution
),
meal_break_events_normalized AS (
  -- Remove break events and normalize consecutive meal markers into clock-in/clock-out events.
  SELECT emp, ts,
    CASE WHEN dir = 'MEAL' AND pdir = 'MEAL' THEN 'IN' WHEN dir = 'MEAL' THEN 'OUT' ELSE dir END AS d
  FROM events_with_previous_direction
  WHERE dir <> 'BREAK' AND NOT (dir = 'IN' AND coalesce(pdir,'') = 'BREAK')
),
events_with_neighbors AS (
  -- Attach previous and next event directions and the previous event timestamp.
  SELECT *, lag(d) OVER w AS pd, lag(ts) OVER w AS pts, lead(d) OVER w AS nd
  FROM meal_break_events_normalized WINDOW w AS (PARTITION BY emp ORDER BY ts, d)
),
matched_in_out_pairs AS (
  -- Pair each OUT event with its immediately preceding IN event.
  SELECT emp, pts AS in_ts, ts AS out_ts FROM events_with_neighbors WHERE d = 'OUT' AND pd = 'IN'
),
pairs_with_previous_clockout AS (
  -- Attach the previous paired shift's clock-out time.
  SELECT *, lag(out_ts) OVER (PARTITION BY emp ORDER BY in_ts) AS plo FROM matched_in_out_pairs
),
shift_start_flags AS (
  -- Flag a new shift when there is no prior shift or the gap exceeds three hours.
  SELECT *, CASE WHEN plo IS NULL OR unixepoch(in_ts) - unixepoch(plo) > 10800 THEN 1 ELSE 0 END AS nw FROM pairs_with_previous_clockout
),
pairs_with_shift_ids AS (
  -- Assign cumulative shift IDs within each employee.SELECT *, sum(nw) OVER (PARTITION BY emp ORDER BY in_ts ROWS UNBOUNDED PRECEDING) AS sid FROM shift_start_flags),
employee_shift_totals AS (
  -- Aggregate paired work intervals into shift dates and total worked seconds.
  SELECT emp, sid, date(min(in_ts)) AS sd,
         sum(unixepoch(out_ts) - unixepoch(in_ts)) AS secs
  FROM pairs_with_shift_ids GROUP BY emp, sid
),
shifts_with_week_start AS (
  -- Calculate the Sunday week-start date for each employee shift.
  SELECT emp, date(sd, '-' || strftime('%w', sd) || ' days') AS wk, sd, secs FROM employee_shift_totals
),
weekly_work_totals AS (
  -- Aggregate weekly worked days and total worked seconds per employee.
  SELECT emp, wk, count(DISTINCT CASE WHEN secs > 0 THEN sd END) AS days, sum(secs) AS secs
  FROM shifts_with_week_start GROUP BY emp, wk
),
weekly_unpaired_punch_counts AS (
  -- Count unmatched IN/OUT events by employee and week.
  SELECT emp, date(ts, '-' || strftime('%w', ts) || ' days') AS wk, count(*) AS n
  FROM events_with_neighbors
  WHERE (d = 'IN' AND coalesce(nd,'') <> 'OUT') OR (d = 'OUT' AND coalesce(pd,'') <> 'IN')
  GROUP BY 1, 2
),
employee_week_keys AS (
  -- Build the complete set of employee-week combinations found in work or unmatched events.
  SELECT emp, wk FROM weekly_work_totals UNION SELECT emp, wk FROM weekly_unpaired_punch_counts
),
target_reporting_weeks AS (
  -- Restrict employee-week combinations to the reporting date range.
  SELECT * FROM employee_week_keys WHERE wk BETWEEN '2026-11-15' AND '2026-12-06'
),
weekly_employee_pay_rates AS (
  -- Select the applicable pay rate for each employee and reporting week.
  SELECT target_reporting_weeks.emp, target_reporting_weeks.wk, staff_records_cleaned.pt, CASE WHEN staff_records_cleaned.rf <= target_reporting_weeks.wk THEN staff_records_cleaned.rate END AS rate,
         row_number() OVER (PARTITION BY target_reporting_weeks.emp, target_reporting_weeks.wk ORDER BY CASE WHEN staff_records_cleaned.rf <= target_reporting_weeks.wk THEN 0 ELSE 1 END,
              CASE WHEN staff_records_cleaned.rf <= target_reporting_weeks.wk THEN staff_records_cleaned.rf END DESC, staff_records_cleaned.rf ASC, staff_records_cleaned.la DESC) AS r
  FROM target_reporting_weeks JOIN staff_records_cleaned ON staff_records_cleaned.emp = target_reporting_weeks.emp
)
SELECT target_reporting_weeks.emp AS employee_id,
       target_reporting_weeks.wk AS week_start,
       CAST(coalesce(weekly_work_totals.days, 0) AS INTEGER) AS days_worked,
       round(coalesce(weekly_work_totals.secs, 0) / 36.0) / 100.0 AS hours_worked,
       round(max(coalesce(weekly_work_totals.secs, 0) - 144000, 0) / 36.0) / 100.0 AS overtime_hours,
       CAST(coalesce(weekly_unpaired_punch_counts.n, 0) AS INTEGER) AS unpaired_punches,
       round(weekly_employee_pay_rates.rate, 2) AS hourly_rate
FROM target_reporting_weeks
JOIN weekly_employee_pay_rates ON weekly_employee_pay_rates.emp = target_reporting_weeks.emp AND weekly_employee_pay_rates.wk = target_reporting_weeks.wk AND weekly_employee_pay_rates.r = 1
LEFT JOIN weekly_work_totals ON weekly_work_totals.emp = target_reporting_weeks.emp AND weekly_work_totals.wk = target_reporting_weeks.wk
LEFT JOIN weekly_unpaired_punch_counts ON weekly_unpaired_punch_counts.emp = target_reporting_weeks.emp AND weekly_unpaired_punch_counts.wk = target_reporting_weeks.wk
WHERE weekly_employee_pay_rates.pt LIKE 'h%'
 
