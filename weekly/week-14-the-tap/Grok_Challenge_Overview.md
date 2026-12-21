# Week 14 – The Tap: Challenge Overview

**One-sentence verdict:** High-difficulty (3–5 YoE) mobile/web event-stream normalization that forces defensive parsing of chaotic JSON, identity stitching across late sign-ins, and clock-skew correction.

## Domain & context

Analytics at a multi-platform app company receives a raw collector log: one JSON line (or occasionally a pixel GET) per user action (screen open, search, purchase, sign-in/out). The pipeline must emit exactly one clean row per real event containing canonical `event_id`, `event_name`, `event_time` (UTC), `user_id`, `device_id`, `platform`, and `app_version`. Raw inputs arrive from iOS, Android and web SDKs of many vintages; they differ in key names, casing, number formats, timestamps, identity fields and bookkeeping.

## Core data-engineering problems

1. **Canonical event names** — Map tracking-plan titles (“Application Opened”), camelCase, SCREAMING_SNAKE, synonyms (page_view, login, order_completed) and Turkish-dotted-i variants onto the eight fixed names.
2. **Platform resolution** — Prefer SDK field; fall back to OS self-names (iPhone OS, iPadOS, Android), navigator.platform strings (MacIntel, Win32, Linux armv8l) and pixel/beacon indicators, always producing ios/android/web.
3. **Event-time reconstruction** — Prefer collector received_at minus device-measured wait (sent_at − client_ts or queue_ms). Handle seconds/millis/micros/nanos, ISO text, 12-hour clocks, Buddhist/Japanese years, missing send times and clock resets.
4. **Identity stitching** — Anonymous or device-id-as-user rows must be attributed to the next real sign-in on the same device (or left null after sign-out). Retries and late uploads must not duplicate or mis-attribute.
5. **ID hygiene** — Normalize UUIDs (hyphenless, upper-case, braced), reject all-zero/advertising-limited/emulator IDs, strip thousands-separators and float/scientific-notation user ids, treat “undefined”/“anonymous” as null.
6. **Version extraction** — Pull semantic version from “3.4.1 (2041)”, “3.4.1+30401” or “v3.4.1”; ignore bare build numbers.
7. **Debug filtering & pixel lines** — Drop development builds; parse percent-encoded query-string pixel GETs that never produced JSON.
8. **Streaming memory bounds** — Hold only pending anonymous rows and compact sign-in history; emit eagerly when a nearby sign-in is already known.

## Concepts you must master

| Concept | Why it appears |
|---|---|
| Defensive string/JSON normalization | Every field arrives under multiple spellings, encodings and types |
| Temporal as-of / wait correction | Device clocks are untrusted; only the measured wait is reliable |
| Device-level identity resolution | Sign-in arrives later; prior events on the same device must be reassigned |
| Streaming state with bounded memory | Full history cannot be retained; only the current winner / next sign-in |
| Unicode & locale-aware parsing | Turkish i/I, Arabic-Indic digits, Buddhist years, 12-hour clocks |
| Deduplication by stable event_id | Retries and truncated lines must collapse to one row |

## Difficulty & experience estimate

| Artifact | Level | Estimated YoE | Rationale |
|---|---|---|---|
| Problem statement (README) | Hard | 3–5 | Dozens of intentional edge conditions spanning identity, time, encoding and platform |
| Your submission (handler.py) | Medium-Hard | 2–3 | Solid streaming identity logic and basic normalization; misses many name/platform/time/pixel variants |
| Reference solution (gold_submit.py) | Expert | 5+ | Exhaustive synonym tables, multi-calendar parsers, pixel decoding, aggressive ID cleaning |

## Skill map

- **Primary:** streaming state machines, defensive parsing, temporal correction, identity stitching
- **Secondary:** Unicode normalization, regex-heavy field extraction, memory-conscious data structures
- **Can defer:** full calendar conversion libraries, advanced HTTP log parsing (once the pixel path is understood)

## Learning path

1. Expand the event-name and platform synonym tables to cover every tracking-plan and OS self-name listed in the README.
2. Add queue_ms wait handling and richer timestamp parsers (12-hour, extra calendars, pixel lines).
3. Harden user/device ID cleaning for float/scientific/thousands-separator and limited-ad-tracking cases, then re-score.

## How this pairs with Grok_Analysis.md

Grok_Analysis.md walks through the concrete bugs in handler.py versus gold_submit.py (missing synonym maps, incomplete wait logic, weak pixel/ID handling) with before/after snippets and example inputs. This overview explains why those bugs matter in the domain and what concepts to master next.
