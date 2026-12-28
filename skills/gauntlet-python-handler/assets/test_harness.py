"""
Test harness for a Gauntlet handler.   usage:  python test_harness.py [handler_module]   (default: handler_template)

Edit ONLY the block marked [WEEK]: one base record, its expected row, a few value mutations.
The structure wrappers, duplicate checks, split-line checks and the 1M-line speed/memory run are shared.

Why these checks exist (see references/design_decisions.md):
  * every key may be emitted ONCE  (a second row for a key = -2 each)
  * a crash or running out of memory = score 0 (week 4)
  * every README sentence is a hidden condition: add a case per sentence in `VALUE_CASES`
"""
import importlib, json, random, resource, sys, time

H = importlib.import_module(sys.argv[1] if len(sys.argv) > 1 else "handler_template")

# ---------------------------------------------------------------------------
# [WEEK] edit this block
# ---------------------------------------------------------------------------
def base(i):
    """One clean source record (a dict). i makes the key unique."""
    return {"order_id": "ORD-%06d" % i, "customer": "ann", "amount": "12.50",
            "ordered_at": 1796648456, "status": "paid"}

def expected(i):
    """The target row for base(i)."""
    return {"order_id": "ORD-%06d" % i, "customer": "ann", "amount": 12.5,
            "ordered_at": "2026-12-07T13:00:56Z", "status": "paid"}

KEY = "order_id"

# (name, {field: dirty value}, {column: expected value})  -> one per README sentence
VALUE_CASES = [
    ("amount decimal comma + unit", {"amount": "1.234,50 EUR"}, {"amount": 1234.5}),
    ("amount currency symbol", {"amount": "$12.5"}, {"amount": 12.5}),
    ("status camel/upper", {"status": "PAID"}, {"status": "paid"}),
    ("status unknown -> null", {"status": "weird"}, {"status": None}),
    ("amount spelled null", {"amount": "N/A"}, {"amount": None}),
    ("time ms string", {"ordered_at": "1796648456000"}, {}),
    ("time iso offset", {"ordered_at": "2026-12-07T20:00:56+07:00"}, {}),
    ("time hour 24", {"ordered_at": "2026-12-06T24:00:56Z"}, {"ordered_at": "2026-12-07T00:00:56Z"}),
    ("time no zone", {"ordered_at": "2026-12-07T13:00:56"}, {}),
    ("customer padded/upper", {"customer": "  ANN "}, {}),
]
# ---------------------------------------------------------------------------


def run(lines):
    h = H.Handler(); out = []
    for l in lines:
        out += h.process(l)
    return out + h.finalize()


def wrap(d, mode):
    if mode == "flat":    return json.dumps(d)
    if mode == "reverse": return json.dumps(dict(list(d.items())[::-1]))
    if mode == "upper":   return json.dumps({k.upper(): v for k, v in d.items()})
    if mode == "camel":
        def cm(k):
            p = k.split("_"); return p[0] + "".join(x.title() for x in p[1:])
        return json.dumps({cm(k): v for k, v in d.items()})
    if mode == "kebab":   return json.dumps({k.replace("_", "-"): v for k, v in d.items()})
    if mode == "nested":
        items = list(d.items())
        return json.dumps({items[0][0]: items[0][1], "ctx": dict(items[1:3]), "body": dict(items[3:])})
    if mode == "prefix":  return "2026-12-07 13:00:57 INFO collector[7]: \ufeff" + json.dumps(d) + " ;"
    if mode == "double":  return json.dumps(json.dumps(d))
    if mode == "repr":    return repr(d)
    raise ValueError(mode)


MODES = ["flat", "reverse", "upper", "camel", "kebab", "nested", "prefix", "double", "repr"]
fails = 0


def check(name, lines, want_rows):
    global fails
    out = run(lines)
    keys = [r[KEY] for r in out]
    problems = []
    if len(keys) != len(set(keys)):
        problems.append("a key was emitted twice")
    got = {r[KEY]: r for r in out}
    for w in want_rows:
        g = got.get(w[KEY])
        if g is None:
            problems.append("missing row %s" % w[KEY]); continue
        for c in w:
            if g.get(c) != w[c]:
                problems.append("%s: got %r want %r" % (c, g.get(c), w[c]))
    if len(got) != len(want_rows):
        problems.append("expected %d rows, got %d" % (len(want_rows), len(got)))
    if problems:
        fails += 1; print("FAIL", name, problems)


# 1) structure mess, every wrapper
for m in MODES:
    check("structure:" + m, [wrap(base(1), m)], [expected(1)])
# 2) a record split over two lines
l = json.dumps(base(1))
check("split in 2 lines", [l[:40], l[40:]], [expected(1)])
# 3) truncated line, then nothing / then a complete copy
check("truncated then full copy", [l[:len(l) - 15], l], [expected(1)])
check("garbage / empty", ["not json", "", "{}", "[]"], [])
# 4) duplicates must give 1 row
check("duplicate lines", [l, l, wrap(base(1), "camel")], [expected(1)])
# 5) value mutations
for name, dirty, want in VALUE_CASES:
    d = base(2); d.update(dirty)
    e = expected(2); e.update(want)
    check("value:" + name, [json.dumps(d)], [e])
# 6) random combinations: any wrapper x up to 3 value mutations on different fields
random.seed(3)
for t in range(300):
    d = base(1000 + t); e = expected(1000 + t); used = set()
    for name, dirty, want in random.sample(VALUE_CASES, 3):
        if used & set(dirty) or used & set(want):
            continue
        used |= set(dirty) | set(want)
        d.update(dirty); e.update(want)
    check("fuzz %d" % t, [wrap(d, random.choice(MODES))], [e])
print("cases done, failures:", fails)

# 7) speed + memory on 1M lines (limit: 10 min and 512 MB on the platform)
N = 1_000_000
def gen():
    for i in range(N):
        yield wrap(base(i), "camel" if i % 7 == 0 else "flat")
        if i % 50 == 0:
            yield wrap(base(i), "flat")            # retry
h = H.Handler(); n = 0; t0 = time.time()
for ln in gen():
    n += len(h.process(ln))
n += len(h.finalize())
print("rows", n, "(expect %d)" % N, "secs", round(time.time() - t0, 1),
      "peak MB", resource.getrusage(resource.RUSAGE_SELF).ru_maxrss // 1024)
