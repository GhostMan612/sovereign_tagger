# Spec — Kid3 v2.3 ↔ v2.4 conversion commands (spec only, no PR)

- **Date:** 8 Dec 2026
- **Status:** SPEC ONLY — no code built, no PR placed.
- **Source:** Kid3 REA pass 2, `track3-kid3.md` P2/P3, D2 (§4), pitfalls
  A1/A3/A6.
- **Tagger base verified against:** main `5368f2e2` (8 Dec 2026; PR #202 merged).

## What is already on main (verified live)

- `android/app/src/main/kotlin/com/sovereigntagger/Id3Tagger.kt`
  (header comment, lines 6–22): **ID3v2 version preservation** is
  merged (PR #179): an existing ID3v2 tag keeps its major version
  across a write (`id3v2VersionOf`, `setId3v2VersionFromTag`
  behaviour re-implemented against jaudiotagger), the configured
  default is consulted only for a new/empty tag, and the resolved
  version is exposed to Dart as the `ID3V2_VERSION` read key.
- `setDefaultId3v2Version(3|4)` exists in Kotlin.
- Attribution: `LICENSES.md` row 48 (Kid3 frame mapping + title
  case, GPL-2.0-or-later via "or later" + MIT `toTitleCase`). No new
  attribution is owed by conversion commands (fresh implementation
  against jaudiotagger; no Kid3 code pasted).
- **No conversion command exists:** no `to24`/`to23` (or
  `convertToId3v24`/`convertToId3v23`) anywhere in `Id3Tagger.kt`,
  no Dart channel method, no Forge UI action. Verified by grep over
  the live file (only preservation + default-version symbols).

## What Kid3 does (verified behaviour, not copied code)

- `kid3-cli` registry: `ToId3v24Command` / `ToId3v23Command`
  (`kid3cli.cpp:191-223`, `clicommand.h:512/:523`), two-line
  delegations to `convertToId3v24()` / `convertToId3v23()`
  (`clicommand.cpp:1149-1163`). Same operations over D-Bus and QML.
- Behaviour, proven by the CLI end-to-end test
  (`test_cli_functions.py:453-455`): `to24` → tag reports
  `ID3v2.4.0`, `to23` → `ID3v2.3.0`, Artist/Album intact.
  Mechanically: set the target version (forced branch of
  `setId3v2VersionOrDefault`) and re-save, so the writer re-emits
  every frame in the target version's dialect.
- **The lossy direction is `to23`.** v2.4-only frames have no v2.3
  home (verified table, `track3-kid3.md` D1): `TDEN` (Encoding Time),
  `TMOO` (Mood), `TDRL` (Release Date), `TSST` (Subtitle), plus the
  `TDOR`→`TORY` / `TDRC`→`TYER` downgrades, and `TIPL`/`TMCL`
  collapsing back to `IPLS` (with the Arranger/Performer ambiguity
  returning — one `IPLS` frame for both; read-back shows both as
  Arranger).

## Design (to build)

1. **User-initiated only, never silent.** Conversion is an explicit
   Forge action ("Convert tag to ID3v2.3" / "…v2.4"), never a
   side effect of a normal save — preservation already owns saves.
   The action is per-file in v1; batch conversion is a later item
   (Kid3's CLI batch shape maps onto `tab_pipeline.dart`, not v1).
2. **Kotlin: two methods on `Id3Tagger`.**
   `convertId3v2Version(file, target)` where `target ∈ {3, 4}`:
   read the tag, set the jaudiotagger version
   (`TagOptionSingleton.setID3V2Version(ID3_V23|ID3_V24)`),
   commit, re-read and return the resolved version. Reuse the
   existing preservation plumbing; the conversion is the *forced*
   branch, not a new writer.
3. **Lossy-direction warning.** Before a `to23` conversion, compute
   the loss set from the live tag: any v2.4-only frame present
   (`TDEN`, `TMOO`, `TDRL`, `TSST`, `TDOR`, `TIPL`/`TMCL`) is listed
   to the user, who confirms or cancels. `to24` needs no warning
   (no frame is lost going up, except the `IPLS` ambiguity
   resolving — note it in the confirmation text, don't block on it).
4. **Atomic rewrite.** Temp file + rename, never Kid3's
   `RewriteTags.qml` two-save dance (copy → remove → save → paste →
   save has an interruptible window; Tagger's rule is atomic per
   PR-T3B/T6-m1). Assert PCM-MD5 invariance in the acceptance test
   (PR-T3C pattern): the audio bytes must be bit-identical after
   conversion.
5. **Dart surface.** One channel method (e.g. `convertId3v2Version`)
   on the existing tagger channel + one Forge action + a result
   status showing the before/after version (`ID3V2_VERSION` read
   key already exists for the after-check).
6. **Version preservation is untouched.** A conversion is the only
   operation that changes the stored version; ordinary Forge saves
   keep preserving.

## Decisions owed (Glenn's call)

- **D1 — Default version.** Proposed v2.3 (matches Kid3's
  `m_id3v2Version(ID3v2_3_0)` and jaudiotagger's own default, and
  widest player compatibility). The default only matters for
  new/empty tags; preservation already owns the rest. Change it with
  the existing `setDefaultId3v2Version` — this spec does not decide it.
- **D2 — Batch conversion.** Per-file in v1 (this spec); batch via
  `tab_pipeline.dart` is a separate call.

## Acceptance criteria (for the build PR, when unblocked)

- `to24` on a v2.3 file → `ID3V2_VERSION` reads `4`, all
  Sentinel must-have frames intact (TITLE/ARTIST/ALBUM_ARTIST/
  ALBUM/TRACK/YEAR/GENRE/ARTWORK/LYRICS), PCM-MD5 unchanged.
- `to23` on a v2.4 file → reads `3`, must-haves intact, PCM-MD5
  unchanged, and the loss warning listed every v2.4-only frame
  present before the user confirmed.
- A second conversion back (`to23` → `to24`) is a no-op on version
  (round-trip stable) and still PCM-identical.
- Existing `Id3Tagger` / Forge tests still pass; `flutter analyze`
  clean; Kotlin adjudicated by CI (no Android SDK on this VM).

## What it needs to proceed

- **Device gate (Moto G):** the write path needs real files via
  MediaStore / `createWriteRequest` — a conversion that cannot be
  exercised against a real file is unverified. Unit-level
  (jaudiotagger version-setting) can be proven in CI; the
  end-to-end conversion + PCM-MD5 assertion needs the device.
- **Glenn's decision D1** (default version) before the Forge action
  ships with a default attached; the per-file command itself does
  not need D1.

## Non-goals / do-not-copy

- Do NOT default to v2.4, and do NOT force a version on write
  (pitfall A1) — preservation stays the save rule.
- Do NOT copy Kid3's `RewriteTags` two-save dance (pitfall A6).
- Do NOT copy Kid3's default text encoding (ISO-8859-1,
  `tagconfig.cpp:239`) — UTF-8 for new v2.4 frames, UTF-16 for new
  v2.3 frames; preserve existing encodings on read (pitfall A2).
- Carry a "lossy on round-trip" flag per field (pitfall A3):
  IPLS Arranger/Performer is the known case; Sentinel must-haves
  only use bijective mappings.
