# QA device results — physical-device run log

One JSON file per measured run: `docs/qa/runs/<date>_<sha>.json`.
`<date>` is the UTC `YYYY-MM-DD` of the run; `<sha>` is the git SHA of the
build measured (full 40-char preferred). Never rewrite history: a run file
is written once and never edited; a re-measurement is a new file.

This log is the auditable record behind the `README.md` §8 benchmark table.
A number that has no run file here is a claim, not a measurement.

## Format — QA v1.2 M15 field list verbatim + extensions

Eight fields are the book's QA v1.2 M15 list, verbatim:
`timestamp_utc`, `suite_name`, `device_model`, `android_api`, `git_sha`,
`cold_start_ms`, `peak_rss_mb`, `status`. Three fields are Tagger
extensions, marked as such below: `schema_version`, `test`, `evidence`.
`device_serial` and `note` are optional Tagger fields.

```json
{
  "schema_version": 1,
  "timestamp_utc": "2026-12-06T11:00:00Z",
  "suite_name": "hardware-smoke",
  "test": "cold-start",
  "device_model": "Moto G (2025)",
  "device_serial": "ZT4222BMWN",
  "android_api": 36,
  "git_sha": "c381d50a3131406f86273c54ea4e0c07ac4c5c8a",
  "cold_start_ms": 812,
  "peak_rss_mb": 110,
  "status": "pass",
  "evidence": "cold start to interactive UI, timed from process start; logcat excerpt in PR #___",
  "note": ""
}
```

## Field rules

- `schema_version` (extension, required): format version; `1` for this file.
- `timestamp_utc` (v1.2, required): UTC ISO-8601 timestamp of the run.
- `suite_name` (v1.2, required): the suite, e.g. `hardware-smoke`,
  `rotation-acceptance`.
- `test` (extension, required): the specific check, e.g. `cold-start` vs
  `workbench-rotation` — `suite_name` alone cannot say what passed.
- `device_model` (v1.2, required): e.g. `Moto G (2025)`.
- `device_serial` (optional): the device serial. `ZT4222BMWN` is already in
  `COLD_START.md:28`, so recording it here is not new exposure (QA-D12).
- `android_api` (v1.2, required): e.g. `36`.
- `git_sha` (v1.2, required): the commit the measured build was made from.
- `cold_start_ms` / `peak_rss_mb` (v1.2, required for `cold-start` runs):
  measured numbers; `null` otherwise, with the reason in `note`.
- `status` (v1.2, required): `pass` | `fail` | `flaky` | `quarantined`.
  The book does not state the enum; this is the adopted set (QA D15).
- `evidence` (extension, required on `fail`): free text + PR/artifact link.
- `note` (optional): free text; used for the `null`-metric reason and for
  the template row's example marking.

## The template row

`runs/2026-12-06_example.json` is the template — values copied from the
`README.md` §8 claimed baseline, labelled `example — not a measured run`.
Its filename does not match `<date>_<sha>` (the `sha` slot literally reads
`example`) and its `git_sha` field reads `example`, so it can never be
mistaken for a run record. Do not edit it into a real run; copy it, fill in
measured values, and save it under the real `<date>_<sha>.json` name.

## Flakes and red builds

Fix or quarantine flakes within 24 h (citable from QA v1.2, M15 callout —
the flake SLA only). Red builds generally remain under D13 / QA-R1; the
book's standalone Quarantine Policy callout was not restored in v1.2, so do
not cite the book for a general red-build quarantine rule.

## How to record a run

1. Measure on the device (Moto G 2025; Blu View 5 only if QA-D14 says so).
2. Copy `runs/2026-12-06_example.json` to
   `runs/<YYYY-MM-DD>_<git-sha>.json`.
3. Fill in every required field with measured values; delete the `note`'s
   example marking; keep `status` to the enum above.
4. Commit the file. Verify it parses: `python3 -m json.tool <file>`.
