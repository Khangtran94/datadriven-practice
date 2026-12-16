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
 
-- Grok Postgres port of the original SQLite gold_submit.sql
-- Logic-preserving translation of GLOB, datetime/unixepoch, strftime, printf, instr, etc.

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
WITH sh0 AS (
  SELECT upper(trim(employee_id)) AS e0,
         trim(CAST(badge AS TEXT)) AS b0,
         lower(trim(pay_type)) AS pt,
         CAST(nullif(replace(replace(replace(trim(hourly_rate),'$',''),',',''),' ',''),'') AS FLOAT8) AS rate,
         trim(rate_from) AS rf0,
         coalesce(
           (trim(_loaded_at))::timestamptz,
           (substr(trim(_loaded_at),1,19))::timestamptz
         ) AS la
  FROM staff_history
),
sh AS (
  SELECT DISTINCT
    CASE WHEN e0 !~ '[^0-9]' AND e0 <> '' THEN 'E' || lpad(CAST(e0 AS INTEGER)::text, 6, '0') ELSE e0 END AS emp,
    nullif(ltrim(CASE WHEN b0 LIKE '%.0' THEN substr(b0,1,length(b0)-2) ELSE b0 END, 'ABCDEFGHIJKLMNOPQRSTUVWXYZ-_#: 0'), '') AS b,
    pt, rate,
    CASE WHEN rf0 ~ '^[0-9]+/[0-9]+/[0-9]{4}' THEN
      to_char(
        make_date(
          CAST(split_part(split_part(rf0, '/', 3), ' ', 1) AS INTEGER),
          CAST(split_part(rf0, '/', 1) AS INTEGER),
          CAST(split_part(rf0, '/', 2) AS INTEGER)
        ),
        'YYYY-MM-DD'
      )
    ELSE (substr(rf0,1,10))::date::text END AS rf,
    la
  FROM sh0
  WHERE e0 IS NOT NULL AND e0 <> ''
),
fs AS (
  SELECT b, emp, min(la) AS first_la FROM sh WHERE b IS NOT NULL GROUP BY b, emp
),
bl0 AS (
  SELECT DISTINCT sh.b, sh.la, sh.emp, fs.first_la FROM sh JOIN fs ON fs.b = sh.b AND fs.emp = sh.emp
),
bl AS (
  SELECT b, la, emp FROM (
    SELECT *, row_number() OVER (PARTITION BY b, la ORDER BY first_la DESC, emp DESC) AS r FROM bl0
  ) WHERE r = 1
),
bi AS (
  SELECT b, emp, la,
         lead(la) OVER (PARTITION BY b ORDER BY la) AS nla,
         row_number() OVER (PARTITION BY b ORDER BY la) AS k
  FROM bl
),
pr0 AS (
  SELECT trim(CAST(badge AS TEXT)) AS b0,
         upper(trim(direction)) AS d0,
         trim(CAST(punched_at AS TEXT)) AS a
  FROM punches_history
),
pr1 AS (
  SELECT b0, d0, a,
    CASE WHEN a ~ '^[0-9]+/[0-9]+/[0-9]' THEN split_part(a, '/', 1) END AS mm,
    CASE WHEN a ~ '^[0-9]+/[0-9]+/[0-9]' THEN split_part(a, '/', 2) || '/' || split_part(a, '/', 3) END AS r1
  FROM pr0
),
pr2 AS (
  SELECT *, split_part(r1, '/', 1) AS dd, split_part(r1, '/', 2) AS r2 FROM pr1
),
pr3 AS (
  SELECT *, substr(r2,1,4) AS yy, trim(substr(r2,5)) AS tm FROM pr2
),
pr4 AS (
  SELECT b0, d0, a, mm, dd, yy, tm,
    CAST(split_part(tm, ':', 1) AS INTEGER) AS hh,
    split_part(split_part(tm, ':', 2), ' ', 1) AS mi,
    CASE WHEN split_part(tm, ':', 3) <> '' THEN split_part(split_part(tm, ':', 3), ' ', 1) ELSE '00' END AS ss
  FROM pr3
),
pp AS (
  SELECT DISTINCT
    nullif(ltrim(CASE WHEN b0 LIKE '%.0' THEN substr(b0,1,length(b0)-2) ELSE b0 END, 'ABCDEFGHIJKLMNOPQRSTUVWXYZ-_#: 0'), '') AS b,
    CASE substr(d0,1,1) WHEN 'I' THEN 'IN' WHEN 'O' THEN 'OUT' WHEN 'M' THEN 'MEAL' WHEN 'B' THEN 'BREAK' WHEN 'R' THEN 'BREAK' END AS dir,
    CASE
      WHEN mm IS NOT NULL THEN
        make_timestamp(
          CAST(yy AS INTEGER), CAST(mm AS INTEGER), CAST(dd AS INTEGER),
          CASE WHEN upper(tm) LIKE '%PM' THEN (hh % 12) + 12 WHEN upper(tm) LIKE '%AM' THEN hh % 12 ELSE hh END,
          CAST(mi AS INTEGER), CAST(ss AS INTEGER)
        )
      WHEN a <> '' AND a !~ '[^0-9]' THEN
        CASE WHEN length(a) >= 12 THEN to_timestamp(CAST(a AS BIGINT) / 1000.0) ELSE to_timestamp(CAST(a AS BIGINT)) END
      ELSE coalesce(
        (a)::timestamptz,
        (substr(a,1,19))::timestamptz,
        (substr(a,1,16))::timestamptz
      )
    END AS ts
  FROM pr4
),
pm AS (
  SELECT bi.emp, pp.dir, pp.ts
  FROM pp JOIN bi ON bi.b = pp.b
   AND (pp.ts >= bi.la OR bi.k = 1)
   AND (bi.nla IS NULL OR pp.ts < bi.nla)
  WHERE pp.ts IS NOT NULL AND pp.dir IS NOT NULL
),
ed0 AS (
  SELECT upper(trim(employee_id)) AS e0,
    lower(trim(action)) AS act,
    upper(trim(direction)) AS d0,
    trim(punch_time) AS a,
    coalesce(
      (trim(entered_at))::timestamptz,
      (substr(trim(entered_at),1,19))::timestamptz
    ) AS ea,
    row_number() OVER (PARTITION BY edit_id ORDER BY _loaded_at DESC) AS rn
  FROM timecard_edits_history
),
ed AS (
  SELECT
    CASE WHEN e0 !~ '[^0-9]' AND e0 <> '' THEN 'E' || lpad(CAST(e0 AS INTEGER)::text, 6, '0') ELSE e0 END AS emp,
    CASE WHEN act LIKE 'add%' OR act LIKE 'ins%' THEN 'add' WHEN act LIKE 'del%' OR act LIKE 'rem%' THEN 'delete' END AS act,
    CASE substr(d0,1,1) WHEN 'I' THEN 'IN' WHEN 'O' THEN 'OUT' WHEN 'M' THEN 'MEAL' WHEN 'B' THEN 'BREAK' WHEN 'R' THEN 'BREAK' END AS dir,
    coalesce(
      (a)::timestamptz,
      (substr(a,1,19))::timestamptz,
      (substr(a,1,16))::timestamptz
    ) AS ts,
    ea
  FROM ed0 WHERE rn = 1
),
ed2 AS (SELECT * FROM ed WHERE ts IS NOT NULL AND dir IS NOT NULL AND act IS NOT NULL),
lastedit AS (
  SELECT emp, dir, m, act FROM (
    SELECT emp, dir, to_char(ts, 'YYYY-MM-DD HH24:MI') AS m, act,
           row_number() OVER (PARTITION BY emp, dir, to_char(ts, 'YYYY-MM-DD HH24:MI') ORDER BY ea DESC, act) AS r
    FROM ed2) WHERE r = 1
),
allev AS (
  SELECT emp, dir, ts FROM pm
  UNION ALL
  SELECT emp, dir, ts FROM ed2 WHERE act = 'add'
),
ev AS (
  SELECT a.emp, a.dir, min(a.ts) AS ts
  FROM allev a
  LEFT JOIN lastedit l ON l.emp = a.emp AND l.dir = a.dir AND l.m = to_char(a.ts, 'YYYY-MM-DD HH24:MI')
  WHERE coalesce(l.act, 'add') = 'add'
  GROUP BY a.emp, a.dir, to_char(a.ts, 'YYYY-MM-DD HH24:MI')
),
e1 AS (
  SELECT *, lag(dir) OVER (PARTITION BY emp ORDER BY ts, dir) AS pdir FROM ev
),
e2 AS (
  SELECT emp, ts,
    CASE WHEN dir = 'MEAL' AND pdir = 'MEAL' THEN 'IN' WHEN dir = 'MEAL' THEN 'OUT' ELSE dir END AS d
  FROM e1
  WHERE dir <> 'BREAK' AND NOT (dir = 'IN' AND coalesce(pdir,'') = 'BREAK')
),
e3 AS (
  SELECT *, lag(d) OVER w AS pd, lag(ts) OVER w AS pts, lead(d) OVER w AS nd
  FROM e2 WINDOW w AS (PARTITION BY emp ORDER BY ts, d)
),
pairs AS (
  SELECT emp, pts AS in_ts, ts AS out_ts FROM e3 WHERE d = 'OUT' AND pd = 'IN'
),
p1 AS (
  SELECT *, lag(out_ts) OVER (PARTITION BY emp ORDER BY in_ts) AS plo FROM pairs
),
p2 AS (
  SELECT *, CASE WHEN plo IS NULL OR EXTRACT(EPOCH FROM (in_ts - plo)) > 10800 THEN 1 ELSE 0 END AS nw FROM p1
),
p3 AS (SELECT *, sum(nw) OVER (PARTITION BY emp ORDER BY in_ts ROWS UNBOUNDED PRECEDING) AS sid FROM p2),
shifts AS (
  SELECT emp, sid, (min(in_ts))::date AS sd,
         sum(EXTRACT(EPOCH FROM (out_ts - in_ts))) AS secs
  FROM p3 GROUP BY emp, sid
),
sw AS (
  SELECT emp, (sd - (EXTRACT(DOW FROM sd)::int * INTERVAL '1 day'))::date AS wk, sd, secs FROM shifts
),
wh AS (
  SELECT emp, wk, count(DISTINCT CASE WHEN secs > 0 THEN sd END) AS days, sum(secs) AS secs
  FROM sw GROUP BY emp, wk
),
un AS (
  SELECT emp, (ts::date - (EXTRACT(DOW FROM ts)::int * INTERVAL '1 day'))::date AS wk, count(*) AS n
  FROM e3
  WHERE (d = 'IN' AND coalesce(nd,'') <> 'OUT') OR (d = 'OUT' AND coalesce(pd,'') <> 'IN')
  GROUP BY 1, 2
),
keys AS (
  SELECT emp, wk FROM wh UNION SELECT emp, wk FROM un
),
k2 AS (
  SELECT * FROM keys WHERE wk BETWEEN '2026-11-15'::date AND '2026-12-06'::date
),
rt AS (
  SELECT k2.emp, k2.wk, sh.pt, CASE WHEN sh.rf::date <= k2.wk THEN sh.rate END AS rate,
         row_number() OVER (PARTITION BY k2.emp, k2.wk ORDER BY CASE WHEN sh.rf::date <= k2.wk THEN 0 ELSE 1 END,
              CASE WHEN sh.rf::date <= k2.wk THEN sh.rf END DESC, sh.rf ASC, sh.la DESC) AS r
  FROM k2 JOIN sh ON sh.emp = k2.emp
)
SELECT k2.emp AS employee_id,
       k2.wk::text AS week_start,
       CAST(coalesce(wh.days, 0) AS INTEGER) AS days_worked,
       round(coalesce(wh.secs, 0) / 36.0) / 100.0 AS hours_worked,
       round(greatest(coalesce(wh.secs, 0) - 144000, 0) / 36.0) / 100.0 AS overtime_hours,
       CAST(coalesce(un.n, 0) AS INTEGER) AS unpaired_punches,
       round(rt.rate, 2) AS hourly_rate
FROM k2
JOIN rt ON rt.emp = k2.emp AND rt.wk = k2.wk AND rt.r = 1
LEFT JOIN wh ON wh.emp = k2.emp AND wh.wk = k2.wk
LEFT JOIN un ON un.emp = k2.emp AND un.wk = k2.wk
WHERE rt.pt LIKE 'h%'
;
