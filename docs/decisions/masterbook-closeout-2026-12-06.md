# Masterbook buildout — closeout decisions (Glenn, 6 Dec 2026)

The Masterbook buildout is officially closed: **60 sets across all 13 repos, zero book-sized Matrix gaps left.**

## Repo-relevant calls for Sovereign Tagger (flagged first)

- **QA D15 — PRIMARY:** Adopt the v1.2 M15 fields verbatim. One JSON file per run:
  `docs/qa/runs/<date>_<sha>.json` (avoids git merge conflicts across PR branches).
  Status enum: `pass | fail | flaky | quarantined`. This overrides the audit's
  "single accumulating file is fine" recommendation — Glenn chose one-file-per-run.
  QA v1.2 itself is placed on PR #117 (branch `docs/handbooks-ffmpeg-qa-2026-12-04`,
  which also carries the Media/FFmpeg book — that PDF is untouched by the QA update).
- **Flutter D1 / C9:** C9 stays parked until the D1 product call — which Flutter apps,
  if any, to monetize. Tagger is a Flutter app, so D1 decides whether the Pack 6
  `ACCESS_MAP` fix (C9) ever matters here. Note: Tagger ALREADY has full
  backup/restore via `vault_backup.dart` (`_backupAll`/`_restoreAll` — 4 stores +
  settings/EQ/queue, AES-256-GCM; gaps: no manifest/SHA-256, no schema-version
  field, no staging/rollback, media files not backed up).
- **OSS D12 (from the v1.1 delta):** Tagger is GPLv3 by design — the Pack 9
  hard-block tier needs a carve-out mechanism for GPLv3-by-design repos, not an
  unconditional "block GPL-*".

## All six closeout calls (verbatim)

- QA D15: Adopt the v1.2 M15 fields verbatim. One JSON file per run:
  docs/qa/runs/<date>_<sha>.json (avoids git merge conflicts across PR
  branches). Status enum: pass | fail | flaky | quarantined.
- Geo D14: Pin the glyph builder to an exact version in package.json
  (never bare npx). Build Latin + extended ranges 0-255 through 768-1023
  for one compact fontstack (Noto Sans Regular/Bold). Extend the Pack 9
  §4 CI check to fail if assets/glyphs/ contains only .keep stubs.
- TS MCP D12: Pin floor = @modelcontextprotocol/server@^2.4.0 AND
  @modelcontextprotocol/node. Flag the v1.1 toNodeHandler import line
  as do-not-paste.
- Godot D11: Adopt the v1.1 in-frustum warmup wording. Require an active
  3D camera frustum; skip on pure-2D gl_compatibility loading screens.
- Federal D11: The v1.1 table row IS the spec — 5% compounded annually
  to Mar 24, 1986, then DOI general rate. Implement the two-phase
  function fresh in code, with tests pinned to both Federal Register
  notices (76 FR 43699; 78 FR 11160).
- Flutter D1/C9: C9 stays parked until the D1 product call — which
  Flutter apps, if any, to monetize.

## Pivot queued after closeout (not yet authorized as builds)

Merging PRs and fixing the live code catches — Pathfinder/Vault DNS-rebinding
403, API 31+ data_extraction_rules.xml, IndiOSINT's inbound drop. Glenn leads
code builds from the side chats.

Source: `~/workspace/your_files/masterbook-closeout-decisions-2026-12-06.md`.
Full handbook notes live in `~/workspace/research_notes/` (not in this repo).
