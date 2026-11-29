# Week 11 – The Switchboard: Challenge Overview

## 1. One-sentence verdict
This is a hard telecom-CDR normalisation challenge for a data engineer with roughly 3–5 years of experience in streaming switch / mediation logs — with a strong requirement for multi-part call aggregation and tolerant E.164 / timestamp recovery.

## 2. Domain & context
- **Simulated business**: a phone company that bills from the records its switches write.
- **Pipeline goal**: one clean row per call (`call_id`) containing caller, callee, connected_at, talk_s and outcome.
- **Raw inputs**: mediation collection logs of CDRs, each logged as one JSON line. Two generations of switch software are in the stream; the older release uses different field names, local-time stamps, text causes, and multi-part long-call records.

## 3. Core data-engineering problems
The README deliberately injects the following production realities (ordered by cost):

1. **10-digit national numbers** – dialed form, sometimes behind a 1, with brackets and dashes.
2. **Local time with an offset** – switch-zone stamps that must become UTC.
3. **Cause as text** – `USER_BUSY`, `NORMAL_CLEARING`, SIP Reason, Q.850 numeric.
4. **Key order changes** – JSON objects are unordered; never rely on field order.
5. **Only billsec, no start of talk** – pickup = release − billsec.
6. **Digits with no + / compact YYMMDDhhmmss times**.
7. **MOC under another name** – `moCallRecord`, `mobileOriginatedCall`, direction aliases.
8. **Zero / epoch for a time that never was** – must not become a multi-decade talk.
9. **SIP and tel addresses**, display names, percent-encoding.
10. **Long call closed in parts** – earliest connect + latest release per call_id; parts may arrive out of order or twice.
11. **Trailing F filler, 011/00 exit codes, 7-digit local, extensions, routing numbers, (0) trunk notation**.
12. **Withheld CLI, service codes (911/411), exact duplicates**.

Identity of a call is `call_id`; later or complementary parts supersede or extend earlier ones and must not produce a second emitted row.

## 4. Concepts you must master

| Concept | Why it appears in this week |
|---------|-----------------------------|
| CDR / MOC field aliases | Two switch generations + mediation wrappers use many names for the same fact. |
| E.164 phone normalisation | Dialed form, SIP/tel URIs, BCD filler, trunk (0), extensions, LRN. |
| Multi-part call aggregation | Long calls arrive as several records; keep earliest connect + latest release. |
| Zone-aware timestamp recovery | Local offset, compact YYMMDD, epoch scales, zero = never answered. |
| Q.850 / named cause → outcome | Text or numeric cause maps to completed / busy / missed / failed. |
| Last-write / merge streaming state | Emit only from finalize; one row per call_id. |

## 5. Difficulty & experience estimate

| Lens | Level | Estimated YoE | Short rationale |
|------|-------|---------------|-----------------|
| Problem statement (README) | Hard | 3–5 years | Real multi-vendor CDR surface + multi-part identity + strict E.164 rules. |
| Your submission (`handler.py`) | Mid–Senior | ~3 years | Score 0.8485 (5th). Solid architecture (store then finalize); gaps concentrated on aliases, phone edge cases, local times and text causes. |
| Reference solution (`gold_submit.py`) | Senior+ | 5+ years | Compact packed state, full alias and phone tables, multi-part merge, and zone-aware timestamps. |

## 6. Skill map

**Primary skills trained**
- Streaming last-write / earliest-connect / latest-release design
- Tolerant E.164 and SIP/tel phone normalisation
- Zone-aware and compact timestamp recovery

**Secondary skills**
- MOC / direction / wrapper alias resolution
- Named Q.850 cause mapping
- Filtering of mediation bookkeeping and service codes

**Can be deferred on a first pass**
- Exhaustive recovery of every rare display-name or outside-list pause character once the main phone and multi-part paths are solid

## 7. Learning path
1. Widen the MOC detector (alias set + direction + wrapper implication) so more records enter the pipeline.
2. Replace the phone helpers with a single normaliser that covers 10-digit, SIP/tel, F filler, (0), extension and rn=.
3. Add local-offset / compact-timestamp handling and multi-part merge (earliest connect, latest release); re-measure the four lagging columns.

## 8. How this pairs with Grok_Analysis.md
- **Grok_Challenge_Overview.md** (this file) = understand the phone-company / CDR problem, the intentional switch-generation and mediation difficulties, and the experience bar.
- **Grok_Analysis.md** = understand exactly which filters and parsers cost points, the concrete before/after patterns, and the highest-impact fixes.

Read the Overview first to know *what* the week is testing; use the Analysis to fix *your* code.
