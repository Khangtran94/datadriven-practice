## 1) Raw input

The stream contains 1,000,000 JSON-line interface-engine records. Each record wraps one HL7 ORU^R01 laboratory message. The sample below contains 10 records. The integration team documented these wrapper fields:

| Field | Type | Description |
|---|---|---|
| `received_at` | string | ISO 8601 UTC time at which the engine logged the message |
| `connection` | string | `lis-results` or `reflab-results` |
| `message` | string | HL7 v2.5.1 ORU^R01 message; segments are separated by `\r` |

Extra fields `direction`, `ack`, and `_seq` are engine bookkeeping. Segment contents are preserved in the `message` column below.

In the sample table, `*not present*` distinguishes an absent JSON key from `NULL`, an explicitly present JSON null.

| line | received_at | connection | direction | ack | _seq | message |
|---:|---|---|---|---|---:|---|
| 1 | `2026-09-14T04:00:04Z` | `lis-results` | *not present* | *not present* | *not present* | `MSH\|^~\&\|LIS\|HOSP\|ENGINE\|HOSP\|20260914000004-0400\|\|ORU^R01\|LIS0000000001\|P\|2.5.1\rPID\|1\|\|10104553^^^HOSP^MR\|\|KIM^MINA\|\|19931116\|F\rOBR\|1\|ORD00000001\|LAB0112472\|51990-0^Basic metabolic panel^LN\|\|\|20260913171353-0400\rOBX\|1\|NM\|2160-0^Creatinine^LN\|\|3.24\|mg/dL\|0.6-1.2\|H\|\|\|F` |
| 2 | `2026-09-14T04:00:12Z` | `lis-results` | *not present* | *not present* | *not present* | `MSH\|^~\&\|LIS\|HOSP\|ENGINE\|HOSP\|20260914000012-0400\|\|ORU^R01\|LIS0000000003\|P\|2.5.1\rPID\|1\|\|10104553^^^HOSP^MR\|\|KIM^MINA\|\|19931116\|F\rPV1\|1\|E\|4N^08^A\rOBR\|1\|ORD00000003\|LAB0128310\|51990-0^Basic metabolic panel^LN\|\|\|20260913173514-0400\rOBX\|1\|NM\|2160-0^Creatinine^LN\|\|0.80\|mg/dL\|0.6-1.2\|\|\|\|F\rZLB\|analyzer=cobas-8000\|run=4930` |
| 3 | `2026-09-14T04:00:42Z` | `reflab-results` | *not present* | *not present* | *not present* | `MSH\|^~\&\|REFLAB\|RLAB\|ENGINE\|HOSP\|20260913230042-0500\|\|ORU^R01\|RL0000000001\|P\|2.3\rPID\|1\|\|10112472^^^HOSP^MR\|\|REYES^KAREN\|\|19321007\|M\rOBR\|1\|ORD00000009\|RL0175824\|CBC^CBC panel^L\|\|\|20260913181611-0500\rOBX\|1\|NM\|HGB^Hemoglobin^L\|\|15.0\|g/dL\|12.0-16.0\|\|\|\|F` |
| 4 | `2026-09-14T04:01:04Z` | `lis-results` | *not present* | *not present* | *not present* | `MSH\|^~\&\|LIS\|HOSP\|ENGINE\|HOSP\|20260914000104-0400\|\|ORU^R01\|LIS0000000017\|P\|2.5.1\rPID\|1\|\|10104553^^^HOSP^MR\|\|KIM^MINA\|\|19931116\|F\rOBR\|1\|ORD00000004\|  LAB0136229\|58410-2^CBC panel^LN\|\|\|20260913195250-0400\rOBX\|1\|NM\|6690-2^WBC^LN\|\|7.5\|10*3/uL\|4.0-11.0\|\|\|\|F` |
| 5 | `2026-09-14T04:01:11Z` | `lis-results` | `in` | *not present* | *not present* | `MSH\|^~\&\|LIS\|HOSP\|ENGINE\|HOSP\|20260914000111-0400\|\|ORU^R01\|LIS0000000019\|P\|2.5.1\rPID\|1\|\|10136229^^^HOSP^MR \|\|KOWALSKI^DAVID^K\|\|19710515\|M\rOBR\|1\|ORD00000014\|  LAB0215419\|51990-0^Basic metabolic panel^LN\|\|\|20260913184556-0400\rOBX\|1\|NM\|2951-2^Sodium^LN\|\|141\|mmol/L\|136-145\|\|\|\|F` |
| 6 | `2026-09-14T04:01:15Z` | `lis-results` | *not present* | `sent` | `41937628` | `MSH\|^~\&\|LIS\|HOSP\|ENGINE\|HOSP\|20260914000115-0400\|\|ORU^R01\|LIS0000000020\|P\|2.5.1\rPID\|1\|\|10112472^^^HOSP^MR\|\|REYES^KAREN\|\|19321007\|M\rORC\|RE\|ORD00000015\|LAB0223338\rOBR\|1\|ORD00000015\|LAB0223338\|51990-0^Basic metabolic panel^LN\|\|\|20260913184032-0400\rOBX\|1\|NM\|2951-2^Sodium^LN\|\|141\|mmol/L\|136-145\|\|\|\|F` |
| 7 | `2026-09-14T04:01:31Z` | `reflab-results` | *not present* | *not present* | *not present* | `MSH\|^~\&\|REFLAB\|RLAB\|ENGINE\|HOSP\|20260913230131-0500\|\|ORU^R01\|RL0000000003\|P\|2.3\rPID\|1\|\|10128310^^^HOSP^MR\|\|BERG^ROBERT\|\|19320303\|F\rOBR\|1\|ORD00000018\|RL0247095\|BMP^Basic metabolic panel^L\|\|\|20260913164914-0500\rOBX\|1\|NM\|GLU^Glucose^L\|\|86\|mg/dL\|70-99\|\|\|\|F` |
| 8 | `2026-09-14T04:01:39Z` | `reflab-results` | *not present* | *not present* | *not present* | `MSH\|^~\&\|REFLAB\|RLAB\|ENGINE\|HOSP\|20260913230139-0500\|\|ORU^R01\|RL0000000004\|P\|2.3\rPID\|1\|\|10128310^^^HOSP^MR\|\|BERG^ROBERT\|\|19320303\|F\rOBR\|1\|ORD00000018\|RL0247095\|BMP^Basic metabolic panel^L\|\|\|20260913164914-0500\rOBX\|1\|NM\|CREAT^Creatinine^L\|\|0.84\|mg/dL\|0.6-1.2\|\|\|\|F\|\|\|20260913164914-0500` |
| 9 | `2026-09-14T04:02:02Z` | `lis-results` | *not present* | *not present* | *not present* | `MSH\|^~\&\|LIS\|HOSP\|ENGINE\|HOSP\|20260914000202-0400\|\|ORU^R01\|LIS0000000032\|P\|2.5.1\rPID\|1\|\|10104553^^^HOSP^MR\|\|KIM^MINA\|\|19931116\|F\rOBR\|1\|ORD00000003\|LAB0128310\|51990-0^Basic metabolic panel^LN\|\|\|20260913173514-0400\rOBX\|1\|NM\|2951-2^Sodium^LN\|\| 139\|mmol/L\|136-145\|\|\|\|F\|\|\|20260913173514-0400\rNTE\|1\|L\|Hemolyzed specimen\rZLB\|analyzer=XN-1000\|run=9474` |
| 10 | `2026-09-14T04:02:04Z` | `lis-results` | *not present* | *not present* | *not present* | `MSH\|^~\&\|LIS\|HOSP\|ENGINE\|HOSP\|20260914000204-0400\|\|ORU^R01\|LIS0000000033\|P\|2.5.1\rPID\|1\|\|10104553^^^HOSP^MR\|\|KIM^MINA\|\|19931116\|F\rOBR\|1\|ORD00000020\|LAB0262933\|51990-0^Basic metabolic panel^LN\|\|\|20260913220439-0400\rOBX\|1\|NM\|2823-3^Potassium^LN\|\|3.8\|mmol/L\|3.5-5.1\|\|\|\|F` |

In the raw-input table, `*not present*` means the JSON key is not present. An explicit JSON `null` would be written as `NULL`; the sample contains no explicit null values.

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

The sample contains 10 expected target rows.

| accession | test | patient_id | value | unit | observed_at | status |
|---|---|---|---|---|---|---|
| `LAB0112472` | `creatinine` | `10104553` | `3.24` | `mg/dL` | `2026-09-13T21:13:53Z` | `final` |
| `LAB0128310` | `creatinine` | `10104553` | `0.80` | `mg/dL` | `2026-09-13T21:35:14Z` | `final` |
| `RL0175824` | `hemoglobin` | `10112472` | `15.00` | `g/dL` | `2026-09-13T23:16:11Z` | `final` |
| `LAB0136229` | `wbc` | `10104553` | `7.50` | `10*3/uL` | `2026-09-13T23:52:50Z` | `final` |
| `LAB0215419` | `sodium` | `10136229` | `141.00` | `mmol/L` | `2026-09-13T22:45:56Z` | `final` |
| `LAB0223338` | `sodium` | `10112472` | `141.00` | `mmol/L` | `2026-09-13T22:40:32Z` | `final` |
| `RL0247095` | `glucose` | `10128310` | `86.00` | `mg/dL` | `2026-09-13T21:49:14Z` | `final` |
| `RL0247095` | `creatinine` | `10128310` | `0.84` | `mg/dL` | `2026-09-13T21:49:14Z` | `final` |
| `LAB0128310` | `sodium` | `10104553` | `139.00` | `mmol/L` | `2026-09-13T21:35:14Z` | `final` |
| `LAB0262933` | `potassium` | `10104553` | `3.80` | `mmol/L` | `2026-09-14T02:04:39Z` | `final` |

## 3) Notes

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

- Stream input: 10 sample HL7 wrapper records.
- Full stream: 1,000,000 lines.
- Target output: 10 sample rows.

The detailed expected rows are shown only in Section 2.

## 5) Execution schedule

| Event | UTC |
|---|---|
| Challenge drops | Mon 05 Oct 16:00 UTC |
| Submission freeze | Sun 11 Oct 16:00 UTC |
| Results post | At the freeze |
| Next drop | Mon 12 Oct 16:00 UTC |

