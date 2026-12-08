# Plan: Sovereign Tagger Sentinel (find-only v1)

Status: DRAFT — awaiting spec approval (Build gate). Written 11
November 2026, after Glenn asked for Sentinel to be specced,
blueprinted, and PR'd, and after the three other plans (pCloud,
Ghost ↔ Sentinel, more GhostBrain) were written and pushed.
Spec: `spec/sentinel.md` (624 lines, 11 Nov 2026). Intent:
`intent/sentinel.md` (policy locked 11 Nov 2026, Q1–Q7; hub /
mission-contract outcome removed the same day).
No implementation is authorized by this plan alone; approval of
the spec authorizes implementation, task by task, with review
per `review/REVIEW.md`. Repo law: stage by explicit path,
approval before commit/push, `main` only.
Base repo: GhostMan612/sovereign_tagger, main `b8fdbe6`
(10 Nov 2026, Phases 0–36). All reuse points below were verified
against that HEAD 11 Nov 2026: `TitleCleaner.buildFileName` /
`sanitizeFileName` (`lib/core/title_cleaner.dart`),
`TagIO.read` / `verify` (`lib/core/tag_io.dart`),
`StorageClient.queryAudio` / `overwriteOriginal` /
`exportTextToDownloads` / `loadArtwork`
(`lib/core/storage_client.dart`), Pipeline 80% gate and REVIEW
(`lib/tabs/tab_pipeline.dart:42,233`), `TabLibrary._scan`
(`lib/tabs/tab_library.dart`), sidecar lyrics
(`lib/services/ghost_vector_index.dart`), forensics probes
(`lib/core/media_forensics.dart`).

## Acceptance criteria

- A1 — A scan runs end to end on device, batched, with progress
  and cancel, and resumes from the last completed batch after a
  cancel. No file is renamed or retagged by the scan itself
  (mtimes / hashes unchanged before and after).
- A2 — The hit-list JSON is valid, re-loads, and every hit
  carries the issue codes, tag snapshot, and status from
  spec §7. A file with zero issues is not a hit.
- A3 — The expected name is computed exactly per spec §2.1–§2.4
  for the fixture set in §12 of the spec (complete, missing
  each field, feat in ARTIST, feat in TITLE, no track,
  colliding names, unwritable format). The middle dot `·`
  (U+00B7) survives sanitisation; the bullet `•` (U+2022)
  never appears in an expected name.
- A4 — Opening a hit in Forge shows the Sentinel expected name
  prefilled; sending hits to Pipeline respects the 80%
  confidence gate and REVIEW below it.
- A5 — A file marked uncompletable is not re-flagged on later
  scans, and the mark clears when its tags change.
- A6 — `flutter analyze --no-pub` clean on the host gate;
  device smoke on the Moto G passes per S11.

## Task order

### S1 — Policy engine, pure (spec §2, §3; slice 1)
Files: `lib/core/sentinel_policy.dart` (new),
`lib/core/sentinel_names.dart` (new, formal-name exception
list as data, seeded in this task from Glenn's library —
McDonald, DMX, AC/DC, plus the names the plan author finds
in the fixture set).
- Pure Dart, no Android calls, no I/O:
  `expectedFileName(tags)`, `audit(tags, displayName)` →
  issue codes, `titleCase(text)`, `splitFeaturedArtists(artist)`,
  `canonicalFeat(names)`, the closed small-word list
  (`a, an, the, and, but, or, nor, for, of, to, in, on, at,
  by, with, from, as, per, vs`), the formal-name list.
- Feat parsing recognises `feat.`, `feat`, `ft.`, `ft`,
  `featuring`, bracketed or bare, case-insensitive, and
  `&` / `,` / `and` / `x` / `with` inside a feat clause —
  but never treats an `&` in a main artist name as a feat
  separator without a preceding `feat`/`ft.` marker.
- Version/noise stripping for the filename only (§2.4);
  tags are never stripped.
- Done when: A3 passes against the fixture set, including
  the feat edge cases (`&` in a duo's name, `x` as a
  collaborator marker, mixed separators).
- Proof: A3. This is the one file that can be unit-tested
  in isolation — see Risks on the zero-test-suite rule.

### S2 — Scanner: Tier 0 → Tier 1 → Tier 2 (spec §4; slice 1)
Files: `lib/core/sentinel_scanner.dart` (new).
- Tier 0: `StorageClient.queryAudio()` triage. Tier 1:
  `TagIO.read(path, withArtwork: false)` verdict for every
  candidate, plus a 5% sample (minimum 20 files) of Tier
  0-clean files (§4.4). Tier 2: artwork presence (no full
  base64) and lyrics (embedded or sidecar `.lrc`/`.txt`
  via the `GhostVectorIndex._readSidecarLyrics` pattern)
  for candidates only.
- `TagIO.read` returning `{}` is `UNREADABLE_TAGS`, never
  "missing everything". A file with no usable path is
  `UNREADABLE_TAGS` with reason `NO_FILE_PATH`, never
  silently skipped.
- Batches (start at 10 files per batch, yield between
  batches), progress callback (scanned / total / hits),
  cancel, resume from the last completed batch. Incremental:
  unchanged fingerprints with status `resolved` /
  `ignored` / `uncompletable` are skipped unless a full
  rescan is forced. Never runs while a Forge save, Pipeline
  batch, or FFmpeg job is running; unload EmbeddingGemma
  first if RAM is low (existing `ModelLifecycle` /
  `beforeExecuteHook` pattern).
- Done when: A1 passes on a real library subset on device,
  and the scan summary reports sample size and sample-hit
  rate.
- Proof: A1, A2.

### S3 — Hit-list store (spec §7; slice 1)
Files: `lib/services/sentinel_store.dart` (new).
- `sentinel_hits.json`, `schemaVersion: 1`, atomically
  written (`.part`, verify, rename — the `EmbeddingModel`
  pattern), in app-private storage next to
  `ghost_vectors.bin`. No new database dependency; the repo
  has no SQLite dependency and adding one for this would be
  overkill.
- Record shape per spec §7 (id, uri, path, size, dateAdded,
  displayName, expectedName, issues, severity, tagSnapshot,
  evidence, status, statusReason, firstSeen, lastSeen,
  scanId). Statuses: `open` → `in_forge` / `in_pipeline` →
  `resolved` | `ignored` | `uncompletable` | `stale`.
  `resolved` / `ignored` / `uncompletable` are sticky until
  the fingerprint changes. A file that disappears from
  MediaStore becomes `stale` and is pruned on the next scan
  — never silently deleted mid-scan.
- Upsert per batch (stream batches through, persist per
  batch — never hold all tag maps in RAM).
- Done when: A2 passes, including a kill-and-reload of the
  app between scan and list.
- Proof: A2.

### S4 — Hit-list UI, minimal (spec §8; slice 1)
Files: `lib/screens/sentinel_screen.dart` (new),
`lib/tabs/tab_library.dart` (entry point only — no change
to `_scan` itself).
- A dedicated screen by default (the hit-list is a work
  queue, not a browse view): run a scan, list hits with
  counts by issue / severity, per-hit "Open in Forge".
  Full filters and per-hit actions (ignore, mark
  uncompletable, rescan-one, send to Pipeline, album
  grouping) belong to slice 2 (S5), not here — keep S4 to
  scan + list + open-in-Forge, or S4 will swallow S5.
- Done when: a scan started from the screen lists real hits
  on device, and tapping a hit opens it in Forge.
- Proof: A1, A4 (partial).

### S5 — Work the list (spec §5, §8; slice 2)
Files: `lib/screens/sentinel_screen.dart`,
`lib/tabs/tab_pipeline.dart` (Pipeline may set
`uncompletable` on no-match), `lib/tabs/tab_forge.dart`
(accept a Sentinel hit as a `ForgeRequest` with the
expected name prefilled — no change to the save / verify
path).
- Filters by issue / severity / status; per-hit actions:
  Open in Forge, Send to Pipeline, Mark uncompletable
  (with reason), Ignore (with reason, reversible), Rescan
  one file. Album grouping if cheap (the hit-list already
  carries ALBUM — a UI grouping, not a new scan).
- Forge handoff: working copy → `TagIO.write` →
  `TagIO.verify` read-back → `StorageClient.overwriteOriginal`
  with the single write-access prompt; the displayName passed
  is the Sentinel expected name. Pipeline handoff: existing
  classification and 80% gate, REVIEW below it.
- Done when: A4 and A5 pass on device, end to end, from the
  hit-list.
- Proof: A4, A5.

### S6 — Policy migration, deliberate and separate (slice 2b)
Files: `lib/core/title_cleaner.dart` (ADD a Sentinel builder
— `buildSentinelFileName`, or extend `buildFileName` with a
named policy parameter; decide at build time),
`lib/tabs/tab_pipeline.dart` (rename toggle label and the
rename-step call), `lib/tabs/tab_forge.dart` (auto-name),
Grabber call sites, `lib/services/ghost_brain.dart`
(GhostBrain's "AUTO NAME FROM TAGS builds 'NN - Artist -
Title'" copy).
- Do NOT change the existing `buildFileName` output in
  place: Grabber, Forge, and Pipeline all call it, and
  changing it silently changes every new download's name.
  The migration is a deliberate, separately verified step.
  Existing files are NOT renamed by the migration; only
  Sentinel hits (and new saves) use the new form, until
  Glenn decides otherwise.
- Done when: new downloads, Forge auto-name, and Pipeline
  rename all produce `TT - Album Artist · Title.ext`, and
  GhostBrain copy matches. Verified separately from S5.
- Proof: A3 (applied to new saves), device smoke notes.

### S7 — Local export, optional (slice 3)
Files: `lib/services/sentinel_store.dart` (export only),
`lib/screens/sentinel_screen.dart` (one button).
- Export `sentinel_hits.json` to Downloads via the existing
  `StorageClient.exportTextToDownloads`, for Glenn's own
  review. This is a local file for a human, not a handoff
  to another device. If Glenn does not want it, S7 is
  dropped, not built — record the decision in the review.
- Done when: the exported file matches the on-device store
  exactly.
- Proof: A2 (partial).

### S8 — Embeddings + Ghost (slice 4; depends on plan/ghost-sentinel.md)
Files: `lib/services/ghost_vector_index.dart` (consumer side
only), `lib/services/ghost_brain.dart` (consumer side only),
`lib/core/sentinel_scanner.dart` (fuzzy-match proposal path).
- Fuzzy-match proposals for untagged (GHOST) files against
  the existing `GhostVectorIndex`, reusing the shipped
  EmbeddingGemma-300M bridge — as a *proposal* in Forge,
  never as an auto-fix. No second embedding service.
- Ghost read-only answers from the hit-list store ("What
  needs fixing?") via the Ghost ↔ Sentinel plan's world
  methods — do not build a second Ghost ↔ Sentinel bridge
  here; this task consumes that plan's T2.
- Done when: a GHOST file gets a proposal in Forge with a
  confidence shown, and Ghost answers a library-health
  question from the store.
- Proof: A4 (partial). This task is last among feature tasks
  because it depends on two other plans.

### S9 — README and blueprint accuracy (blueprint it)
Files: `README.md`, `.blueprints/CURRENT_STATE.md`,
`SESSION_HANDOFF.md`, `ROADMAP.md`,
`.blueprints/BLUEPRINTS.md` (new Sentinel section + gotchas
if any are found during S1–S8), `.blueprints/ARCHITECTURE.md`
(only if Sentinel adds a subsystem — it does not add a new
subsystem in v1; it is a Library/Forge/Pipeline capability,
record it as such, do not invent a tenth subsystem).
- This is the "blueprint it" step Glenn asked for: Sentinel
  enters the repo's own blueprint set, not just the artifact
  chain. README gains its Sentinel section only when slice 1
  is device-verified, not before.
- Done when: README and blueprints match what S11 actually
  proved, and the chain-consistency check passes (every spec
  requirement traces to a task and a test/device check).

### S10 — Host verification gate
- Run on Glenn's host: `flutter analyze --no-pub`, `flutter test`
  (where tests exist). Fix failures in the same change; do not
  merge with a red gate.
- CI note: the Dart workflow is red at dependency install since
  25 October 2026 (pre-existing), and Dart CI failed on main at
  `b8fdbe6` on 11 Nov 2026 (build job died in 11 seconds) — the
  same pre-existing failure, not new breakage. The host gate
  above is authoritative; do not treat a red CI run as this
  change's failure, and do not merge on CI status alone.
- Chain-consistency check: every spec requirement traces to a
  task and a test/device check; no orphan tasks.

### S11 — Moto G device smoke test (closes the device-proof rule)
- Fresh install/upgrade on the Moto G (ARM64): run a scan on
  a real library subset; confirm counts, cancel, resume, and
  that opening a hit in Forge shows the expected name;
  confirm no file was renamed or retagged by the scan itself
  (check mtimes / hashes before and after); mark a file
  uncompletable and confirm it is not re-flagged on the next
  scan; run the S6 migration checks on a new download, a
  Forge auto-name, and a Pipeline rename.
- Record results (pass/fail per criterion, device, build) in
  the PR or in `.blueprints/` verification notes. A code
  review alone does not close this task.

## Order-of-work notes

- S1 before S2: the scanner judges by the policy engine; a
  scanner built before the policy is frozen will be rewritten.
- S1–S4 are slice 1, in order, and slice 1 is the only slice
  this plan promises first. S5, S6, S7, S8 follow in that
  order. S6 is deliberately separate from S5 — do not fold
  the migration silently into "work the list".
- S8 depends on plan/ghost-sentinel.md T2 (world methods).
  If that plan slips, S8 waits; S1–S7 do not.
- If any task's diff grows past one reviewable change, split
  it; do not bundle the policy engine, the scanner, and the
  UI into one diff.
- PR shape (Glenn's instruction, 11 Nov 2026): Sentinel
  lands as PR(s) for review on mobile, not as a direct push
  to main. Slice 1 (S1–S4 + S9–S11) is the first PR. S5–S8
  are follow-up PRs, one per slice, each with its own device
  smoke. The artifact-chain docs for Sentinel were already
  pushed to main in commit `898eefc`; the code PRs branch
  from that main.

## Risks carried into the build

- MediaStore `DATA` may be empty on newer Android — a file
  with no usable path is `UNREADABLE_TAGS` (`NO_FILE_PATH`)
  until a uri-based read path exists. That fallback is
  unscoped; do not invent it inside S2.
- TagIO cost on large libraries — jaudiotagger per-file reads
  are the scan's bottleneck; batch size and sampling (§4.4)
  are the mitigations, and S11 must measure them on device
  rather than assume.
- Feat parsing edge cases — `&` in a duo's name, `x` as a
  collaborator marker, multiple feats with mixed separators.
  S1's fixture set must cover these before slice 1 is called
  done.
- "All fields must-have" is strict — a much-loved track with
  no YEAR and no GENRE anywhere online will sit in the
  hit-list until it is marked uncompletable. S5's
  mark-uncompletable must be one tap, or the hit-list will
  feel like nagging.
- The zero-test-suite rule (Phase 13, parked 1 Oct 2026 —
  "zero test suite until every feature is built out") means
  S1's pure-policy testability may need a host check outside
  `test/` rather than a `test/` file. Do not create `test/`
  unilaterally — ask Glenn first, as the spec already records.
- Slice 2b migration risk — changing the canonical filename
  form changes every new download's name. S6 is separate
  for exactly this reason.
