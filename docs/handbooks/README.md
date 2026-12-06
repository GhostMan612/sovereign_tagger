# Git/CI-CD Master Handbook (Dec 2026)

Reference set handed over by Glenn, 4 Dec 2026. Keep in repo so any agent working the repo or its CI can read the same source.

- `git_cicd_master_handbook_2_xwvx.pdf` — Git/CI-CD master set, all 4 packs (Git rescue + gh CLI, Actions core/matrix/caching, security/OIDC/releases, capstone)

Fit: highest PR velocity of any repo, active audit-fix loop. Note the workflow-scope limit: every template writes .github/workflows/*, which this VM's token cannot touch — workflow changes are draft-from-here / Glenn-applies-it (same as the M7 patch). The handbook never mentions the 2,000 min/month cap, 20+ min queue waits, draft-PRs-needing-ready-for-review, MERGEABLE/CLEAN, or never-chain-branch-delete — all added as his Rules 9–12 in the notes.

Working notes (tuned to this repo): `~/workspace/research_notes/git-cicd-master-handbook-notes.md` on Phoenix's side.

## Update — Git / CI-CD 10-Pack (Dec 2026)

The 4-pack PDF has been swapped for the Git / GitHub Actions Complete 10-Pack Masterbook (`git_github_actions_complete_masterbook_5_xshs.pdf`, 20 pp). Packs 1–3 reproduced verbatim; Packs 4–9 new (Worktrees/Bisect/Clean Rebase; Supply-Chain & 40-Char SHA Pinning; Release Engineering & Attestations; Portability & Composite Actions; Rulesets/CODEOWNERS/PR Hygiene; .gitattributes/Hooks/Secret Purge); Pack 10 revised (20-row superset decoder — all 13 original rows preserved + 7 new).

Headlines: Pack 8 §2 names the token-scope limit IN THE BOOK ITSELF (first handbook to state it: standard fine-grained PATs without the workflows scope cannot push edits to .github/workflows/*.yml — agents draft workflow patches for human review and local push). Pack 8's draft-PR lifecycle command VIOLATES Glenn's Rule 11 (gh pr ready && gh pr merge --squash --delete-branch chains the branch delete after the merge — the exact pattern that killed PR #23's head branch on 4 Dec; the && does not save it — ready → verify the merge commit on main → delete as a separate step). All three SHAs printed in Packs 5–7 are REAL (verified live via gh api). Template 2's hostile audit was run against current heads — headline items clean (no pull_request_target anywhere; no raw ${{ github.event.* }} in run: blocks; continue-on-error and || true hits benign); remaining: mutable @v4 tags everywhere except Atlas; missing concurrency in 6 repos' workflows; missing .gitattributes in 7 of 9 repos; no release.yml anywhere; no Dependabot anywhere. Pack 6 is the direct answer to G3-4/G4-4 (no release.yml); its windows-2022 pin matches TCS; its R8 mapping.txt archive row closes the LexiForge K2 gap. Pack 7 names the exact bug that broke the Gradle book's Pack 6 script (strtonum() on ubuntu-latest's mawk — use python3 for hex/math/ELF checks). Glenn's Rules 9–12 still need appending (the 10-pack absorbed only one — the token limit). M7 patch: removes branches: [main] from pull_request: in both Tagger workflows (still unpushed — token scope).

Working notes: ~/workspace/research_notes/git-cicd-master-handbook-notes.md (595 → 1,320 lines) on Phoenix's side.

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

> Tagger is GPLv3-by-design: Pack 10 Rule 9 / decoder row apply with the `.license-waivers.json` carve-out (own GPL-3.0 only); AGPL/CC-BY-NC/NOASSERTION remain unconditional blocks.
- **C3 STILL WRONG** — `severity: "HIGH,CRITICAL"` retained verbatim next to `scanners: "license"`. C17/C18/C6/C19 untouched. All other v1 findings stand as filed.
