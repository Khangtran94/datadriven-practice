/* dag.yml
dag: toy_orders
schedule: nightly           # 06:00 UTC
tasks:
  orders_history:
    materialized: incremental
    incremental_strategy: merge
    unique_key: [order_key, _loaded_at]
    depends_on: [raw_orders]

  rates_history:
    materialized: incremental
    incremental_strategy: merge
    unique_key: [currency, valid_from, _loaded_at]
    depends_on: [raw_rates]

  order_totals:
    materialized: table
    depends_on: [orders_history, rates_history]
*/

-- SQL DAG TEMPLATE. SQLite-safe functions only (substr, instr, replace, glob, printf, strftime, json_valid).
-- The toy domain (orders + exchange rates) only exists so the template runs; replace the columns.
-- Shape that scored well in earlier weeks:
--   raw_*  -> clean (null markers, trim) -> parse (keys, numbers, times, enums; every parse guarded)
--          -> *_history: keep EVERY copy, merge on a key that includes the load stamp
--   *_history -> final table: newest NON-NULL value per column | as-of joins | filters last
-- One SELECT per task. Never call a function that can raise on a value that may be dirty.

-- task: orders_history
WITH src AS (
    SELECT
        order_id AS order_id_raw,
        CASE WHEN lower(trim(customer)) IN ('', 'null', 'none', 'nil', 'n/a', 'na', 'nan', '-', '--', 'undefined') THEN NULL ELSE trim(customer) END AS customer,
        CASE WHEN lower(trim(amount)) IN ('', 'null', 'none', 'nil', 'n/a', 'na', 'nan', '-', '--', 'undefined') THEN NULL ELSE trim(amount) END AS amount_txt,
        CASE WHEN lower(trim(currency)) IN ('', 'null', 'none', 'nil', 'n/a', 'na', 'nan', '-', '--', 'undefined') THEN NULL ELSE upper(trim(currency)) END AS currency,
        CASE WHEN lower(trim(status)) IN ('', 'null', 'none', 'nil', 'n/a', 'na', 'nan', '-', '--', 'undefined') THEN NULL ELSE lower(trim(status)) END AS status_txt,
        CASE WHEN lower(trim(ordered_at)) IN ('', 'null', 'none', 'nil', 'n/a', 'na', 'nan', '-', '--', 'undefined') THEN NULL ELSE trim(ordered_at) END AS ordered_txt,
        meta, _batch_id, _loaded_at
    FROM raw_orders
),
keyed AS (
    SELECT *,
        -- KEY text: strip prefix and a ".0" tail (a float that was written as text); digits only afterwards
        CASE WHEN replace(upper(trim(order_id_raw)), 'ORD-', '') GLOB '*.0'
             THEN substr(replace(upper(trim(order_id_raw)), 'ORD-', ''), 1, length(replace(upper(trim(order_id_raw)), 'ORD-', '')) - 2)
             ELSE replace(upper(trim(order_id_raw)), 'ORD-', '') END AS k3,
        -- NUMBER text: symbols, separators and units are noise
        replace(replace(replace(replace(replace(upper(coalesce(amount_txt, '')), '$', ''), ',', ''), ' ', ''), 'USD', ''), 'EUR', '') AS a1
    FROM src
),
parsed AS (
    SELECT
        CASE WHEN k3 <> '' AND k3 NOT GLOB '*[^0-9]*' THEN 'ORD-' || printf('%06d', CAST(k3 AS INTEGER)) END AS order_key,
        order_id_raw,
        customer,
        currency,
        -- ENUM: anything outside the contract is NULL, never a guess
        CASE WHEN status_txt IN ('paid', 'refunded', 'pending') THEN status_txt END AS status,
        -- NUMBER: check the shape before CAST
        CASE WHEN a1 <> '' AND a1 NOT GLOB '*[^0-9.]*' AND a1 NOT GLOB '*.*.*' AND a1 <> '.' THEN CAST(a1 AS REAL) END AS amount,
        -- TIME: one UTC ISO form out; strftime understands 'Z' and '+07:00' offsets
        CASE
            WHEN ordered_txt GLOB '[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'
                THEN strftime('%Y-%m-%dT%H:%M:%SZ', CAST(ordered_txt AS INTEGER), 'unixepoch')
            WHEN ordered_txt GLOB '[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'
                THEN strftime('%Y-%m-%dT%H:%M:%SZ', CAST(ordered_txt AS INTEGER) / 1000, 'unixepoch')
            WHEN ordered_txt GLOB '[0-9][0-9]/[0-9][0-9]/[0-9][0-9][0-9][0-9] [0-9][0-9]:[0-9][0-9] [AaPp][Mm]'
                THEN substr(ordered_txt, 7, 4) || '-' || substr(ordered_txt, 1, 2) || '-' || substr(ordered_txt, 4, 2) || 'T'
                     || printf('%02d', (CAST(substr(ordered_txt, 12, 2) AS INTEGER) % 12)
                                       + CASE WHEN upper(substr(ordered_txt, 18, 2)) = 'PM' THEN 12 ELSE 0 END)
                     || ':' || substr(ordered_txt, 15, 2) || ':00Z'
            WHEN ordered_txt GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]*'
                THEN strftime('%Y-%m-%dT%H:%M:%SZ', replace(ordered_txt, ' UTC', 'Z'))
        END AS ordered_at,
        -- JSON: guard first. One cut-off value crashed week 5 and scored 0.
        CASE WHEN json_valid(meta) THEN json_extract(meta, '$.test') END AS is_test,
        _batch_id, _loaded_at
    FROM keyed
)
SELECT * FROM parsed WHERE order_key IS NOT NULL;

-- task: rates_history
WITH src AS (
    SELECT
        CASE WHEN lower(trim(currency)) IN ('', 'null', 'none', 'nil', 'n/a', 'na', 'nan', '-', '--', 'undefined') THEN NULL ELSE upper(trim(currency)) END AS currency,
        CASE WHEN lower(trim(rate)) IN ('', 'null', 'none', 'nil', 'n/a', 'na', 'nan', '-', '--', 'undefined') THEN NULL ELSE trim(rate) END AS rate_txt,
        CASE WHEN lower(trim(valid_from)) IN ('', 'null', 'none', 'nil', 'n/a', 'na', 'nan', '-', '--', 'undefined') THEN NULL ELSE trim(valid_from) END AS from_txt,
        _batch_id, _loaded_at
    FROM raw_rates
)
SELECT
    currency,
    CASE WHEN rate_txt <> '' AND rate_txt NOT GLOB '*[^0-9.]*' AND rate_txt NOT GLOB '*.*.*' AND rate_txt <> '.' THEN CAST(rate_txt AS REAL) END AS rate,
    CASE WHEN from_txt GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]*' THEN substr(from_txt, 1, 10) END AS valid_from,
    _batch_id, _loaded_at
FROM src
WHERE currency IS NOT NULL;

-- task: order_totals
WITH ranked AS (
    -- newest NON-NULL value per column per entity, not "the newest row": a later copy may be missing fields
    SELECT *,
        ROW_NUMBER() OVER (PARTITION BY order_key ORDER BY customer   IS NULL, _loaded_at DESC) AS rn_customer,
        ROW_NUMBER() OVER (PARTITION BY order_key ORDER BY status     IS NULL, _loaded_at DESC) AS rn_status,
        ROW_NUMBER() OVER (PARTITION BY order_key ORDER BY amount     IS NULL, _loaded_at DESC) AS rn_amount,
        ROW_NUMBER() OVER (PARTITION BY order_key ORDER BY currency   IS NULL, _loaded_at DESC) AS rn_currency,
        ROW_NUMBER() OVER (PARTITION BY order_key ORDER BY ordered_at IS NULL, _loaded_at DESC) AS rn_ordered
    FROM orders_history
),
orders AS (
    SELECT order_key,
        MAX(CASE WHEN rn_customer = 1 THEN customer   END) AS customer,
        MAX(CASE WHEN rn_status   = 1 THEN status     END) AS status,
        MAX(CASE WHEN rn_amount   = 1 THEN amount     END) AS amount,
        MAX(CASE WHEN rn_currency = 1 THEN currency   END) AS currency,
        MAX(CASE WHEN rn_ordered  = 1 THEN ordered_at END) AS ordered_at,
        MAX(CASE WHEN is_test IN (1, 'true') THEN 1 ELSE 0 END) AS is_test
    FROM ranked
    GROUP BY order_key
),
rate_copies AS (
    -- a rate may be sent again: keep the newest copy per (currency, valid_from)
    SELECT currency, valid_from, rate,
        ROW_NUMBER() OVER (PARTITION BY currency, valid_from ORDER BY _loaded_at DESC) AS rn
    FROM rates_history WHERE rate IS NOT NULL AND valid_from IS NOT NULL
),
rate_spans AS (
    -- AS-OF join: end-date each rate with the next one (LEAD); never join on an exact date
    SELECT currency, valid_from, rate,
        LEAD(valid_from) OVER (PARTITION BY currency ORDER BY valid_from) AS valid_to
    FROM rate_copies WHERE rn = 1
)
SELECT
    o.order_key AS order_id,
    o.customer,
    o.status,
    ROUND(o.amount * r.rate, 2) AS amount_usd,
    o.ordered_at
FROM orders o
LEFT JOIN rate_spans r
       ON r.currency = o.currency
      AND substr(o.ordered_at, 1, 10) >= r.valid_from
      AND (r.valid_to IS NULL OR substr(o.ordered_at, 1, 10) < r.valid_to)
WHERE o.is_test = 0;   -- filters last, after everything is canonical
