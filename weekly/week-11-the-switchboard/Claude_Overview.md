---
week: 11
folder: week-11-the-switchboard
title: The Switchboard
format: python
domain: Telecom / Call billing - mobile originated call records (CDR)
difficulty: 4
yoe_problem: 5-7
yoe_you: 4-6 (medium)
yoe_gold: 6-9
confidence_you: medium
score: 0.8485
rank: 5/8
analysis: yes
---

# Week 11: The Switchboard - Problem overview

Python handler · score 0.8485, rank #5 of 8 `[measured]` · analysis of your submission: [Claude_Analysis.md](./Claude_Analysis.md)

## 1. The problem in one paragraph

A phone company bills from the records its switches write. Two generations of switch write them in different styles, and a collection job logs each record as 1 JSON line. You write a `Handler` that turns the log into **1 clean row per mobile originated call (MOC)**: `call_id`, `caller`, `callee`, `connected_at`, `talk_s` and `outcome`. The hard part is that the same fact has many spellings (a number as `sip:+1415...@host`, `(415) 555-0199`, `011 44 ...`; a time as epoch milliseconds, `YYMMDDhhmmss+0530` or a `Date:` header; a cause as `17`, `Q.850;cause=17` or `USER_BUSY`), a long call arrives as several parts, and a call nobody answered carries a "zero" time. The identity of a row is the `call_id`, never the line.

## 2. Domain and real-world context

**Telecom billing and call detail records (CDR).** A switch writes one record per call leg; mediation collects the files and bills from them. Real data engineers in this field deal with exactly these traps: numbers in many formats that must become E.164, times in local zones, the ITU-T Q.850 release cause as a number or a name, long calls split into partial records, and retries after a switch restart. A wrong `talk_s` is wrong money on a bill, and a call that is never emitted is revenue lost.

## 3. Difficulty: 4/5

| Measured | Value |
|---|---|
| Data conditions listed in the README | 24 `[measured]` |
| Lines of code | 395 in your `handler.py`, 431 in the gold `[measured]` |
| Output columns | 6 (`call_id`, `caller`, `callee`, `connected_at`, `talk_s`, `outcome`) `[measured]` |
| Recoverable records | 811,936 `[measured]` |
| Hard constraints | 1 row per `call_id`; the parts of a long call must be merged, not summed twice; a call with no pickup has `talk_s` 0 `[measured]` |
| Hidden requirement | compute `outcome` and `talk_s` after all parts of a call are in, so emit in `finalize()` `[inferred]` |

Why 4: the conditions are individually small but there are 24, and half of them are about phone numbers, where every rule depends on another (exit code, then trunk 0, then length). It needs telecom knowledge (E.164, Q.850, `011`, `(0)`, Italy's exception) and a merge rule across parts. It is not a 5 because there is no history model and no join: it is a careful normalizer with 1 small merge state.

## 4. Problems the data throws at you

1. **Phone numbers in many forms.** 10 digit national numbers (17.9%), digits with no `+` (38.1%), spaces and brackets (17.7%), `011` or `00` in front (4.1%), 7 digit local dialing (1.7%).
2. **Wrapped numbers.** SIP and tel addresses with a display name (6.4%), an extension `x204` (2.3%), a routing number `;npdi;rn=` (2.4%), a `(0)` after the country code (1.7%), a hex `F` filler (5.8%).
3. **Missing numbers.** A withheld caller (3.0%) and service codes `911`, `411`, `*67` (1.3%) must become `None`.
4. **Times in many forms.** Local time with an offset (17.9%), `YYMMDDhhmmss` (38.1%), epoch seconds or milliseconds, ISO with a fraction, a `Date:` header (4.6%).
5. **A time that never was.** `0`, `1970-01-01`, `0001-01-01`, a row of zeros (10.2%) mean "nobody picked up".
6. **Cause and outcome.** The cause as a number, a SIP reason or a name (18.4%); a dropped call is still a call (3.7%).
7. **Duration.** Only `billsec` and no start of talk (6.0%): pickup is the end less `billsec`.
8. **Record identity.** Another name for MOC (3.9%), a long call closed in parts (18.3%), the same record twice (3.0%), key order changes (30.0%), bookkeeping fields (10.0%).

## 5. Data-engineering concepts to know

| Concept | What it means in this problem | Search keywords |
|---|---|---|
| Merge by key, derive at the end | Keep the earliest pickup and the latest release per call, then compute `talk_s` and `outcome` | `idempotent merge`, `stateful aggregation`, `late-arriving data` |
| Natural key | `call_id` identifies a call, not the line | `natural key`, `deduplication`, `at-least-once delivery` |
| Normalize once | Rewrite every number and time to one standard form, then validate | `canonicalization`, `data normalization` |
| Sentinel values | 1970 and year 0001 are "no value", not a date | `sentinel value`, `null handling`, `epoch zero` |
| E.164 | `+`, country code, number, at most 15 digits, never a leading 0 | `E.164`, `ITU-T E.164`, `phone number normalization` |
| Time zones and offsets | A naive time needs the row's own offset to become an instant | `UTC normalization`, `ISO 8601`, `aware vs naive datetime` |
| Q.850 release causes | 16 normal clearing, 17 busy, 18 no response, 19 no answer | `Q.850`, `SIP Reason header`, `ISDN cause codes` |
| Defensive parsing | A bad field gives `None`, not a failed run | `try/except`, `regex anchors`, `fail-safe parsing` |

A short example of "normalize once": reduce any address to the bare number before the usual rules run.
```python
v = v.partition("<")[2].partition(">")[0] if "<" in v else v
v = re.sub(r"^(?:sips?|tel):", "", v, flags=re.I).split("@")[0].split(";")[0]   # sip:+1415...@host;user=phone -> +1415...
```

## 6. Estimated years of experience (YoE)

| | Range | Confidence | Deciding evidence |
|---|---|---|---|
| What the problem needs | **5-7 years** | medium | 24 interacting conditions, E.164 and Q.850 knowledge, merge across parts, time zones and sentinels |
| Your code (`handler.py`) | **4-6 years** | medium | alias lookup and nested `_flatten` (L25-35, L146-157), recovery of broken JSON and truncated lines (L188-290), a fast path for clean records (L378-380), emit only in `finalize()` (L387-395); but `outcome` and `talk_s` are computed per line (L316-328) so a long call keeps only its last part (L340-352), and a 1970 time counts as a pickup (L106-117) |
| Gold code (`gold_submit.py`) | **6-9 years** | medium | facts merged per call (earliest connect, latest release, L377-398), sentinel times rejected (L257-302), full `_phone` unwrap (L154-218), cause names (L38-40), compact packing of numbers and times (L44-47, L392-398) |

- `handler.py` has strong input recovery. The gap to the gold is **when it derives the columns** (after all parts) and **how many spellings the phone and time rules accept**.
- Caveat: these numbers describe the level of the problem / the code, not a person. The gold is a top result with blind spots of its own: it does not parse the `Date:` header or the cause name `NO_USER_RESPONSE`, and it does not strip the hex `F` `[estimate]`.

## 7. Common traps

- **Finished rows per line.** Sign: `outcome` or `talk_s` computed in `process()` and the "winner" line kept.
- **A parsed date is a real date.** Sign: `fromisoformat` result used with no check on the year.
- **`\d+` as a cause.** Sign: `re.search(r"\d+", cause)` with no table of names.
- **Delete non-digits.** Sign: `re.sub(r"\D", "", number)` on a text that can hold a host, an extension or a routing number.
- **Assume UTC for a naive time.** Sign: `.replace(tzinfo=timezone.utc)` with no look at an offset field.
- **`record_type == "MOC"`.** Sign: an exact string test with no alias set.
- **Trunk 0 kept.** Sign: no rule for `(0)` after a country code, and no exception for `+39`.
- **Summing parts.** Sign: `total += release - connect` per line.

## 8. Mindset difference (you vs gold)

Your file recovers each line well and tries to produce a finished row at every line. The gold **keeps facts and decides late**: earliest pickup, latest release, the numbers, and the last cause, and it writes the row in `finalize()`. Because `outcome`, `connected_at` and `talk_s` were computed per line in your file, a call closed in 3 parts keeps only the last part. A "1970" time looks like a real pickup, a cause written as a name becomes `failed`, and SIP, extension and routing-number forms of a number become `None`. This fits `talk_s` wrong 83,933 and `outcome` wrong 88,852 `[measured]`; the causes are `[inferred]`. The specific lines, the Before/After code and the checklist are in [Claude_Analysis.md](./Claude_Analysis.md).

## 9. Matching interview questions

1. **(mid)** A call arrives as 3 lines under the same id. How do you get the talk time? *Hint: earliest connect to latest release, never the sum of the parts.*
2. **(mid)** The same part is logged twice. What changes in the output? *Hint: nothing, if the merge uses min and max.*
3. **(mid)** `+44 (0)20 7946 0018`. What is the E.164 number? *Hint: drop the bracketed 0; Italy keeps its 0.*
4. **(mid)** `connect_time` is `1970-01-01T00:00:00Z`. Was the call answered? *Hint: no; it is a stand-in for nothing.*
5. **(senior)** `sip:+14155550132@gw7.example.net;user=phone`. Which digits are the number? *Hint: the user part, between the scheme and the @.*
6. **(senior)** The cause is `USER_BUSY`. What outcome? *Hint: map the name to Q.850 17, then busy.*
7. **(senior)** A call dropped on cause 41 after 40 seconds. Completed or failed? *Hint: completed; the cause says how it ended, not whether it happened.*

## 10. Learning path

**Order of study:** (1) E.164 and the phone rules → (2) times and offsets → (3) Q.850 causes → (4) merge facts per key → (5) derive columns in `finalize()`.

**Exercise 1 - Twelve spellings (45 min).** Write 12 ways to write one number (brackets, `011`, `sip:`, `x204`, `;npdi;rn=`, `(0)`, hex F). Write `to_e164(text)`. *Self-check:* all 12 give the same string.

**Exercise 2 - Long call (30-45 min).** Feed 3 parts of one call in shuffled order and once more with a part repeated. *Self-check:* 1 row, the earliest connect, the latest release, `talk_s` = the difference.

**Exercise 3 - Nothing as a time (30 min).** Feed `0`, `"-"`, `1970-01-01T00:00:00Z`, `0001-01-01T00:00:00Z`. *Self-check:* all 4 give no `connected_at`, `talk_s` 0.

**Exercise 4 - Cause names (30 min).** Feed `17`, `Q.850;cause=17`, `USER_BUSY`, `017`. *Self-check:* all 4 give outcome `busy`.

## 11. Links

- Analysis of your submission: [Claude_Analysis.md](./Claude_Analysis.md)
- Challenge on the platform: [The Gauntlet - Week 11](https://datadriven.io/community/week-11)
