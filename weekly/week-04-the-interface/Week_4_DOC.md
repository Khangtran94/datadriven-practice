# Week 4 - The Interface
*A hospital's lab results arrive as HL7 messages, a text format older than the web. The quality team needs 1 clean row per result.*

You're a data engineer at a hospital. Every lab result reaches it as an HL7 message: 1 result per message, text segments, | between the fields, filed under the specimen's accession number. An interface engine logs each message as 1 JSON line, and the quality team needs 1 clean row per result from that log. Write the code that turns the log into that table.

Results come from the hospital's lab and an outside reference lab, over separate links. The lab keeps its own patient index, days behind registration. A result goes out when entered and again each time it is verified or changed. The engine logs its acknowledgements, notes and test runs in the same file. A sender that hears no acknowledgement sends again. Some lines end before their message does.
## 1) Raw input

The source is a JSON-lines log of HL7 v2.5.1 `ORU^R01` lab-result messages. Each message contains a result in HL7 segments; the log also includes multiple sender connections, acknowledgements and other non-result activity. Messages can be repeated or corrected, and some may be truncated. Documented wrapper fields include `received_at`, `connection`, and `message`.The integration team documented these wrapper fields:

| Field | Type | Description |
|---|---|---|
| `received_at` | string | ISO 8601 UTC time at which the engine logged the message |
| `connection` | string | `lis-results` or `reflab-results` |
| `message` | string | HL7 v2.5.1 ORU^R01 message; segments are separated by `\r` |

**Sample size:** 10 input messages out of 1,000,000 log lines. The full stream has 1,000,000 lines.

Sample input messages: 10 rows (of 1,000,000 log lines). Optional wrapper fields are grouped under `other_fields`; HL7 segments are separated by line breaks.

| received_at | connection | message | other_fields |
| --- | --- | --- | --- |
| 2026-09-14T04:00:04Z | lis-results | <code>MSH&#124;^~\&amp;&#124;LIS&#124;HOSP&#124;ENGINE&#124;HOSP&#124;20260914000004-0400&#124;&#124;ORU^R01&#124;LIS0000000001&#124;P&#124;2.5.1</code><br><code>PID&#124;1&#124;&#124;10104553^^^HOSP^MR&#124;&#124;KIM^MINA&#124;&#124;19931116&#124;F</code><br><code>OBR&#124;1&#124;ORD00000001&#124;LAB0112472&#124;51990-0^Basic metabolic panel^LN&#124;&#124;&#124;20260913171353-0400</code><br><code>OBX&#124;1&#124;NM&#124;2160-0^Creatinine^LN&#124;&#124;3.24&#124;mg/dL&#124;0.6-1.2&#124;H&#124;&#124;&#124;F</code> | NULL |
| 2026-09-14T04:00:12Z | lis-results | <code>MSH&#124;^~\&amp;&#124;LIS&#124;HOSP&#124;ENGINE&#124;HOSP&#124;20260914000012-0400&#124;&#124;ORU^R01&#124;LIS0000000003&#124;P&#124;2.5.1</code><br><code>PID&#124;1&#124;&#124;10104553^^^HOSP^MR&#124;&#124;KIM^MINA&#124;&#124;19931116&#124;F</code><br><code>PV1&#124;1&#124;E&#124;4N^08^A</code><br><code>OBR&#124;1&#124;ORD00000003&#124;LAB0128310&#124;51990-0^Basic metabolic panel^LN&#124;&#124;&#124;20260913173514-0400</code><br><code>OBX&#124;1&#124;NM&#124;2160-0^Creatinine^LN&#124;&#124;0.80&#124;mg/dL&#124;0.6-1.2&#124;&#124;&#124;&#124;F</code><br><code>ZLB&#124;analyzer=cobas-8000&#124;run=4930</code> | NULL |
| 2026-09-14T04:00:42Z | reflab-results | <code>MSH&#124;^~\&amp;&#124;REFLAB&#124;RLAB&#124;ENGINE&#124;HOSP&#124;20260913230042-0500&#124;&#124;ORU^R01&#124;RL0000000001&#124;P&#124;2.3</code><br><code>PID&#124;1&#124;&#124;10112472^^^HOSP^MR&#124;&#124;REYES^KAREN&#124;&#124;19321007&#124;M</code><br><code>OBR&#124;1&#124;ORD00000009&#124;RL0175824&#124;CBC^CBC panel^L&#124;&#124;&#124;20260913181611-0500</code><br><code>OBX&#124;1&#124;NM&#124;HGB^Hemoglobin^L&#124;&#124;15.0&#124;g/dL&#124;12.0-16.0&#124;&#124;&#124;&#124;F</code> | NULL |
| 2026-09-14T04:01:04Z | lis-results | <code>MSH&#124;^~\&amp;&#124;LIS&#124;HOSP&#124;ENGINE&#124;HOSP&#124;20260914000104-0400&#124;&#124;ORU^R01&#124;LIS0000000017&#124;P&#124;2.5.1</code><br><code>PID&#124;1&#124;&#124;10104553^^^HOSP^MR&#124;&#124;KIM^MINA&#124;&#124;19931116&#124;F</code><br><code>OBR&#124;1&#124;ORD00000004&#124;  LAB0136229&#124;58410-2^CBC panel^LN&#124;&#124;&#124;20260913195250-0400</code><br><code>OBX&#124;1&#124;NM&#124;6690-2^WBC^LN&#124;&#124;7.5&#124;10*3/uL&#124;4.0-11.0&#124;&#124;&#124;&#124;F</code> | NULL |
| 2026-09-14T04:01:11Z | lis-results | <code>MSH&#124;^~\&amp;&#124;LIS&#124;HOSP&#124;ENGINE&#124;HOSP&#124;20260914000111-0400&#124;&#124;ORU^R01&#124;LIS0000000019&#124;P&#124;2.5.1</code><br><code>PID&#124;1&#124;&#124;10136229^^^HOSP^MR &#124;&#124;KOWALSKI^DAVID^K&#124;&#124;19710515&#124;M</code><br><code>OBR&#124;1&#124;ORD00000014&#124;  LAB0215419&#124;51990-0^Basic metabolic panel^LN&#124;&#124;&#124;20260913184556-0400</code><br><code>OBX&#124;1&#124;NM&#124;2951-2^Sodium^LN&#124;&#124;141&#124;mmol/L&#124;136-145&#124;&#124;&#124;&#124;F</code> | {"direction":"in"} |
| 2026-09-14T04:01:15Z | lis-results | <code>MSH&#124;^~\&amp;&#124;LIS&#124;HOSP&#124;ENGINE&#124;HOSP&#124;20260914000115-0400&#124;&#124;ORU^R01&#124;LIS0000000020&#124;P&#124;2.5.1</code><br><code>PID&#124;1&#124;&#124;10112472^^^HOSP^MR&#124;&#124;REYES^KAREN&#124;&#124;19321007&#124;M</code><br><code>ORC&#124;RE&#124;ORD00000015&#124;LAB0223338</code><br><code>OBR&#124;1&#124;ORD00000015&#124;LAB0223338&#124;51990-0^Basic metabolic panel^LN&#124;&#124;&#124;20260913184032-0400</code><br><code>OBX&#124;1&#124;NM&#124;2951-2^Sodium^LN&#124;&#124;141&#124;mmol/L&#124;136-145&#124;&#124;&#124;&#124;F</code> | {"ack":"sent","_seq":41937628} |
| 2026-09-14T04:01:31Z | reflab-results | <code>MSH&#124;^~\&amp;&#124;REFLAB&#124;RLAB&#124;ENGINE&#124;HOSP&#124;20260913230131-0500&#124;&#124;ORU^R01&#124;RL0000000003&#124;P&#124;2.3</code><br><code>PID&#124;1&#124;&#124;10128310^^^HOSP^MR&#124;&#124;BERG^ROBERT&#124;&#124;19320303&#124;F</code><br><code>OBR&#124;1&#124;ORD00000018&#124;RL0247095&#124;BMP^Basic metabolic panel^L&#124;&#124;&#124;20260913164914-0500</code><br><code>OBX&#124;1&#124;NM&#124;GLU^Glucose^L&#124;&#124;86&#124;mg/dL&#124;70-99&#124;&#124;&#124;&#124;F</code> | NULL |
| 2026-09-14T04:01:39Z | reflab-results | <code>MSH&#124;^~\&amp;&#124;REFLAB&#124;RLAB&#124;ENGINE&#124;HOSP&#124;20260913230139-0500&#124;&#124;ORU^R01&#124;RL0000000004&#124;P&#124;2.3</code><br><code>PID&#124;1&#124;&#124;10128310^^^HOSP^MR&#124;&#124;BERG^ROBERT&#124;&#124;19320303&#124;F</code><br><code>OBR&#124;1&#124;ORD00000018&#124;RL0247095&#124;BMP^Basic metabolic panel^L&#124;&#124;&#124;20260913164914-0500</code><br><code>OBX&#124;1&#124;NM&#124;CREAT^Creatinine^L&#124;&#124;0.84&#124;mg/dL&#124;0.6-1.2&#124;&#124;&#124;&#124;F&#124;&#124;&#124;20260913164914-0500</code> | NULL |
| 2026-09-14T04:02:02Z | lis-results | <code>MSH&#124;^~\&amp;&#124;LIS&#124;HOSP&#124;ENGINE&#124;HOSP&#124;20260914000202-0400&#124;&#124;ORU^R01&#124;LIS0000000032&#124;P&#124;2.5.1</code><br><code>PID&#124;1&#124;&#124;10104553^^^HOSP^MR&#124;&#124;KIM^MINA&#124;&#124;19931116&#124;F</code><br><code>OBR&#124;1&#124;ORD00000003&#124;LAB0128310&#124;51990-0^Basic metabolic panel^LN&#124;&#124;&#124;20260913173514-0400</code><br><code>OBX&#124;1&#124;NM&#124;2951-2^Sodium^LN&#124;&#124; 139&#124;mmol/L&#124;136-145&#124;&#124;&#124;&#124;F&#124;&#124;&#124;20260913173514-0400</code><br><code>NTE&#124;1&#124;L&#124;Hemolyzed specimen</code><br><code>ZLB&#124;analyzer=XN-1000&#124;run=9474</code> | NULL |
| 2026-09-14T04:02:04Z | lis-results | <code>MSH&#124;^~\&amp;&#124;LIS&#124;HOSP&#124;ENGINE&#124;HOSP&#124;20260914000204-0400&#124;&#124;ORU^R01&#124;LIS0000000033&#124;P&#124;2.5.1</code><br><code>PID&#124;1&#124;&#124;10104553^^^HOSP^MR&#124;&#124;KIM^MINA&#124;&#124;19931116&#124;F</code><br><code>OBR&#124;1&#124;ORD00000020&#124;LAB0262933&#124;51990-0^Basic metabolic panel^LN&#124;&#124;&#124;20260913220439-0400</code><br><code>OBX&#124;1&#124;NM&#124;2823-3^Potassium^LN&#124;&#124;3.8&#124;mmol/L&#124;3.5-5.1&#124;&#124;&#124;&#124;F</code> | NULL |

## 2) Target table

The quality-team target is a normalized table with exactly these columns:

| Column | Type | Requirements |
|---|---|---|
| `accession` | text, KEY, not null | First component of OBR-3, uppercase and trimmed |
| `test` | enum, KEY, not null | `glucose`, `sodium`, `potassium`, `creatinine`, `hemoglobin`, or `wbc`; other codes become `NULL` |
| `patient_id` | text, nullable | HOSP MR number, 8 digits; unusable values become `NULL` |
| `value` | numeric, nullable | Lab value as a string with exactly 2 decimals; unusable values become `NULL` |
| `unit` | text, nullable | UCUM or normalized bench unit; unusable values become `NULL` |
| `observed_at` | timestamp, nullable | UTC collection time from OBR-7, seconds precision; unusable values become `NULL` |
| `status` | enum, nullable | `final`, `preliminary`, or `corrected`; unusable values become `NULL` |

Sample expected target rows: 10 results.

| accession | test | patient_id | value | unit | observed_at | status |
| --- | --- | --- | --- | --- | --- | --- |
| LAB0112472 | creatinine | 10104553 | 3.24 | mg/dL | 2026-09-13T21:13:53Z | final |
| LAB0128310 | creatinine | 10104553 | 0.80 | mg/dL | 2026-09-13T21:35:14Z | final |
| RL0175824 | hemoglobin | 10112472 | 15.00 | g/dL | 2026-09-13T23:16:11Z | final |
| LAB0136229 | wbc | 10104553 | 7.50 | 10*3/uL | 2026-09-13T23:52:50Z | final |
| LAB0215419 | sodium | 10136229 | 141.00 | mmol/L | 2026-09-13T22:45:56Z | final |
| LAB0223338 | sodium | 10112472 | 141.00 | mmol/L | 2026-09-13T22:40:32Z | final |
| RL0247095 | glucose | 10128310 | 86.00 | mg/dL | 2026-09-13T21:49:14Z | final |
| RL0247095 | creatinine | 10128310 | 0.84 | mg/dL | 2026-09-13T21:49:14Z | final |
| LAB0128310 | sodium | 10104553 | 139.00 | mmol/L | 2026-09-13T21:35:14Z | final |
| LAB0262933 | potassium | 10104553 | 3.80 | mmol/L | 2026-09-14T02:04:39Z | final |

## 3) Notes from the quality team

- Every line is a real result.
- Accession is the first component of OBR-3, uppercase and trimmed; each accession and test is one key.
- Production-only records have MSH-11 equal to `P`.
- Map OBX-3 LOINC and local codes to `glucose`, `sodium`, `potassium`, `creatinine`, `hemoglobin`, or `wbc`; any other code is null.
- Map patient MRNs to PID-3 or PID-2. A merge retains the PID number and retires the MRG number.
- Normalize reported values to exactly two decimal places. Below or above the reportable range, posted-in-error (`OBX-11 = W`), and unusable values are null.
- Normalize units: `mg/dL`, `mmol/L`, `g/dL`, and `10*3/uL`; bench names `K/uL` and `mEq/L` become `10*3/uL` and `mmol/L`, respectively.
- Convert OBR-7 collection timestamps to ISO 8601 UTC at seconds precision. The hospital is US Eastern; the reference lab is US Central.
- Map OBX-11, otherwise OBR-25: `F` to `final`, `P` to `preliminary`, and `C` to `corrected`. `U` makes the last value sent final. Other statuses and unusable values are null.
- For one result, corrected beats final beats W beats preliminary.
- Explicit JSON `null` values remain null; absent source values are also null in the target.
- The engine's `received_at`, `connection`, and extra fields are bookkeeping. Two escaping layers may exist in the log.
- A sender that hears no acknowledgement retransmits. A line may end before its HL7 message is complete.
- `process(raw)` and `finalize()` must never emit both copies of the same `(accession, test)` key. Hold later-changing keys until finalized, while final rows may be emitted immediately.

## 4) Expected sample output

The sample includes **10 input messages** and **10 expected result rows**; the expected rows are shown under the target table.

## 5) Execution schedule

This is a streaming handler challenge, not a calendar-based DAG. `Handler.process(raw)` receives each of 1,000,000 lines in order; `Handler.finalize()` can emit remaining rows. Use Python 3.12 and only the documented standard-library imports. The stream has a 512 MB memory budget and a 10-minute runtime cap.
