# Spec — Beets threshold calibration for GhostBrain matching (spec only, no PR)

- **Date:** 8 Dec 2026
- **Status:** SPEC ONLY — no code built, no PR placed.
- **Source:** Beets REA pass 2, `track5-beets.md` B1–B8 (§3.1), pitfalls §5.4.
- **Tagger base verified against:** main `5368f2e2` (8 Dec 2026; PR #202 merged).

## What is already on main (verified live)

The Beets *shape* is already ported, not just spec'd:

- `lib/services/ghost_matcher.dart` — weighted `GhostDistance`
  accumulator (Beets `Distance`), music-aware `ghostStringDistance`
  (Beets `string_dist` incl. the `SD_PATTERNS` discount table),
  Levenshtein, per-penalty recommendation caps, the gap test, the
  ID-consensus fast path, and the three-layer no-match discipline.
- Thresholds keep Beets' defaults verbatim
  (`ghost_matcher.dart:80-88`): `strongRecThresh = 0.04`,
  `mediumRecThresh = 0.25`, `recGapThresh = 0.25`.
- Attribution: `LICENSES.md` row 37 (Beets, MIT, Adrian Sampson
  © 2010-2016, master `34723d8`, v2.15.0) — notice kept in the file
  header. No new attribution is owed by calibration work.

## What is NOT done, and why it is spec-only

The 0.04 / 0.25 numbers are **MusicBrainz-tuned**. Beets' own pass-2
pitfall (§5.4) says so explicitly: "Strong at distance ≤ 0.04 assumes
a curated catalog; Tagger's on-device sources will need looser
thresholds and its own calibration run — do not lift 0.04/0.25
verbatim." Tagger's sources differ from MusicBrainz lookups in every
dimension that sets the numbers: local file tags (often wrong,
incomplete, or non-canonical), on-device embedding similarity (a
different error profile from text distance), and no curated catalog
to anchor against.

Calibration needs **data**: a corpus of real Tagger files with known
correct matches, run through `GhostDistance` on-device, sweeping the
thresholds and measuring precision/recall. That data does not exist
on this VM and cannot be synthesized honestly — thresholds tuned on
synthetic fixtures would be tuned to the fixture author, not to
Tagger's sources. No calibration harness was built for that reason;
a harness without real data is a precision instrument with nothing
to measure.

## Harness design (to build once data exists)

1. **Corpus.** A fixed set of real files (Glenn's library, on the
   Moto G) with ground-truth matches recorded per file: the correct
   catalog release/track, or `NO_CATALOG_MATCH`. Ground truth must be
   human-confirmed, not derived from the matcher under test. Store
   the corpus as a fixture list (file hash → expected match id /
   `none`), never the audio itself.
2. **Runner.** Pure-Dart, offline, `flutter test`-runnable: for each
   corpus entry, compute `GhostDistance` against the candidate set
   the matcher would actually see, record best distance, second-best
   distance (gap), and the recommendation tier under a threshold
   triple `(strong, medium, gap)`.
3. **Sweep.** Grid over `strong ∈ {0.04, 0.08, 0.12, 0.16}`,
   `medium ∈ {0.25, 0.35, 0.45}`, `gap ∈ {0.15, 0.25, 0.35}` (ranges
   are a starting grid, not a prescription). For each triple report:
   strong-precision (fraction of strong recommendations that were
   correct), strong-recall, medium-precision, and the
   below-threshold rate (how often the correct answer exists but no
   tier fires — the `NO_CATALOG_MATCH` load).
4. **Decision rule (proposed, Glenn's call).** Pick the triple that
   maximises strong-precision subject to strong-recall ≥ an agreed
   floor (suggest 0.90 — a wrong "strong" write is worse than a
   missed match, because Tagger's Forge writes tags on confirmation).
   The chosen triple lands as named constants in `ghost_matcher.dart`
   with the calibration report cited in a comment, replacing the
   current "keeps Beets' defaults" note.
5. **Regression guard.** The sweep's corpus + chosen triple become a
   permanent test: `test/ghost_matcher_calibration_test.dart`
   asserting the triple still yields the recorded precision/recall
   on the corpus, so a future scorer change cannot silently move the
   bar.

## What it needs to proceed

- **Device + data (Moto G):** a ground-truth corpus from Glenn's
  real library. Size suggestion: ≥ 100 files spanning clean tags,
  messy tags, compilations (VA), and known no-match files. This is
  the gating item — everything else is mechanical.
- **No laptop-only step** beyond running the sweep; the runner is
  pure Dart and CI-runnable once the corpus fixture exists.
- **Glenn's call:** the strong-recall floor in step 4, and whether
  the corpus may include his library's file hashes in the repo
  (hashes only, no audio, no filenames with personal content — or
  keep the corpus in `~/workspace` and out of git).

## Non-goals / do-not-copy

- Do NOT change the 0.04/0.25 constants without a calibration run
  (no "feels looser" edits).
- Do NOT lift Beets' LAPJV (`lap` package) — native dependency,
  unavailable on Android; the Hungarian/greedy-with-repair porting
  decision is separate and stays open.
- Do NOT tune thresholds on synthetic data and present them as
  calibrated.
- The per-penalty recommendation caps (missing/unmatched tracks cap
  at medium) are already ported and must survive any threshold change
  untouched.
