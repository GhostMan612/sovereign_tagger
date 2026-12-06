# OSS Licensing / Compliance / SBOM Complete 10-Pack Masterbook (Dec 2026)

Reference set handed over by Glenn, 5 Dec 2026. Keep in repo so any agent working the app can read the same source.

- `oss_licensing_compliance_sbom_complete_masterbook_0_zd9d.pdf` — OSS Licensing, Commercial Compliance & SBOM Governance Complete 10-Pack Masterbook, all 10 packs, 12 pp A4 (Pack 10 first, then Packs 1–9; real Title/Subject metadata, Author Gemini — no date/version). Packs: 1 License Taxonomy; 2 Copyleft & Linking; 3 AI Model & Weight Terms; 4 Media, Fonts & Maps; 5 Android Attribution (AboutLibraries 15.3.0 strict mode); 6 Polyglot Auditing; 7 SBOM Standards (CycloneDX 1.7, SPDX 3.0, CISA 2026 elements, PURL, ML-BOM); 8 Dual-License & NOTICE; 9 CI License & SBOM Gates; 10 Gallery, Decoder & Index (4 blueprints, 22-row decoder, 4 agent prompts, 10 Golden Rules).

Fit here (strong — GPL-first repo): Pack 9's hard-block tier (GPL-* fails PR) is incompatible with the Tagger as printed — the Tagger IS GPLv3 by design (root LICENSE is the full GPL-3.0 text; LICENSES.md, 112 lines, documents the deliberate `ffmpeg_kit_extended_flutter` `type: "full", gpl: true` build, libx264 + GPL DSP filters). The allow-list needs a GPL carve-out — GPL in "Review Required", not "Hard Block". Pack 5's "verify --enable-gpl is off" does NOT apply here for the same reason. Pack 3's ML-BOM is adjacent: the Whisper model is already SHA-pinned (`WhisperModel.expectedSha256`, `whisper_model.dart:18`). Zero license/SBOM CI gates exist in any repo — Pack 9 is greenfield everywhere.

Corrections, verified in code: C2 — Pack 9's CI workflow as printed violates Glenn's SHA-pin decision AND is a fragment (`anchore/sbom-action@v0`, `aquasecurity/trivy-action@master`; no `on:`/`name:`/checkout) — do NOT copy verbatim; re-pin to SHAs first (checkout v4.2.2 = `11bd71901bbe5b1630ceea73d27597364c9af683`). C3 — Pack 9's `scanners: "license"` + `severity: "HIGH,CRITICAL"` combination is suspect (license findings carry no severity) — verify before copying. C16 — LICENSES.md already documents the GPL FFmpeg decision. C1 — Pack 6 mislabels JUCE/Tracktion as AGPLv3; both are GPLv3/commercial dual (TCS lens, not Tagger). C18 — "CISA 2026 elements" is unsourced framing (CISA's SBOM minimum-elements guidance is 2021).

Decisions for Glenn: D4 Tagger GPL carve-out in the Pack 9 policy; D3 Pack 9 gate adoption order + SHA re-pinning (workflow-file changes are token-blocked for this VM — draft-from-here, Glenn applies).

Working notes (tuned to this repo): `~/workspace/research_notes/oss-licensing-compliance-sbom-master-handbook-notes.md` (on Phoenix's side).

## v1.1 (5 Dec 2026) — Patched

PDF swapped to `oss_licensing_compliance_sbom_complete_masterbook_v1_1.pdf` (1,494,330 bytes, +2,061 vs v1; 12 pp A4). Exactly 4 change sites, all in Packs 6 and 9; Packs 1–5, 7, 8, 10 are text-identical.

- **C1 FIXED** — Pack 6 now reads JUCE/Tracktion GPLv3, not AGPLv3, in both the ecosystem table and the dual-license callout (which now states "GPLv3 (not AGPLv3—no SaaS network-use trigger)"). Minor wording loss: "and license keys" dropped from the tracking sentence — keep license-key tracking anyway.
- **C2 PARTIALLY FIXED** — Pack 9's CI workflow now has a trigger (`on: [pull_request, push]`) and all three actions are `@<40-char-commit-sha>` placeholders with "never @v4/@v0/@master!" warnings. A placeholder is not a pin — real SHAs must be resolved first (D11); still missing `name:`, `permissions:`, and step names. Still do NOT copy verbatim.
- **C5 PARTIALLY FIXED** — the hard-block tier now reads "Fails PR (exempt own GPL-3.0 on GPLv3-by-design repos)" and the Trivy comment says to allowlist own GPL-3.0 in policy. But it is a parenthetical, not a worked policy (no allowlist snippet, no waiver-entry shape), and Pack 10's decoder row and Golden Rule 9 still read as unconditional "block GPL-*". The Tagger carve-out mechanism still has to be designed (D4/D12).
- **C3 STILL WRONG** — `severity: "HIGH,CRITICAL"` retained verbatim next to `scanners: "license"`. C17/C18/C6/C19 untouched. All other v1 findings stand as filed.
