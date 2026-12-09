# docs/rea/specs — clean-room behavioral specs (REA auto-copy + auto-distill)

Placed 8 Dec 2026 (REA auto-copy + auto-distill run). Behavior only — **no
candidate code is pasted in any spec**. Each spec carries its license verdict
and its gate note. GPL/AGPL/proprietary items stay behavioral-specs-only;
permissive items that were copied live in `lib/` / `third_party/` with
attribution (see `../auto-copy-run-log-2026-12-07.md` and the run's PRs),
not here.

## Index

| Spec | Source / license | Status / gate |
|------|------------------|---------------|
| `spec-beets-calibration.md` | Beets, MIT (pass 2 track 5) | SPEC ONLY — needs a Moto G ground-truth corpus (≥ 100 files); no calibration harness built; do not change 0.04/0.25 without a run |
| `spec-template-engine.md` | Beets, MIT (pass 2 track 5) | SPEC ONLY — blocked on Glenn's decisions D1–D4 (compilation / singleton / disambiguator list / length cap); Sentinel naming itself is LOCKED |
| `spec-kid3-conversion.md` | Kid3, GPL-2.0-or-later (pass 2 track 3) | SPEC ONLY — clean-room spec, fresh implementation; device gate (Moto G write path) + Glenn's D1 (default version) |
| `spec-seal-leftovers.md` | Seal, GPL-3.0 (pass 2 track 1) | SPEC ONLY — clean-room spec; cookie harvest is device-gated (Moto G WebView); progress parsing verified NOT needed |
| `spec-whisper-decoding-knobs.md` | whisper.cpp, MIT (pass 2 track 7) | SPEC ONLY — gated on Audio D1 (stay vs migrate), Glenn's call; Moto G measurements (1)–(4) must precede the build |
| `spec-llamadart-loader-wiring.md` | llamadart, MIT (PR #188 contract surface) | VERDICT: NO PR — Tagger has no GGUF load path to wire into; gated on Glenn's D-T1 (which GGUF model, if any) |
| `spec-tagsplitter-decision.md` | Poweramp, proprietary decompiled (pass 2) | DECISION — TagSplitter NOT wireable (no production split site); Library multi-artist grouping is Glenn's call |
| `note-flutter-exif-rotation-held.md` | flutter_exif_rotation, BSD-3 (sweep inventory) | HELD — do not copy while PR #190 is open; reconcile with #190 after it lands |

## Placement notes

- Spec bodies are verbatim from the round-1 distill work, except this index
  and the two files written for it (`spec-tagsplitter-decision.md`,
  `note-flutter-exif-rotation-held.md`).
- Leftover specs were written against main `5368f2e2` (PR #202 merged); the
  llamadart spec against `2c66d3e7`. Main at placement: `585d7091`.
  Intervening merges (#203 Poweramp wire, #204 download task, #206–#208
  Seedvault distills) touch different files and do not change the specs'
  "already on main" claims.
- One status correction vs the written specs: Seal §3 says "PR #204 (open
  draft)" — PR #204 has since merged (squash `7a252e72`); its grabber-tab
  wiring is a separate in-flight distill item, not part of this placement.
- Guardrails (Glenn's auto-copy order, 7 Dec 2026): permissive MIT/Apache/BSD
  only for direct copying with attribution; GPL/AGPL clean-room spec only;
  proprietary understanding-only, never committed or pasted. `spider.py` /
  `updater.py` are PR-M blocked — do not touch.
