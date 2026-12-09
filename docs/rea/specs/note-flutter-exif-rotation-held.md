# Held note — flutter_exif_rotation: COPY HELD until #190 lands

- **Date:** 8 Dec 2026
- **Status:** HELD — do not copy while PR #190 is open.
- **Source:** REA sweep inventory, 8 Dec 2026
  (`~/workspace/tagger-prs/rea-distill-2026-12-08/inventory/inventory-2026-12-08.md` §2).
- **Candidate:** NGhebreial/flutter_exif_rotation, BSD-3-Clause (`LICENSE` on
  file), HEAD `9623114f5e2eb3d54eb4ffc20e4f4f9390579112` (2024-09-30), 29★.
  Tiny Dart plugin that rotates images per EXIF orientation
  (`lib/flutter_exif_rotation.dart` +
  `FlutterExifRotationPlugin.kt`).

## Why held

It overlaps in-flight PR #190 (Aves EXIF orientation on grid thumbnails),
which already implements EXIF-orientation handling for the photos grid.
Copying the plugin now would duplicate #190's surface. Reconcile with #190
rather than duplicate it: once #190 lands, compare its orientation model
against this plugin's rotation behaviour and take only what #190 lacks, if
anything.

## State of #190 (verified live, round 2)

- Rebased onto main `7a252e72`, new head `c6711ad` — rebase verified
  content-identical except one dropped blank line in
  `third_party/README.md` (cosmetic).
- CI 3/3 green on the new head (run 48201252023). Mergeable clean.
- **Not merged — Moto G EXIF 6/8 device gate still stands.** The gate is a
  device check (EXIF 6/8 photos), not a CI problem.

## Other notes

- Stale (Sep 2024). Low priority even after #190 lands.
- License (BSD-3) verified live at the stated commit by the inventory leg;
  a future copy carries BSD-3 attribution.
