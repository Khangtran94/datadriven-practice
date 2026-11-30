# Universal Domain-Agnostic Edge-Case Discovery Framework & Meta-Prompt

## Executive Summary

When building data pipelines for technical engineering challenges across unfamiliar domains (e.g., telecom, finance, healthcare, IoT, logistics, e-commerce), missing domain-specific edge cases often leads to severe accuracy penalties. 

This guide provides a **100% domain-agnostic 5-step framework** to systematically uncover hidden constraints, structural anomalies, and edge cases on Day 1, followed by a **copy-pasteable Meta-Prompt** that prompts an AI assistant to audit any new problem specification.

---

## The 5-Step Discovery Framework

### Step 1: Spec Deconstruction & Standard Auditing
* **Identify Domain Terminology**: Scan the problem description for industry acronyms, protocols, specifications, file standards, or error codes (e.g., standard date formats, ISO codes, transmission protocols).
* **Research Standard Vulnerabilities**: Investigate how those specific industry standards fail in real-world systems (e.g., common formatting quirks, protocol headers, optional flags, legacy system wrappers).
* **Decode Implied Constraints**: Identify instructions like *"exact match"*, *"normalize"*, or *"deduplicate"*, which signal that raw data will contain duplicates, case sensitivity pitfalls, missing keys, or unexpected data types.

---

### Step 2: Audit Against the 5 Universal Data Anomaly Dimensions
Evaluate **every single target field** against these 5 structural dimensions:

1. **Representation Variants**: Can a single logical value appear in multiple data types (e.g., integer `17` vs. string `"SEVERITY_HIGH"`, boolean flags vs. integers, `MOC` vs `moCallRecord`)?
2. **Punctuation, Wrappers & Noise**: Are clean values wrapped in extra characters, protocol headers, country/exit prefixes, currency symbols, or trailing extensions?
3. **Sentinels & Fake Defaults**: What system fallback values represent `NULL` (e.g., `0`, `-1`, `1970-01-01T00:00:00Z`, `"N/A"`, `"UNKNOWN"`)?
4. **Temporal & Stream Anomalies**: Can logs arrive out of order, in partial chunks, or duplicated due to system restarts, network retries, or batch window overlaps?
5. **Schema Mismatches & Derived Fields**: Are target fields missing directly from raw records, requiring mathematical derivation or conditional logic across multiple raw attributes?

---

### Step 3: Build an Adversarial Input-to-Target Matrix
For each required output field, define:
* **Target Schema & Constraints**: Required data type, strict format, precision, and nullability.
* **Precedence Hierarchy**: When raw fields contain conflicting signals, which condition overrides another?
* **Fallback Cascade**: If raw input is missing or malformed, should the system drop the row, output `NULL`, or use a default value?

---

### Step 4: Structural Exploratory Profiling
Before writing final pipeline code, run a lightweight inspection pass over a sample of raw data:
* **Type Distribution**: Count unique data types per key across all raw records.
* **Pattern Clustering**: Group string values by structural pattern (regex) to catch unexpected prefixes, suffixes, or formatting shifts.
* **Boundary Scanning**: Scan for minimum/maximum numerical limits, sentinel values, or unexpected string values.

---

### Step 5: Synthetic Adversarial Testing
Construct test cases covering extreme boundaries, malformed inputs, out-of-order event sequences, and duplicate record keys before final execution.

---

## The Copy-Paste Meta-Prompt

Copy and paste the prompt block below directly into your AI assistant whenever starting a new data engineering challenge in any domain:

```markdown
I am starting a new data engineering challenge. Below is the problem specification and/or raw data schema for this task.

[PASTE YOUR SPEC / README / SAMPLE DATA HERE]

Act as a Principal Data Engineer and Domain Analyst. Apply a rigorous, domain-agnostic audit to help me catch 90%+ of edge cases before writing code. Perform the following analysis:

1. Spec & Domain Standards Audit:
   - Identify all domain-specific protocols, specifications, file standards, and industry acronyms mentioned or implied.
   - List the common real-world formatting quirks, legacy system artifacts, and protocol wrappers associated with these standards.

2. Field-by-Field 5-Dimension Anomaly Matrix:
   For each field required in the target output, evaluate:
   - Representation Variants (data types, text vs. numeric enums, casing).
   - Punctuation, Wrappers & Noise (prefixes, suffixes, surrounding symbols, formatting characters).
   - Sentinels & Fake Defaults (system fallbacks like 0, -1, epoch zero, "N/A" representing NULL).
   - Temporal & Stream Anomalies (out-of-order chunks, retries, duplicate keys, system restart effects).
   - Schema Mismatches & Derived Calculations (fields requiring mathematical or multi-attribute logic).

3. Precedence & Fallback Rules:
   - Map out the exact priority order when raw fields contain conflicting signals.
   - Define explicit fallback cascades for malformed, missing, or invalid values.

4. Test Case & Profiling Blueprint:
   - Provide a list of critical synthetic test cases (edge cases) I must test against my pipeline.
   - Give me a quick exploratory profiling plan to run on the raw data stream to uncover unexpected structural variations.
```
