"""
Local simulator for a Gauntlet SQL DAG (dag.sql), run night by night in SQLite.

    python dag_harness.py dag_template.sql

What it does (my emulation of the platform rules described in the README; check the README of the week):
  * loads each night's raw files into raw tables, then deletes batches older than the table's retention
  * runs every task in dependency order, once per night, oldest night first
  * materialized: table        -> DROP + CREATE TABLE AS SELECT
    incremental + merge        -> delete rows whose unique_key is in the new rows, insert the new rows
    incremental + insert_overwrite -> delete rows whose partition_by values are in the new rows, insert
  * a task that raises = the whole run is lost (week 5 scored 0 because of one cut-off JSON value)
  * compares the last night's final table with the expected rows: rows built, rows matched no record
    (-2 each), second rows for a key, and per-column right / wrong / missed

Edit ONLY the block [WEEK]: raw schemas, retention, the scenario generator, the expected rows.
SQLite is used because earlier weeks' gold files use SQLite-style functions; if the README names another
engine or function list, follow the README.
"""
import random, re, sqlite3, sys, time
from collections import defaultdict

# ---------------------------------------------------------------------------
# [WEEK] edit this block
# ---------------------------------------------------------------------------
RAW_SCHEMAS = {
    "raw_orders": ["order_id", "customer", "amount", "currency", "status", "ordered_at", "meta", "_batch_id", "_loaded_at"],
    "raw_rates": ["currency", "rate", "valid_from", "_batch_id", "_loaded_at"],
}
RETENTION = {"raw_orders": 3, "raw_rates": 2}      # nights kept at each run (README: "only the last N nights")
FINAL_TABLE = "order_totals"
FINAL_KEY = "order_id"
NIGHTS = ["2026-11-%02d" % d for d in range(15, 23)]


def make_scenario(seed=5, n_orders=400):
    """Return (nights, expected). nights = {night: {raw_table: [row dict, ...]}}, expected = {key: {column: value}}.
    Build the dirty copies from the README's conditions; compute `expected` from the README's rules."""
    rnd = random.Random(seed)
    nights = {n: {"raw_orders": [], "raw_rates": []} for n in NIGHTS}
    rates = {"USD": [("2026-11-01", 1.0)], "EUR": [("2026-11-01", 1.10), ("2026-11-18", 1.20)]}
    # rates: full table on night 1, then only changed rows
    for cur, vs in rates.items():
        nights[NIGHTS[0]]["raw_rates"].append(dict(currency=cur, rate=str(vs[0][1]), valid_from=vs[0][0]))
    nights[NIGHTS[3]]["raw_rates"].append(dict(currency="eur ", rate="1.2", valid_from="2026-11-18"))
    orders = {}
    for k in range(n_orders):
        first = rnd.randrange(0, len(NIGHTS) - 1)
        orders[k] = dict(
            customer=rnd.choice(["Ann", "Bob", "Cy", "Di"]), status=rnd.choice(["paid", "refunded", "pending"]),
            cur=rnd.choice(["USD", "EUR"]), amount=round(rnd.uniform(1, 5000), 2),
            ts=1795000000 + (first + 2) * 86400 + rnd.randrange(0, 80000), first=first,
            test=rnd.random() < 0.05, copies=[])
    def id_variant(k):
        return rnd.choice(["ORD-%06d" % k, " ord-%06d " % k, "%06d" % k, "%d.0" % k, "%d" % k, "ORD-%06d.0" % k])
    def amount_variant(a):
        return rnd.choice([str(a), "$%s" % format(a, ",.2f"), "%s USD" % a, "%s" % format(a, ",.2f"), " %s " % a])
    def time_variant(t):
        g = time.gmtime(t)
        return rnd.choice([str(t), str(t * 1000), time.strftime("%Y-%m-%dT%H:%M:%SZ", g),
                           time.strftime("%Y-%m-%d %H:%M:%S UTC", g),
                           time.strftime("%m/%d/%Y %I:%M %p", g)])
    for k, o in orders.items():
        for night_i in sorted(rnd.sample(range(o["first"], len(NIGHTS)), k=min(len(NIGHTS) - o["first"], rnd.choice([1, 1, 2, 3])))):
            night = NIGHTS[night_i]
            def maybe(v, bad):                                  # a later copy may be missing a field
                return rnd.choice(["", "NULL", "n/a", "-"]) if rnd.random() < 0.2 else v
            meta = '{"test": true}' if o["test"] else '{"src": "app"}'
            if not o["test"] and rnd.random() < 0.05:
                meta = meta[:-4]                                # cut off by the column width
            row = dict(order_id=id_variant(k), customer=maybe(o["customer"], 0),
                       amount=maybe(amount_variant(o["amount"]), 0), currency=maybe(rnd.choice([o["cur"], o["cur"].lower(), " " + o["cur"]]), 0),
                       status=maybe(rnd.choice([o["status"], o["status"].upper(), " " + o["status"] + " "]), 0),
                       ordered_at=maybe(time_variant(o["ts"]), 0), meta=meta)
            nights[night]["raw_orders"].append(row)
            o["copies"].append((night_i, row))
    # expected: newest non-null per column, canonical key, test rows excluded, as-of rate
    def clean(v):
        v = (v or "").strip()
        return None if v.lower() in ("", "null", "none", "nil", "n/a", "na", "nan", "-", "--", "undefined") else v
    expected = {}
    for k, o in orders.items():
        if o["test"] or not o["copies"]:
            continue
        def newest(col):
            for _, r in sorted(o["copies"], key=lambda x: -x[0]):
                if clean(r[col]) is not None:
                    return r[col]
            return None
        cur = clean(newest("currency")); cur = cur.upper() if cur else None
        amt_txt = newest("amount"); amt = float(re.sub(r"[$, ]|USD|EUR", "", amt_txt.upper())) if amt_txt else None
        ts_txt = newest("ordered_at")
        ts = None
        if ts_txt:
            t = ts_txt.strip()
            if t.isdigit():
                ts = int(t) if len(t) == 10 else int(t) // 1000
            elif "/" in t:                                      # 12-hour text has no seconds
                ts = int(time.mktime(time.strptime(t, "%m/%d/%Y %I:%M %p"))) - time.timezone
            else:
                ts = int(time.mktime(time.strptime(t.replace("Z", "").replace(" UTC", "").replace("T", " "), "%Y-%m-%d %H:%M:%S"))) - time.timezone
        day = time.strftime("%Y-%m-%d", time.gmtime(ts)) if ts else None
        rate = None
        if cur and day:
            for vf, rt in sorted(rates[cur]):
                if day >= vf:
                    rate = rt
        status = clean(newest("status")); status = status.strip().lower() if status else None
        expected[("ORD-%06d" % k)] = dict(
            order_id="ORD-%06d" % k, customer=clean(newest("customer")), status=status,
            amount_usd=round(amt * rate, 2) if amt is not None and rate is not None else None,
            ordered_at=time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime(ts)) if ts else None)
    return nights, expected
# ---------------------------------------------------------------------------


def parse_dag(text):
    head = re.search(r"/\*\s*dag\.yml(.*?)\*/", text, re.S).group(1)
    tasks, cur = {}, None
    for line in head.split("\n"):
        line = line.split("#")[0].rstrip()
        if not line.strip() or line.strip().startswith("dag:") or line.strip().startswith("schedule:") or line.strip() == "tasks:":
            continue
        indent = len(line) - len(line.lstrip())
        if indent == 2 and line.strip().endswith(":"):
            cur = line.strip()[:-1]; tasks[cur] = {}
        elif cur and ":" in line:
            k, v = [x.strip() for x in line.strip().split(":", 1)]
            if v.startswith("["):
                v = [x.strip() for x in v.strip("[]").split(",") if x.strip()]
            tasks[cur][k] = v
    for m in re.finditer(r"^-- task:\s*(\w+)\s*\n(.*?)(?=^-- task:|\Z)", text, re.S | re.M):
        name, body = m.group(1), m.group(2).strip().rstrip(";").strip()
        tasks.setdefault(name, {})["sql"] = body
    return tasks


def order_tasks(tasks):
    done, out = set(), []
    def visit(n):
        if n in done or n not in tasks:
            return
        done.add(n)
        for d in tasks[n].get("depends_on", []):
            visit(d)
        out.append(n)
    for n in tasks:
        visit(n)
    return out


def run_dag(path):
    tasks = parse_dag(open(path).read())
    order = order_tasks(tasks)
    nights, expected = make_scenario()
    db = sqlite3.connect(":memory:")
    for t, cols in RAW_SCHEMAS.items():
        db.execute("CREATE TABLE %s (%s)" % (t, ", ".join(c + " TEXT" for c in cols)))
    for i, night in enumerate(NIGHTS):
        for t, rows in nights[night].items():
            cols = RAW_SCHEMAS[t]
            loaded = night + " 06:00:00"
            for r in rows:
                r = dict(r, _batch_id=night, _loaded_at=loaded)
                db.execute("INSERT INTO %s VALUES (%s)" % (t, ",".join("?" * len(cols))), [r.get(c) for c in cols])
            keep = NIGHTS[max(0, i - RETENTION[t] + 1):i + 1]
            db.execute("DELETE FROM %s WHERE _batch_id NOT IN (%s)" % (t, ",".join("?" * len(keep))), keep)
        for name in order:
            spec = tasks[name]
            try:
                if spec.get("materialized") == "incremental":
                    db.execute("DROP TABLE IF EXISTS _new"); db.execute("CREATE TEMP TABLE _new AS " + spec["sql"])
                    exists = db.execute("SELECT 1 FROM sqlite_master WHERE name=?", (name,)).fetchone()
                    if not exists:
                        db.execute("CREATE TABLE %s AS SELECT * FROM _new" % name)
                    else:
                        keys = spec.get("unique_key") or spec.get("partition_by") or []
                        if keys:
                            cond = " AND ".join("%s.%s IS n.%s" % (name, k, k) for k in keys)   # qualify the outer table!
                            db.execute("DELETE FROM %s WHERE EXISTS (SELECT 1 FROM _new n WHERE %s)" % (name, cond))
                        db.execute("INSERT INTO %s SELECT * FROM _new" % name)
                else:
                    db.execute("DROP TABLE IF EXISTS " + name)
                    db.execute("CREATE TABLE %s AS %s" % (name, spec["sql"]))
            except sqlite3.Error as e:
                print("CRASH at task %s on night %s: %s" % (name, night, e))
                print("A crashed task means 0 rows built for the whole run. Guard the SQL that raised.")
                return 1
    cols = [r[1] for r in db.execute("PRAGMA table_info(%s)" % FINAL_TABLE)]
    rows = [dict(zip(cols, r)) for r in db.execute("SELECT * FROM %s" % FINAL_TABLE)]
    seen, second, nomatch = {}, 0, 0
    for r in rows:
        k = r[FINAL_KEY]
        if k in seen: second += 1
        seen[k] = r
        if k not in expected: nomatch += 1
    stat = defaultdict(lambda: [0, 0, 0])               # right, wrong, missed
    for k, e in expected.items():
        g = seen.get(k)
        for c, v in e.items():
            if g is None: stat[c][2] += 1; continue
            gv = g.get(c)
            ok = (abs(gv - v) < 0.0101) if isinstance(v, float) and isinstance(gv, (int, float)) else gv == v
            if ok: stat[c][0] += 1
            elif gv is None: stat[c][2] += 1
            else: stat[c][1] += 1
    built = sum(1 for k in expected if k in seen)
    print("rows built %d of %d | matched no record %d (-2 each) | second rows for a key %d (-2 each) | statements %d"
          % (built, len(expected), nomatch, second, len(order)))
    for c, (a, b, m) in stat.items():
        print("  %-12s right %4d  wrong %4d  missed %4d" % (c, a, b, m))
    return 0 if (built == len(expected) and not nomatch and not second and all(w == 0 and m == 0 for _, w, m in stat.values())) else 2


if __name__ == "__main__":
    sys.exit(run_dag(sys.argv[1] if len(sys.argv) > 1 else "dag_template.sql"))
