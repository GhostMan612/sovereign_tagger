# docs/rea — REA (reuse / external-apps) reports (Sovereign Tagger)

Placed 8 Dec 2026 (living-repo placement). Read-only research reports;
nothing here is code to build. Current state: `docs/REPO_STATE.md`.

| Report | What |
|--------|------|
| `rea-pass-1-2026-12-07.md` | Pass 1: top-10 similar apps, live license verification (Seal, Picard, Kid3, YTDLnis, Beets, Phonograph Plus, whisper.cpp, Seedvault, NewPipe, llama.cpp) |
| `rea-pass-2-2026-12-07.md` | Pass 2 (decomp-REA): 12 deep-passed incl. Neo Backup + Poweramp (proprietary, decompiled into a clean room outside any repo — only behavioral specs crossed into this report; no decompiled code is pasted here) |
| `auto-copy-run-log-2026-12-07.md` | Auto-copy waves 1+2 run log: 11 copies merged (#171–#176, #178–#182) |

Guardrails (Glenn's auto-copy order, 7 Dec 2026): permissive MIT/Apache/BSD
only for direct copying with attribution; GPL/AGPL clean-room spec only;
proprietary understanding-only, never committed or pasted. `spider.py` /
`updater.py` are PR-M blocked — do not touch.

## Clean-room behavioral specs — `specs/`

Distill specs from the REA auto-copy + auto-distill run (8 Dec 2026). Behavior
only — no candidate code is pasted in any spec; each carries its license
verdict and its gate note. See `specs/README.md` for the index.
