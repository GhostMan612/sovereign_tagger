# SESSION_HANDOFF.md — Sovereign Tagger v2
> Read this FIRST every session. Updated 2026-12-08: recon run CLOSED, main `f827786` (see "Living-repo placement — 8 Dec 2026" below). One open PR: #190 (Aves EXIF, draft, device-gated — Moto G check owed). Audits/REA/ledger/handoff now live in `docs/`; `docs/REPO_STATE.md` is the live state snapshot. Prior 2 Dec closeout (PRs #91–#94 MERGED, final runtime merge `d19c9fa` matches accepted `d495f95`; 370 Flutter / 45 Python, strict analysis, bounded Moto, exact-head CI 3/3 PASS) is preserved below.

> **Pre-sync local note preserved (historical, 2 Dec 2026).**
>
> Read this FIRST every session. Updated 2026-12-02: unified main `b8ea247` ARM64 debug APK BUILT/INSTALLED, clean boot provenance and 33 grouped synthetic Moto smoke cases PASS. Exact-main analysis + 27 focused / 370 Flutter / 45 Python PASS. Protected data/settings/idle queue/install time preserved; app stopped. PRs #91–#94 remain merged. Follow-up blueprint notes are local/uncommitted; no new commit/push requested.

## DOCUMENT MAP — cold-start hooks (read top-to-bottom)

| # | File | Holds | When to read |
|---|------|-------|--------------|
| 0 | `AGENTS.md` (root) | Auto-injected into every session by opencode — the true guaranteed entry point; compact ramping guide + laws table | automatic |
| 0a | `COLD_START.md` (root) | **Handoff for a fresh agent**: environment + device IDs, laws, standing operator directives, active P1 voice task with reproduction commands and captured evidence | every session start / when handing a new agent the work |
| 1 | `.blueprints/RULES.md` | **CANONICAL** operating law: read-only paths, git discipline, §3 technical laws incl. **§3.1 POWERSHELL MOJIBAKE BAN** | EVERY session, before any edit |
| 2 | THIS FILE | Latest session deltas (\"What shipped\"), Next actions queue, Open decisions, toolchain notes | EVERY session |
| 3 | `.blueprints/CURRENT_STATE.md` | Verified per-file architecture map (51 Dart files), known-issue registry (`K/A/V/GH/CS/EQ/PW/AR/FX/UI/WS` rows — check before touching grabber/pipeline/workbench/player/ghost/settings), frozen-ceiling toolchain notes | before writing code |
| 4 | `.blueprints/ROADMAP.md` | Phase tracker (Phases 0–31, `[x]/[~]/[ ]/[-]`) with per-phase verification gates | when planning/phases |
| 5 | `.blueprints/BLUEPRINTS.md` | Design specs + **append-only GOTCHA REGISTRY** (SPEC-S* ids, G1–G46) | before novel features |
| 6 | `.blueprints/ARCHITECTURE.md` | Boot flow + data-flow reference diagrams | structural changes |
| 7 | `.blueprints/ARCHITECTURE_DECOMPOSITION.md` | 6-file modularization blueprint (Workbench, Settings, Ghost, Grabber, Shell, StorageBridge) | refactoring/modularization |
| — | `README.md` (root) | Operator-facing capabilities/API-keys/maintenance docs (kept synced with reality) | release/closeout/doc work |
| — | `pubspec.yaml`, `android/app/build.gradle`, `gradle.properties` | **Executable truth**: frozen dep ceiling pins, `SOVEREIGN_TAGGER.apk` name, debug-signing fallback, chaquopy/python version, builtInKotlin opt-out | any dependency/signing/build question |

Conflict law: RULES.md > other docs; executable files > prose.
Session-end law: update rows 2–4 every session (+ row 5 when a new gotcha is learned).

## Where we are

### Living-repo placement — 8 Dec 2026 (main `f827786`)

- Recon run CLOSED: #186 `af27268`, #188 `f827786`, #192 `688fef6`, #195 `7064be2`, #196 `3aed906` merged (all green+clean, squash, pruned). 4-file foundation on main (#184 `d81e18a`). 20 handbook PDFs. Chain clean; harness cleaned (33 dead worktrees, ~23 GB freed).
- ONE open PR: #190 (Aves EXIF orientation, draft, head `25ddd56`, CI 3/3 green, mergeable clean) — DEVICE-GATED: Moto G EXIF 6/8 check required before merge (double-correction unknown).
- Living-repo placement: audits #2–#7 + audit #7 tracks + 7 Dec sweep → `docs/audits/`; REA pass 1 + pass 2 + auto-copy run log → `docs/rea/`; recon ledger + laptop handoff → `docs/state/`; workorders spec → `docs/audit-workorders/`. `docs/REPO_STATE.md` + `docs/state/REPO_STATE.md` refreshed to `f827786`.
- Living-repo rule (Glenn, 8 Dec 2026): "We want our local laptop team to be able to git pull then see exactly where we stand in the repo and be able to pick up right where we left off."
- Still owed (laptop/device): #190 Moto G check; M7 + license-gate workflow application (Glenn's step); Moto G legs (T2A–D, T4Q1/Q3, T4B, T7-R2 device check, P6); signing/release; open decisions (slice-5 allowlist A1–A7, Media/FFmpeg D2 pin, T3-MAJ1 D1/D2, PR-N, D-T2-1/2/3, D5); chain-consistency check script (prescribed by CHAIN.md, not built); 4 retained t7r*-fix worktrees (keep as audit trail or delete — Glenn's call).

### Unified main APK + Moto smoke PASS — `b8ea247` (2026-12-02)

- Operator approved a fresh unified-main ARM64 debug build/install, then additionally requested the smoke test. Exact clean source **`b8ea24706941f56f4250a0a4112745c4c3d7228d`** passed strict analysis, **27 focused / 370 Flutter / 45 Python tests**, lockfile-enforced dependency restore and the debug build. Server restart interrupted the first build after FFmpegKit's rerun-required hook; passing test receipts were retained and revalidated, with no duplicate worker. An empty generated Kotlin session marker was archived privately, not staged or broadly deleted.
- Installed in place on Moto G **`ZT4222BMWN`**; host and installed APK SHA-256 both **`2769541a9f605de113fcb03b74f01a3fa4cffe41528b68a9d2ae64abd367135b`**. Retained **`artifacts/sovereign-tagger-main-b8ea247-arm64-debug.apk`**. Cold boot reports exact clean `b8ea247` and **534 FFmpeg filters**. No uninstall, downgrade retry, data clear, model download or credential change.
- **Accepted synthetic device suites: 23 handoff/export/layout + 5 proposal/paging + 5 memory/offer/reset cases.** Authoritative private receipts are `local_ref/main-b8ea247-moto/results.json`, `upgrade/moto-results.json`, **`handoffs-a5/moto-results.json`**, `proposals/moto-results.json`, and `memory/moto-results.json`; `closeout-results.json` records post-documentation host/device verification. Earlier handoff attempts remain explicitly failed/non-acceptance evidence (saved-progress guard, fixture ordering, missed accessibility-center tap, duplicate local VM helper name). No application source changes were needed.
- **#91/#92 on unified runtime:** actual native EXPORT taps produced verified JSON/CSV pairs for ALL 3 / SELECTED 2 / FILTERED 1; JSON retains `=1+1`, CSV neutralizes it to literal `'=1+1`. Scope setup was controlled screen state, not a new native checkbox/search acceptance run. RUN SCAN remains one line with RESUME visible. Native Library entry stays ask-only; explicit summary works; twelve intent guards are inert; text/recognized-voice/chip bulk requests wait for actual CANCEL/Confirm queue taps. Fallback and live Sentinel callbacks prefill the exact synthetic Forge filename without SAVE or media mutation.
- **#93 on unified runtime:** cold mount stays warm-only; explicit synthetic indexing/search uses the native engine with no observed fallback, then warm auto-mount, actual USE THIS/DISMISS, manual-field preservation, controlled delayed switch/EJECT guards and empty/single/multi/changing paging pass. Eight candidates remain a tiny synthetic wiring/performance sample, not representative accuracy calibration; sampled RAM is not a guaranteed absolute peak.
- **#94 on unified runtime:** default-OFF Library/Sentinel offers, one-per-scan suppression, read-only history questions, controlled production 30/31-second qualification, immutable saved-file review-chip prefill and actual isolated production reset-component KEEP IT/FORGET IT pass. Counter samples are not timed listening; the save event is controlled, not native Forge SAVE/export. No microphone/STT or full credential-bearing Settings acceptance.
- **Isolation/preservation:** old-slice summary writes now pass through the merged GhostMemory implementation, so their preference backend/history were redirected to a synthetic in-memory store for the entire suite, discarded by final process stop without flushing to the original backend. Existing real saved Sentinel progress was snapshotted without logging its values and excluded from fixture exports, then restored. Proposal/index/store/hook state was restored; the #94 suite restored its captured backend/memory/UI explicitly. All fixture WAVs/cache stores, six synthetic Downloads/provider rows and accessibility XMLs were removed.
- First-upgrade boot changed only **`shared_prefs/chaquopy.xml`** bookkeeping, separately recorded; original user preference keys, credentials, library/Sentinel/vector bytes and first-install time were preserved. All later suites have empty changed-preference-key and cleanup-error lists; protected post-upgrade bytes match across suites and the idle real playback queue/index is unchanged. Source-managed widget title/artist/playing bookkeeping remains separately classified. App deliberately force-stopped with the new verified APK installed.
- **Next actions:** no remaining build/install/synthetic-smoke task for this request. These follow-up blueprint notes remain local/uncommitted; no additional commit or push was requested. Further threshold calibration, real timed playback/native SAVE/STT and earlier scan-busy/progress/restart investigations remain separate work.

### Historical stack closeout — PRs #91–#94 MERGED (2026-12-02)

| PR | Delivered slice | Accepted source | Squash commit on main |
|---|---|---|---|
| #91 | Sentinel hit-list export, adaptive controls and CSV formula safety | `285d1ab` | `aed8aaf78138615bf9c84df8beac6953477225bf` |
| #92 | Ghost/Sentinel summaries, lists and confirmation-safe handoffs | `554a217` | `7132b9702277d0bd4376c38a01490df9b5524d0a` |
| #93 | Embedding proposals, warm-only mounting and stale/paging guards | `6b6f0ba` | `e532b1850b0b66820ade8feaecf67a39dd4edb6b` |
| #94 | Local play memory, bound saved-file reviews and default-OFF proactive surfaces | `d495f95` | `d19c9fa9cb5b71fc735dfc506ee5761ede9d717e` |

- Operator explicitly approved final #94 ready/squash/delete, main sync, blueprint closeout and documentation push. Reverified all three CI checks SUCCESS at exact **`d495f95879487e0d336faf05a12647f1ed1dbd6f`** before marking ready. Detached the clean review checkout, squash-merged #94 as **`d19c9fa9cb5b71fc735dfc506ee5761ede9d717e`**, and verified its source branch deleted.
- Ran fetch-all/prune, checked out main and pulled ff-only. The runtime merge tree is **identical** to the accepted `d495f95` tree; this closeout changes documentation only. Final verified source baseline: strict analysis clean, **370 Flutter tests / 45 Python tests**, including **27 focused tests** and the grouped 12 production-widget scenarios; clean ARM64 build and accepted bounded Moto smoke. These are accepted-source results, not a claim that new runtime tests or a new APK were run for this documentation update.
- Independently verified **all four PRs MERGED**, **zero open PRs**, and only remote `main`. After explicit approval, bundled and verified both local recovery refs, then deleted only `backup/pr93-before-main-15ceeef` and `backup/pr94-before-main-6bb0aea`; only local `main` remains. Detached review worktrees and recovery stashes are retained, not force-deleted.
- Preserved all four local blueprint files with explicit-path stash and byte snapshots before syncing; restored their original bytes after validating any Git-applied CRLF/LF changes. Operator approved including the retained `BLUEPRINTS.md` gotchas alongside `CURRENT_STATE.md`, `ROADMAP.md` and this handoff. This documentation closeout uses those four explicit paths only; no source, APK, model, private fixture, credential or QA log is part of it.
- Recovery/merge/branch evidence stays private under **`local_ref/pr94-stack-closeout/`**: `merge-results.json`, note snapshots/stash SHA, `stack-recovery-branches.bundle` with verified SHA-256, and `branch-cleanup.json`. Final documentation commit/push/clean-state receipt is `final-results.json`; its recorded HEAD identifies this closeout without embedding a self-referential commit hash in these docs.
- At this merge-closeout checkpoint, Moto still had the verified `d495f95` build (`e7e1d04f…90a783`); no fresh-main APK had yet been requested. The subsequent approved `b8ea247` build/install/smoke above supersedes that installed-artifact state.
- **Remaining limits/follow-ups:** #93 scores came from a tiny synthetic library, not representative threshold calibration; #94 position counter/save-event tests were controlled, not real timed playback/native SAVE/export; microphone/STT and full credential-bearing Settings were not device-tested. Earlier scan-busy/progress/restart findings remain separate follow-ups. Closing the PR stack does not silently mark these as verified or fixed.

### Historical #94 gate — `d495f95` (HOST + BUILD + MOTO + CI PASS; subsequently MERGED above)

- Operator approved local/deletable play history and explicitly chose **any successful off-policy save** plus **Library AND Sentinel** surfaces. Proactive remains **OFF by default**; no #94 ready/merge approval. Source work stayed in `.claude/worktrees/pr94` on `ghostbrain-t4-t6`; primary main remains `e532b18` with four preserved/uncommitted note files.
- Fixed actionable history-question routing, which could start playback; memory requests now precede choice/semantic handling and require an imperative for playback. Fixed `play more like this` hitting the Favorite synonym path, queue-history requests replacing playback, filtering deleted files after rather than before the cap, repeated-path historical replay, injected-calendar boundaries, and misleading lifetime counts (history retains 120 plays).
- Added immutable saved-file follow-ups: actual saved path/URI/suggested name, generation checks, ten-minute expiry including future-clock rejection, invalidation after another successful save or forget, and one-shot **Review saved file** chips. The chip only mounts/prefills that exact file, never calls generic current-song rename or SAVE. Unresolvable saved paths fail closed.
- Proactive requests check enabled/visible/foreground/current route/expanded/user interaction/empty input/non-busy state with generation and memory revision guards after awaits. Serialized scan claims suppress duplicate offers across surfaces, once per scan rather than per status-count change. Sentinel reuses the chat overlay lazily only when both visibility and proactive are ON; OFF preserves the old screen/model/animation path.
- Extracted the existing strict **position >30 seconds** / once-per-track counter into `QualifiedPlayCounter` without changing its rule. It is **not elapsed listening time**: seeking past the threshold can qualify. The reusable `GhostMemoryResetButton` is the exact production Settings reset control, enabling isolated native tests without loading credential-bearing Settings. T6 remains a personality review rule; new replies/offers are factual, not a new persona.
- **Verified local fix head `d495f95879487e0d336faf05a12647f1ed1dbd6f`:** strict analysis clean; **27 focused tests** (including the grouped 12 production-overlay/reset scenarios), **370 Flutter tests**, **45 Python tests** PASS. Clean-provenance ARM64 debug APK `artifacts/sovereign-tagger-pr94-d495f95-arm64-debug.apk`, SHA-256 **`e7e1d04fd05d676689d888bb223d082b2a60c5f52020dcc51f1e3715f090a783`**.
- Initial ARM64 build failed for disk exhaustion. Operator explicitly approved only generated `build/` + `.dart_tool/` cleanup in the completed detached PR91/92/93 review worktrees. Reclaimed **20.45 GiB**, preserving every source/evidence file, all four retained PR91-93 APK hashes, PR94 and shared SDK/Gradle/pub caches. Build-only resume passed on the same already-tested `d495f95`; recovery/failed-build receipts retained.
- **Moto PASS** at exact head/APK on `ZT4222BMWN`: accepted `local_ref/pr94-moto-d495f95-a8/moto-results.json`. Native Library and Sentinel chat expansion respects default OFF and one-per-scan suppression; actual production history questions are read-only. A controlled production 30/31-second counter returns false/false/true/false. Controlled successful off-policy-save event -> native review-chip tap mounts exact synthetic A.wav and prefills its policy name, with no file mutation. Actual shared production reset control's native **KEEP IT** preserves synthetic history; **FORGET IT** erases it and pending offers.
- **Coverage limits:** position counter uses controlled samples, NOT actual timed player playback; the off-policy save is a controlled event, NOT a native SAVE/MediaStore export run. Reset uses the actual Settings component on an isolated route, not full credential-bearing Settings. Recognized input callback, not microphone/STT/IME acceptance. No real scan, private-library/history query, original save/rename, model download, credential change or provider insertion.
- **Cleanup/preservation PASS:** original preferences backend/cache, GhostMemory, command bus, world cache, overlay and Forge widget restored; real Sentinel singleton/saved progress/heavy hook restored; two WAVs/synthetic store/accessibility namespace removed; app force-stopped, verified APK remains installed. Protected original library/Sentinel/vector/credential/preferences hashes, idle playback queue/index and first-install time preserved; changed preference keys **empty**, cleanup errors **empty**. Widget title/artist/playing bookkeeping recorded separately as before.
- Initial upgrade attempt changed only Chaquopy upgrade bookkeeping and is retained as failed/non-acceptance evidence; later helper failures (placeholder substitution, transition/control readiness, reset safe-area/route cleanup) are separate from accepted a8. Some partial memory-restore attempts aborted, but their protected disk bytes and fixture cleanup were verified and the process was stopped; do not label them passing. Native reset QA deliberately uses in-memory SharedPreferences; full Settings would still read the separate encrypted credential bridge and was not mounted.
- **PUSHED after explicit approval:** two verified fix commits fast-forwarded remote `ghostbrain-t4-t6` from `f889f13` to **`d495f95879487e0d336faf05a12647f1ed1dbd6f`** with a normal push, remote/PR SHA verified. PR94 remains OPEN/DRAFT/base-main; no ready/merge. **Fresh CI 3/3 SUCCESS on exact `d495f95`**: `build`, `Android debug android-arm64`, `Android debug android-x64`, independently checked via commit check-runs with matching `head_sha`. Final receipt `local_ref/pr94-fix-gate/final-pr-status.json`; normal-push receipt `push-results.json`. These are the fix-head checks, not reused `f889f13` jobs. Await separate merge approval.
- Evidence/helpers remain private in `local_ref/pr94-fix-gate/`, `pr94-moto-d495f95-a8/`, and `pr94-audit-notes.md`; neither QA data nor APKs were published. Primary main stays `e532b18`; four local notes remain uncommitted.

### Historical stack advance — #93 MERGED / final #94 PREPARED (`e532b18` / `f889f13`, 2026-12-01)

- Operator explicitly approved #93 ready/squash/delete only after all three CI jobs passed at exact `6b6f0ba`; retarget #94 FIRST, fast-forward local main, rebase only T4-T6 with `--onto` and exact force-with-lease. **No #94 ready/merge or laptop/Moto gate in this preparation.**
- Independently verified `build`, `Android debug android-arm64`, and `Android debug android-x64` all COMPLETED/SUCCESS on **`6b6f0ba55b26aa531fde71d4d50c115a58dc2b6c`**. Retargeted #94 from `sentinel-slice-4` to `main` and verified open/draft BEFORE marking #93 ready, squash-merging it, or deleting its branch.
- #94 had independently advanced from `89aa285` to **`6bb0aea603cc23847c7aa782f72f19e7b0dc436c`** before this task's mutations. Reviewed range-diff proves the identical one-commit T4-T6 patch; its actual parent was now `6b6f0ba`, so use that exact old-93 cutoff, not the obsolete fork SHA. No newer work was overwritten.
- #93 merged as **`e532b1850b0b66820ade8feaecf67a39dd4edb6b`**; `sentinel-slice-4` source branch deleted. Clean `.claude/worktrees/pr93` detached at accepted source `6b6f0ba` before deletion. Primary `main` fast-forwarded from `7132b97` to `e532b18`. All four pre-existing local note files were preserved through explicit-path stash plus byte snapshots; Git stash reapplied only CRLF/LF differences, confirmed normalized-byte equality and restored original bytes exactly before adding these new notes. Stash/recovery evidence retained.
- Clean isolated **`.claude/worktrees/pr94`**, branch `ghostbrain-t4-t6`: `git rebase --onto origin/main 6b6f0ba... ghostbrain-t4-t6` completed without conflicts. New #94 head **`f889f130c31ba60e38c9046b056b6947d75540e6`**, exactly one commit directly above `e532b18`. Range-diff `6bb0aea = f889f13`; resulting tree and binary diff match the old feature tree/patch exactly. Whitespace/mojibake checks clean; #93 fixes and inherited tests retained.
- Verified diff against `origin/main` contains **only seven T4-T6 files**: `lib/core/ghost_commands.dart`, `lib/core/ghost_settings.dart`, `lib/screens/main_shell.dart`, `lib/screens/settings_screen.dart`, `lib/services/ghost_brain.dart`, `lib/tabs/tab_forge.dart`, `lib/widgets/ghost_chat_overlay.dart`. **No new tests** in the feature patch; existing foundation tests do not establish T4-T6 integration acceptance.
- Exact `--force-with-lease=refs/heads/ghostbrain-t4-t6:6bb0aea...` push verified at remote and PR; #94 remains **OPEN/DRAFT/base-main**, no merge. CI immediately after push was not yet reported; final live closeout receipt is `local_ref/pr93-merge-pr94-prep/final-pr-status.json`. Never reuse pre-rebase CI or #93's green checks as #94 acceptance.
- **#94 open product decisions:** (1) approve recording plays at all: on-device, deletable, >30-second position/once-per-load implementation; (2) Forge follow-up after any successful off-policy save (as built) versus only a failed rename, with explicit original-file target binding; (3) Library-only proactive offers versus also Sentinel-screen entry. Proactive stays OFF by default. T6's at-most-one personality line remains a review rule, not a tested runtime constraint.
- **Next gate review targets (source-only, not fixes):** seek/skip/repeat/reload and calendar-boundary/history-count semantics; empty/deleted history and artist-based rather than vector-based recommendations; confirmed forget/cancel plus pending writes/offers; no offers on boot/collapsed/in-flight/disabled states and rechecks after async waits; once-per-new-summary versus once-per-scan semantics; delayed follow-up chip must never target another track. Preserve inherited no-auto-save/rename and queue-mutator rules. Add focused regressions, run full laptop gate, build clean ARM64 provenance, then synthetic-only Moto smoke with real private history/preferences/queue restored and no real-data erase.
- Evidence/recovery: private **`local_ref/pr93-merge-pr94-prep/`** (`preflight-prs.json`, independent-head-change range-diff, `merge-results.json`, note byte snapshots/stash SHA, exact feature diff/range-diff). Backup branch `backup/pr94-before-main-6bb0aea` retains old feature head. Helpers, notes, evidence and APKs not published.

### Historical #93 fix gate — `f6bc2e3` -> `6b6f0ba` (HOST + MOTO PASS / subsequently MERGED above)

- Operator authorized full #93 audit/fixes/tests, host gate, ARM64 debug/Moto install, synthetic cold-index latency/RAM/score measurements, stale-result/apply/dismiss/paging smoke, cleanup and push; **no merge**, #94 untouched. Isolated `sentinel-slice-4` synced cleanly at exact `f6bc2e3` before source edits; primary `main` and four uncommitted notes were preserved.
- Local fix commit **`6b6f0ba55b26aa531fde71d4d50c115a58dc2b6c`**: proposal defaults remain 0.35 / top-three, with explicit calibration parameters and pure selection tests. Dedicated warm-only search never checks availability, loads disk/models, indexes or rebuilds; full coverage/engine epoch/model readiness required. Native automatic search uses only an already-cached query vector, otherwise RETRY remains available. Explicit searches wait for index preparation and reject mixed embedding spaces.
- Forge automatic mount uses `allowIndexing: false`, with visible RETRY when cold. Mount/request generations and target paths guard searches, remounts, retry, EJECT/dispose and pending candidate tag reads. Per-field edit revisions preserve manual edits made during those reads. Clean constructor dependencies support real widget regressions and isolated synthetic device tests without changing production defaults.
- Ghost paging now refreshes open ghost hits, fixes mixed next-one/next-five cursors and end/restart, resets changed lists with a notice, invalidates stale numbered choices, and keeps empty/no-scan pages read-only. Issue/ghost list switches and negative/question guards retain inherited safety.
- **Host/build PASS:** strict analysis clean; **61/61 new focused cases**, **343/343 Flutter**, **45/45 Python**; ARM64 debug APK passed after the native-hook rerun, clean provenance. Artifact `artifacts/sovereign-tagger-pr93-6b6f0ba-arm64-debug.apk`, SHA-256 `a127385094ef6d98278796e5425aaf148a7129b430fb3f736b8b3cdfb067e5fd`. Evidence: private `local_ref/pr93-fix-gate/`.
- **Moto PASS** in accepted `local_ref/pr93-moto-6b6f0ba-a7/`: cold mount RETRY/no indexing, warm auto-mount, native USE THIS/DISMISS preserving manual ALBUM/GENRE and all post-setup WAV bytes, controlled delayed completion after switching/eject, and empty/single/multi/changing-list paging including actual Next 5 chip. Older partial/tooling attempts remain separate, not acceptance evidence.
- **Accepted native measurement (eight synthetic candidates):** empty records/caches and model initially reported unloaded; explicit cold request **14,880,982 us (14.881 s)**, cached warm explicit request **2,530 us (2.530 ms)**. Both report native engine 2 with no fallback. Sampled process cold PSS **590,030 -> 701,768 KiB** (**685.3 MiB peak, +109.1 MiB**); RSS **598,416 -> 700,432 KiB** (**684.0 MiB peak, +99.6 MiB**). Requested sampling 250 ms; maximum observed cold gap 676.63 ms, so this is not the guaranteed allocator/absolute peak. Warm sampled PSS/RSS delta zero.
- Score samples span **0.473830–0.513156** versus threshold **0.35**; returned top three **0.513156 / 0.512734 / 0.512674**, cap 3. Scores include keyword boost; these tiny, shared-metadata synthetic fixtures establish wiring/bounds and runtime cost, **not representative identity accuracy or an optimal threshold**. OS page cache was not flushed; native microphone/STT and private-library calibration were not run.
- Device fixture library is eight tagged candidate WAVs plus seven GHOST WAVs, all private cache synthetic data. Actual proposal/index services are used with explicit synthetic input; real Sentinel/index writes are redirected, existing saved scan progress and real index/store memory are snapshotted and restored, never cleared on disk. Existing idle playback queue/index is preserved. No private library query, real scan, original-file save/rename, provider insertion or model download is authorized by this helper. Controlled delayed callbacks are labeled separately from real embedding measurements.
- **Cleanup PASS:** all 15 synthetic WAVs plus synthetic store/vector files removed; original shell widget entry, store/progress/heavy hook, index metadata/records/state, embedding flags/caches and world cache restored, app force-stopped. Protected original library/Sentinel/vector/credential/preferences hashes, idle playback queue/index and first-install timestamp preserved; changed preference keys empty and cleanup errors empty. Fixed APK remains installed. Widget title/artist/playing runtime snapshot is classified separately as before.
- Initial upgrade attempt refreshed Chaquopy bookkeeping before fixtures and is retained as non-acceptance evidence. Helper fixes/evidence remain local-only; no app changes after the passing host/build commit. **Normal push of `6b6f0ba` to `sentinel-slice-4` verified**, #93 remains open/draft on main, no ready/merge. #94 head/base-name/draft unchanged, no action on it. Push receipt `local_ref/pr93-fix-gate/push-results.json`; fresh CI on the new SHA must be distinguished from `f6bc2e3` checks.

### Historical stack advance — #92 MERGED / #93 PREPARED (`7132b97` / `f6bc2e3`, 2026-12-01)

- Operator approved merge **only after all three CI jobs passed at exact `554a217`**, and explicitly requested retarget #93 FIRST, mark #92 ready/squash/delete, fast-forward main, then rebase only #93 with `--onto`/force-with-lease. No #93 merge or #94 changes authorized.
- Independently verified `build`, `Android debug android-arm64` and `Android debug android-x64` all completed SUCCESS for `554a217a2b651cbc02d21d2f4856e11747a635ab`. Retargeted #93 from `ghost-sentinel` to `main` and verified it remained open/draft **before** marking #92 ready and squash-merging it.
- #92 merged as `7132b9702277d0bd4376c38a01490df9b5524d0a`; `ghost-sentinel` remote branch deleted. Clean review worktree `.claude/worktrees/pr92` detached at accepted source `554a217` before branch deletion. Primary `main` fast-forwarded from `a047f9b` to the squash SHA; all four existing local note files reapplied cleanly and remain uncommitted. Recovery stash SHA and exact pre-FF byte snapshots are retained in private `local_ref/pr92-merge-pr93-prep/merge-results.json` and `notes-before/`.
- #93's actual old fork boundary was **`64b7520c074647c1061bc642d9b866559a10fd51`**, parent of its sole slice-4 commit `15ceeefb8dce589ccbdbbc68824dc8b30b8ee28f` (not the final #92 head). Ran `git rebase --onto origin/main 64b7520... sentinel-slice-4` in isolated `.claude/worktrees/pr93`. One summary-line conflict was resolved by retaining main's `$stale` lint fix and appending slice 4's `$ghostNote`; no additional feature fixes were bundled.
- Rebased #93 head **`f6bc2e3de7c749abdf4713461f203ccda92af2a0`**, exactly one commit directly atop `7132b97`. Verified diff against `origin/main` contains **only** `lib/core/sentinel_policy.dart`, `lib/core/sentinel_scanner.dart`, `lib/services/ghost_brain.dart`, `lib/tabs/tab_forge.dart`; diff whitespace/mojibake checks clean, range-diff retained, inherited #92 confirmation/ask-only markers retained and both committed safety-test files plus Sentinel screen callback blob unchanged from main.
- Pushed `sentinel-slice-4` using an exact `--force-with-lease=refs/heads/sentinel-slice-4:15ceeef...` guard; remote SHA and #93's **open/draft/base-main** state verified. No #93 host/analyzer/build/Moto gate run yet. Closeout CI at `f6bc2e3`: **build SUCCESS; Android arm64 and x64 IN_PROGRESS** (live receipt `final-pr-status.json`); never infer acceptance from old-head jobs.
- #94 remains open/draft on `sentinel-slice-4`, branch `ghostbrain-t4-t6`, unchanged head `89aa285f6446ea8a5ae9b1bcd609f646b0e45ad1`. Its branch was not edited/rebased/pushed, and no PR actions were taken on it.
- **#93's explicit open decisions:** calibrate the **0.35 threshold / top-three cap** on Moto; choose automatic proposal search on mount versus explicit **RETRY** after timing first-run cold-index latency/RAM. Next gate should also regression-check cached ghost-list numbering/status changes and stale async proposal results after remount/EJECT, preserve manual form fields and enforce no writes until SAVE. These are review/test targets, not fixes performed in this prep.
- Evidence and recovery: private `local_ref/pr92-merge-pr93-prep/` (`preflight-prs.json`, `merge-results.json`, `rebase-results.json`, `pr93-range-diff.log`, `pr93-only-slice4.diff`). Local backup branch `backup/pr93-before-main-15ceeef` retains the old child head. No QA/proprietary material or APK was committed/published.

### Historical fix gate — PR #92 Ghost/Sentinel (`554a217`, 2026-12-01; HOST + MOTO PASS, subsequently merged above)

- Operator explicitly authorized fixing Q1, strict Q2/Q3 checks, adding routing/`onOpenInForge` regressions, full host gate, ARM64 debug build/Moto install, cleanup and push to `ghost-sentinel`; **no merge**. Synced the isolated `.claude/worktrees/pr92` onto that branch at `7aad717`, rather than discarding primary `main`'s existing notes.
- Created local commit `554a217a2b651cbc02d21d2f4856e11747a635ab`: bulk filtered handoffs require a separate `Confirm queue`/affirmative reply for text, voice and chips; cancel is inert, confirmation is single-use/two-minute-expiring and rechecks the immutable hit snapshot with original source attribution. Chained Sentinel actions are refused instead of allowing multiple one-item sends to bypass confirmation.
- Removed default Library `What needs fixing?` chip (Q2 ask-only); added whole-turn informational/negative-action guards before clause splitting, fixed open-only list/count consistency and invalidated stale numbered choices. Q3 remains a Forge filename suggestion, not a direct write. Sentinel screen disposal clears only its own Forge callback, not a newer screen's registration.
- **Host PASS:** strict `flutter analyze --no-pub` clean; **48/48 focused tests**, **282/282 Flutter tests**, **45/45 Python tests**. New tests cover Ghost routing, confirmation/cancel/source/expiry/replay/staleness, chained and informational/negative safety, and eight real-screen `onOpenInForge`/fallback/cleanup/no-media-write regressions. Widget fixtures explicitly drain real asynchronous work before reading the route.
- ARM64 debug APK built after the required native-hook rerun, clean source provenance verified: `artifacts/sovereign-tagger-pr92-554a217-arm64-debug.apk`, SHA-256 `59d8569921fa9020e27024d225458796a23979458bbfbead93599a90e8777980`. Evidence: private `local_ref/pr92-fix-gate/`.
- **Moto PASS** on USB Moto G `ZT4222BMWN`, accepted evidence `local_ref/pr92-moto-554a217-a14/moto-results.json`. Clean boot source and installed APK SHA match. Q2 actual Library tap plus contextual suggestion producer showed no unsolicited health chip; a native-typed explicit question returned the two synthetic hits. Twelve informational/negative/chained safety requests dispatched no scan, status mutation, Forge mount or queue action.
- Q1 text-origin, voice-origin and actual bulk-chip paths each left Pipeline empty before confirmation; actual CANCEL enqueued nothing; actual `Confirm queue` taps sent exactly A/B through the real Pipeline callback without running the batch. Action evidence retained `ghost/voice` across a text-origin confirmation chip. Q3 numbered synthetic selection exercised both fallback and real mounted Sentinel `onOpenInForge` paths: exact filename suggestion in production Forge, route disposal cleared its callback, no SAVE or extraction, unchanged WAV SHA-256. Current-song rename phrasing is host-tested only; its Moto substitution avoids targeting the existing private playback queue.
- Cleanup PASS: synthetic WAVs/cache Sentinel store/accessibility XML removed, in-memory real store/heavy hook restored, temporary UI and debug process stopped. Existing idle playback queue/index unchanged; protected library/store/credentials/preferences byte digests and first-install time preserved; no changed preference keys. Android's source-managed widget title/artist/playing snapshot is separately classified runtime bookkeeping. The first upgrade/early tooling attempts remain preserved, including initial startup bookkeeping changes; they are not mislabeled as passing acceptance.
- Voice-origin commands are recognized-transcript injection through the production overlay, **not microphone/STT acceptance**. No real library scan, batch EXECUTE, tag writer, direct rename, public export or provider-row insertion was performed. The fixed APK remains installed, app force-stopped.
- **Pushed** `554a217a2b651cbc02d21d2f4856e11747a635ab` normally to `origin/ghost-sentinel` after asserting host/Moto/cleanup evidence, clean source and unchanged remote base. Remote branch SHA verified; receipt `local_ref/pr92-fix-gate/push-results.json`. No merge, PR-state change or #93 rebase performed. Fresh CI on the new head is distinct from the original `7aad717` green jobs and must be checked before merge.
- Primary `main` remains at `a047f9b` with only local uncommitted handoff/gotcha notes; no proprietary material, QA helper/evidence or APK was published. Earlier source-only busy-hook, scan-notification and restart-status findings remain follow-ups, not covered by this safe no-real-scan smoke.

### Historical failing gate — PR #92 Ghost/Sentinel (`7aad717`, 2026-12-01; SUPERSEDED BY FIX ABOVE)

- Operator authorized host tests and Q1/Q2/Q3 Moto verification only: **Q1 requires confirmation for >1 item; Q2 ask-only; Q3 Forge-prefill only**. Conditional merge #92 / rebase #93 does not proceed because this gate is non-green. No source fixes or PR actions were performed.
- Exact #92 head `7aad71724b9100b604051b427b60b27fde969694`, open/draft, base `main` at `aed8aaf78138615bf9c84df8beac6953477225bf`; three remote CI jobs green. #91 was merged upstream by the operator at `aed8aaf` after its successful gate below. Primary local `main` stays at `a047f9b` with the existing three uncommitted handoff notes; isolated `.claude/worktrees/pr92` is clean at `7aad717`.
- Existing host suites passed: **234/234 Flutter tests**, **45/45 Python tests**. Strict analysis is **not clean**: one informational `unnecessary_brace_in_string_interps` at `lib/services/ghost_brain.dart:1546`. CI uses `--no-fatal-infos`, explaining the green CI result.
- Additional synthetic operator-policy tests: **5 passed / 6 failed**. Q1 fails in all three bulk paths: typed command, voice-originated command and `Send these to Pipeline` chip each immediately hand off `[A, B]`, with `Queued 2`, before any second confirmation (`ghost_brain.dart:1641-1652`). This is not the agreed >1-item policy.
- Three further command-safety failures reproduced: `how do I run a scan?` and `do not run a scan` each dispatch a scan; `how do I know this cannot be fixed?` marks the current synthetic hit uncompletable. `_sentinel` executes before the question guard (`ghost_brain.dart:1308-1315`), and its substring triggers ignore informational/negative intent (`1669-1697`).
- Q3's exact rename-to-policy phrase passed the host dispatch check: one Sentinel Forge prefill, zero metadata-extraction requests. Source review confirms Forge writes remain behind SAVE. Q2 Library-open source does not execute a health action, but its contextual tutorial does offer `What needs fixing?`; strict ask-only interpretation of that static chip needs explicit disposition. Neither is a completed Moto acceptance.
- **Fail-closed:** no #92 APK was built/installed and no real Moto queue, scan, status, tag or filename action was attempted. All failing cases used synthetic spies. The last APK installed by this agent is the accepted #91 `285d1ab` build. No merges, rebases, pushes, commits or PR-state changes were performed.
- Evidence: private `local_ref/pr92-gate-7aad717/host-results.json`, `operator-policy.log`, and `source-review.md`; reviewer fixture `.claude/worktrees/review-fixtures/pr92_q1_gate_test.dart` is ignored. The read-only source audit also flags nullable-status list filtering, the unwired Forge/Pipeline busy hook, scan notification timing and restart freshness/status reporting; these are recorded as source-only findings, not device-proven failures.
- **Next:** author fixes for bulk confirmation and informational/negative intent guards, committed regression coverage and the lint, then re-gate the new exact head before safe Moto testing. Do not merge #92 or rebase #93 on the current results.

### Historical completed re-gate — PR #91 fixes (`285d1ab`, 2026-12-01; subsequently merged upstream)

- Operator requested re-gate only: execute the new CSV regressions and full Flutter suite on `285d1aba66bedd7732266e42b60fe526fb0db1bc`, then Moto re-smoke of RESUME/RUN SCAN layout and a neutralized `=1+1` CSV cell. No merge or #92–#94 advancement authorized.
- Verified remote #91 remains open/draft, mergeable, with all three checks successful. Compared against `cffcb32`: the action row is now a `Wrap`; CSV text cells starting with `= + - @ | %` after leading whitespace receive an apostrophe prefix; six committed CSV regression tests are present. The PR body now states that full records are preserved but order is not guaranteed, and keeps timestamped filenames.
- Reused `.claude/worktrees/pr91` only after confirming it clean, switching its detached checkout from the known `cffcb32` to `285d1ab` without discarding edits. Primary `main` and its existing local handoff changes were preserved.
- **Host re-gate passed:** strict analysis clean; targeted `test/sentinel_export_test.dart` **6/6 passed**; full Flutter suite **234/234 passed**; Python **45/45 passed**; ARM64 debug build passed without a native-hook rerun. Verified clean build provenance and retained `artifacts/sovereign-tagger-pr91-285d1ab-arm64-debug.apk`, SHA-256 `9f6dd03636ad5bbd449de10aaccdc023b64e55cfb7154fe72f89dbed5860a437`.
- **Moto re-smoke passed:** upgraded wireless Moto G `ZT4222BMWN` in place to the verified `285d1ab` APK; clean boot source, 534 filters and matching installed APK SHA-256 confirmed. Actual native exports again passed ALL 3 / SELECTED 2 / FILTERED 1 synthetic records with JSON/CSV readback.
- Both gate fixes accepted: with RESUME visible, RUN SCAN renders **one text line at 109.28 x 48.0 dp**, with RESUME wrapped onto the next row rather than squeezing RUN SCAN. Screenshot: `local_ref/pr91-gate-285d1ab/resume-controls-moto.png`. Native CSV contains literal `'=1+1`; JSON preserves the original `=1+1` value. The six committed CSV regressions executed successfully, rather than relying only on CI status.
- Synthetic records and the RESUME layout condition were seeded only in the temporary screen's memory. No real scan was interrupted/resumed and no persisted hit-list was replaced. All six synthetic Downloads files/provider rows, temporary XML, debug route and debug attachment were removed. Real Sentinel store fingerprint and original first-install timestamp remained unchanged; the fixed `285d1ab` APK remains installed.
- **Disposition:** #91's requested re-gate is complete and the two earlier blockers are cleared; ready for the operator's merge decision, but the PR remains draft/unmerged. No source fix, commit, push or PR-state change was made locally. Primary `main` remains at `a047f9b` with only local uncommitted handoff notes; #92–#94 remain untouched. Authoritative new evidence is private under `local_ref/pr91-gate-285d1ab/`; the failing-head evidence remains separately preserved.

### Earlier review — PR #91 slice 3 / S7 export (`cffcb32`, 2026-12-01; NOT merged)

- Operator requested review/verification of **#91 first** in the draft stack #91 -> #92 -> #93 -> #94. No merge authorization; do not advance the other slices automatically. Verified #91 head `cffcb32ebec6b2515cd4def7360199de4c22096d`, base `a047f9b`, two changed Dart files and all three CI checks successful.
- Isolated clean checkout: `.claude/worktrees/pr91` (detached at `cffcb32`). Primary `main` remains at `a047f9b`; no application source, PR branch, draft state or remote history was changed. The handoff documents contain local, uncommitted review notes.
- **Host gate passed:** strict `flutter analyze --no-pub` clean; **228/228 Flutter tests** and **45/45 Python tests** passed. ARM64 debug build passed after the one required native-hook rerun. Clean provenance (`sourceDirty: false`) and APK digest verified; retained `artifacts/sovereign-tagger-pr91-cffcb32-arm64-debug.apk`, SHA-256 `05e6b9d038dfac16a1a5bb25253cfbb4b3f67c15fee966f8fabf9d216fc27491`.
- **Moto gate:** installed in place on wireless Moto G `ZT4222BMWN`; matching installed APK hash, clean source `cffcb32` and 534 FFmpeg filters verified. Actual EXPORT taps wrote matching timestamped JSON/CSV pairs for **ALL 3 / SELECTED 2 / FILTERED 1** synthetic records. Checkbox selection, CLEAR and search exercised the visible controls. Read back full JSON records, CSV header, quoted/comma-containing names and semicolon-joined issues; scope/status labels correct.
- Fixtures were seeded only into the temporary screen's memory through debug attach. No real library scan, persisted hit-list replacement, credential change or media-file edit. All six synthetic Downloads files/provider rows and the temporary UI/debug session were removed; the persisted Sentinel store fingerprint and original first-install timestamp were preserved. PR #91 remains installed on the Moto. An initial wireless drop interrupted the first attempt; the completed evidence is `local_ref/pr91-gate-cffcb32/moto-results.json`.
- **Review verdict: fix before merge.** (1) `sentinel_screen.dart:832-836` adds EXPORT to a single unwrapping action row; with RESUME available, RUN SCAN collapses into a one-letter-per-line strip on the Moto. Screenshot: `local_ref/pr91-gate-cffcb32/resume-controls-moto.png`. The matching widget layout case reports 113 px overflow using the test font; the physical font instead collapses RUN SCAN without an overflow log. Use an adaptive/wrapping layout. (2) `sentinel_store.dart:452-456` escapes CSV punctuation but not spreadsheet formulas; a synthetic filename `=1+1` reaches the CSV unchanged. Neutralize formula-leading text cells while preserving raw values in JSON, and add regression coverage.
- **Claim clarification:** ALL JSON includes every full record, but UI sorting changes hit order relative to the persisted store. The PR body's "matches the on-device store exactly" claim therefore fails a full-snapshot equality check; preserve store order for ALL or narrow the claim. This is an ordering discrepancy, not missing record fields.
- Reviewer-only export tests: **9 passed / 3 failed** (layout, formula safety, exact-snapshot ordering). These are not committed regressions in the two-file PR. Authoritative log: `local_ref/pr91-gate-cffcb32/reviewer-tests-verified.log`; fixture source retained as `.dart.txt` in that directory to avoid contaminating the primary checkout's analysis. Host/native evidence is private under the same directory.
- **Historical next actions resolved:** source fixes, committed CSV regressions, ordering-claim clarification and fix-head re-gate are recorded above at `285d1ab`. Timestamped filenames were kept. #92–#94 remain unreviewed and unmerged.

### Latest delta — Analyzer dependency-state repair + wireless Moto native EQ evidence (2026-12-01)

- The post-build cleanup removed `.dart_tool/package_config.json`. The Flutter SDK and both package manifests were intact; missing package resolution caused the cascading Flutter import/type errors, including those in vendored `audio_waveforms`.
- Restored generated dependency state with `flutter pub get --enforce-lockfile`. No application source, vendored source, dependency versions or lockfile changes were needed. Keep `.dart_tool/package_config.json`, `.dart_tool/package_graph.json` and `.flutter-plugins-dependencies` when reclaiming build space; otherwise restore dependencies before opening the project. Restart the IDE's Dart analysis server if it retains stale diagnostics.
- Verified `flutter analyze --no-pub`: **No issues found** (12 s); `flutter test --no-pub --reporter expanded`: **228/228 passed** (40 s). The first test wrapper stopped on an FFmpegKit stderr message because PowerShell treated it as a terminating error; rerunning with merged subprocess output and checking the actual exit code passed.
- Repository audit after fetch/prune: `main` and `origin/main` matched at `e3508ea`, only `main` remained locally/remotely, PR #89 was merged at `6ec90ef` with all three checks successful, and no open PRs targeted `main`. The clean-room EQ source/tests are tracked; local mining material remains untracked.
- Closeout cleanup is limited to regenerated `build/test_cache/` and `build/unit_test_assets/`; dependency configuration, native-hook/shared caches, private references and the preserved APK remain intact. The host APK still hashes to `dfc3f8b69389ce4b92611d1dde05b9fc11523ab06dc8eb60f8624baa6652312c`.
- **Wireless identity/install:** The initial USB-only lookup missed the connected Moto. Resolve wireless targets from `adb devices` and verify `getprop ro.serialno == ZT4222BMWN`, rather than assuming `adb -s ZT4222BMWN` works over Wi-Fi. The installed APK matches the preserved host hash; `firstInstallTime` remains `2026-10-04 16:04:52`. Operator-approved app restart confirmed source `3d77877` and 534 FFmpeg filters; no reinstall or app-data clear.
- **Native EQ evidence:** A temporary Flutter debug attach exercised the installed Workbench's compiled `_filtersForOperation` / `_audioCodecArgs` and serialized `FFmpegExecutor` with synthetic one-second 48 kHz stereo WAVs in app cache. Boosted Sub Punch, Flat Curve and manual fallback each returned **FFmpegKit `0`**, one audio/no video streams, `1000 ms`, and `192,078` bytes. Sub Punch's seven-filter chain begins `volume=-4dB`; Flat Curve remained selected with nonzero manual bands but produced no filters or `-af` argument; manual fallback emitted five filters. Runtime search/category helpers returned the expected preset/category results.
- Full native session commands, return codes and logs are retained privately in `local_ref/eq-runtime-2026-12-01/5dd104561069454590b6794662b86872.json`. Synthetic device media/report were deleted and the debugger detached. **Boundary:** this is fresh compiled-route/native execution evidence, not a new picker interaction or MediaStore-publication run; the earlier UI acceptance remains recorded below.

### Latest operation — Fresh Moto G build/install (`3d77877`, 2026-12-01)

- Fast-forwarded `main` from `971927d` to `3d77877` (PR #90, yt-dlp default player clients). Built from a clean checkout after `flutter clean` and `flutter pub get`.
- ARM64 debug build required one additional build pass after FFmpegKit's native hook requested a rerun. The final pass succeeded without that warning; preserved APK: `artifacts/sovereign-tagger-3d77877-arm64-debug.apk`, SHA-256 `dfc3f8b69389ce4b92611d1dde05b9fc11523ab06dc8eb60f8624baa6652312c`.
- `adb install -r` succeeded on Moto G `ZT4222BMWN`; cold launch returned `Status: ok`. Installed APK SHA-256 matches the host artifact, boot provenance reports `3d77877cfdc4cda05f66ab6169cead242d1364fb`, and FFmpeg registered 534 filters. First-install timestamp remained unchanged; no uninstall or app-data clear was performed.
- Scope: build/install and boot verification only; no new feature or media-render acceptance run. Operator subsequently approved committing and pushing these three handoff documents by explicit path.
- Cleanup reclaimed 4.19 GiB: removed generated Flutter/Gradle/Kotlin/CMake/Python/pytest caches and the known superseded APK after verifying the preserved APK hash. Private provenance copies remain in gitignored `local_ref/build-3d77877/`; source, tests, other local references, SDK and shared dependency caches were preserved. Dependency state removed by this cleanup has now been restored; see the repair entry above.
- Remote audit: PR #90 is already merged, no open PRs target `main`, and local/remote branch inventory contains only `main`; no additional merge or branch deletion is needed.

### Latest delta — PR #89 merged + clean-room parametric EQ engine (`6ec90ef`, 2026-11-30)

- **Merge:** PR #89 was marked ready and squash-merged to `main` at `6ec90ef` (25 files, +4,686/−1,669). CI: `build` pass (2m15s), `Android debug android-arm64` pass (8m1s), `Android debug android-x64` pass (9m56s); `mergeStateStatus: CLEAN`. `git fetch origin --prune` was run afterward; remote-tracking refs only, no branches deleted.
- **Clean-room EQ engine:** [`parametric_eq_presets.dart`](file:///c:/sovereign_tagger/lib/workbench/parametric_eq_presets.dart) ships 12 original house presets with unique slug `id`s across General / Headphones / Speakers / Voice-Podcast. `buildParametricEqFilters(preset, {sampleRateHz})` clamps bands at/above Nyquist; `recommendedPreampDb` returns −max positive boost; `searchParametricEqPresets` / `findParametricEqPreset` support the picker.
- **Workbench wiring:** [`tab_workbench.dart`](file:///c:/sovereign_tagger/lib/tabs/tab_workbench.dart) Parametric EQ now has search + category filter + id-keyed preset dropdown; active presets prepend `volume=<preamp>dB` when negative, manual 5-band sliders remain the fallback. [`dsp_builders.dart`](file:///c:/sovereign_tagger/lib/workbench/dsp_builders.dart) exposes `buildAudioFilterChainArg`, so Flat Curve's empty chain never emits `-af ""`.
- **IP hygiene:** the 271 mined jetAudio curves and REA notes live only in gitignored `local_ref/`; no third-party preset data or local absolute paths were committed.
- **Gates:** `flutter analyze --no-pub` clean, `flutter test` **228/228**, ARM64 debug APK built (`aa052757ee7455a22c2626aa7b1ac23d317ee124a2bbdbdd06cd2a352479f5da`). Moto G `ZT4222BMWN` (Android 16) smoke: picker search/category/selection clean (no overflow or stale-dropdown assertion), Sub Punch render success (MediaStore `1000268185`), Flat Curve success (`1000268188`), manual-slider fallback success (`1000268189`). Limitation: no literal FFmpegKit command in logcat; success evidenced by UI status and MediaStore writes.
- **Next:** decide whether to open a separate PR for a device-curve importer using MIT-licensed AutoEq data in the same `ParametricEqPreset` schema.

### Earlier delta — PR #01 Chaquopy-Aware Overlay `yt-dlp` Updater (`fix/p0-chaquopy-overlay-updater`, 2026-11-14)

- **Chaquopy overlay runtime & bootstrap:** Kept Chaquopy APK `.imy` + `AssetFinder` immutable; added persistent writable overlay `<filesDir>/sovereign_py_overlay/` (`slots/`, `staging/`, atomic `active.json`) initialized on startup by [`PythonRuntime.kt`](file:///c:/sovereign_tagger/android/app/src/main/kotlin/com/sovereigntagger/PythonRuntime.kt) -> [`overlay_bootstrap.py`](file:///c:/sovereign_tagger/android/app/src/main/python/sovereign_yt/overlay_bootstrap.py) **before** `sovereign_yt.bridge`, `doctor`, or `yt_dlp` imports. Exposed `BuildConfig.YTDLP_BUNDLED_VERSION` from the single Gradle pin in `android/app/build.gradle`.
- **Hardened staging & rollback ([`updater.py`](file:///c:/sovereign_tagger/android/app/src/main/python/sovereign_yt/updater.py)):** Enforced HTTPS + GitHub host pinning across redirects, mandatory OpenPGP V4 RSA-4096 `SHA2-256SUMS.sig` signature verification against pinned `yt-dlp` release key (`AC0CBBE6848D6A873464AF4E57CF65933B5A7581`), `SHA2-256SUMS` verification, streaming download/member/uncompressed/ratio/traversal/symlink/hardlink/binary guards, `requires-python` check, release tag match, CalVer downgrade rejection, cross-process `overlay_file_lock` + `fsync_directory` serialization, read-only `get_status` no-mkdir invariant, bounded corrupt manifest retention (`<= 3`), stale staging pruning on bootstrap, `pending_activation` next-restart model (no in-process hot swap; premature-import detection), `YoutubeDL` instantiation smoke test, and automatic rollback to previous slot or bundled `.imy`.
- **Option B helper dependency model & Settings telemetry:** Retired runtime `pip` full-stack trigger from `SettingsScreen`; `execute_full_scorched_earth` / `updateFullStack` MethodChannel now returns `requires_apk_update` (`apk_managed_packages: ["mutagen", "lyricsgenius"]`) with zero mutation. Added `getUpdaterStatus` and minimal overlay telemetry in `bridge.capabilities()` and [`settings_screen.dart`](file:///c:/sovereign_tagger/lib/screens/settings_screen.dart).
- **Verified gates on `fix/p0-chaquopy-overlay-updater`:** Python `unittest` (`31` tests OK w/ RSA V4 OpenPGP signature tests, cross-process `overlay_file_lock` contention, quarantine pruning, stale staging cleanup, and isolated subprocess restart/rollback tests), `flutter analyze --no-pub --no-fatal-infos` clean, `flutter test --no-pub` (`212` tests passed), `:app:testDebugUnitTest --no-daemon` passed (`PythonOverlayContractTest`), ARM64 (`sha256=550b485e...`) & x64 (`sha256=d7e0e2d8...`) debug APKs + unsigned `:app:assembleRelease` fail-closed guard + signed R8 `arm64-v8a` release build (`4bd7474`, `344.0MB`, `mapping.txt` `36,118,726` bytes, ephemeral keystore removed) OK; full 6-phase P0–P2 hardware acceptance passed on BLU `B160V` (`7040016025040287`, Android 14 / SDK 34: `phase1` `76.166s` -> `phase2` `61.851s` -> `phase3` `51.757s` -> `phase4` `48.856s` -> live GitHub + `.sig` `phase5` `89.807s` -> `am force-stop` live overlay activation `phase6` `61.353s`, `com.sovereigntagger` untouched & acceptance packages uninstalled; earlier 4-phase run passed on Moto G `ZT4222BMWN` at `276f6ce`). See [docs/chaquopy-overlay-updater.md](../docs/chaquopy-overlay-updater.md).
- **Next queued PRs (explicitly deferred):** Backup/export `Downloads/sovereign_config.bin` collision isolation; On-Board Python Doctor redesign; local build cache & CI hygiene.

### Earlier delta — Combined `main` post-merge Moto G integration audit (`894e4b3`, 2026-11-14)

- PR #87 merged into `main` at `894e4b368e44a1f2a59f17b69533330340a48516` (`Dart` CI `43617197244` & `Android native build` CI `43617197241` green; `fix/p0-updater-crash-window-serialization` pruned). Host checks on clean `main` (`894e4b3`): Python `unittest` **37/37**, `flutter analyze --no-pub` clean, `flutter test --no-pub` **213/213**, `:app:testDebugUnitTest` clean.
- Non-destructive combined-`main` integration audit executed on Moto G (`ZT4222BMWN`, Android 16 / API 36; BLU View 5 `7040016025040287` untouched):
  - **In-place upgrade & data preservation:** `adb install -r` of clean `894e4b3` ARM64 debug APK (`d022fc432d0fa524c134febd0a4994f74bfcfe1086c37063a76560c98e5c8898`) preserved `appId=10821`, `Signing KeySets: 560`, `firstInstallTime=2026-10-04 16:04:52`, `sovereign_credentials_v1.xml` (`1e1b1615...`), `FlutterSharedPreferences.xml` (`2bbdf28b...`), `sovereign_library.json` (`1b2f6f00...`), `acrcloud.xml`, Whisper (`147.9 MB`), Whistle (`16.9 MB`), and EmbeddingGemma weights (`179.1 MB` + tokenizer + vectors).
  - **Boot provenance & Settings diagnostics:** `BOOT: BUILD PROVENANCE: sha=894e4b368e44a1f2a59f17b69533330340a48516`, `BOOT: FFmpeg armed: 534 filters registered (full+gpl)`, `GRABBER CAPABILITIES: {"status": "success", "ffmpeg": true, "ffmpegkit": true, "ffmpegkit_version": "9d4ca21", "ytdlp": "2026.10.26"}`; Settings `ON-BOARD PYTHON DOCTOR -> DIAGNOSE` (`yt-dlp 2026.10.26`, `Registry 5 rules`, zero hits), `RUN SECURITY & INTEGRITY SELF-TEST` (9/9 `PASS`), `CRASH RECOVERY VAULT [0 PENDING]`, and idle/enabled updater buttons.
  - **15-band EQ playback & atomic Save/Discard:** Disposable 60 s 48 kHz WAV playback attached `dynamics15 bands=15` (`session 5585`, `AudioFlinger` `Dynamics Processing` ID `9411` + `Loudness Enhancer` ID `9403`, zero duplicate `Equalizer`); live `25 Hz` slider drags (`0.0 -> +9.0` and `+9.0 -> -9.0 dB`) streamed `channelsMatch=true` stereo readbacks without mutating saved disk prefs; `SAVE PRESET` persisted `9.0`, `UNSAVED PRESET -> DISCARD` reverted native DSP to saved `9.0`; `KEYCODE_HOME` background playback advanced `Frames written` (`110579712 -> 110678016`); `am force-stop` tore down all sessions/effects. Test WAV and temporary records removed cleanly; prefs/library restored to exact pre-audit digests.
  - **Isolated updater acceptance re-run:** Built `:app:assembleUpdaterAcceptance` + `:app:assembleUpdaterAcceptanceAndroidTest` on `894e4b3`, passed `phase=failure` (`45.467s`) -> `am force-stop` -> `phase=restart` (`38.807s`) -> `phase=all` (`102.185s`), uninstalled test packages cleanly, and verified `com.sovereigntagger` unchanged. See [post-merge-integration-audit.md](../docs/post-merge-integration-audit.md) (explicit boundaries: no live GitHub/`pip` mutation on `com.sovereigntagger`, no signed `release` APK test, no external acoustics/BT sweep, no physical API 26–27 `legacy` device).

### Earlier delta — PR #87 transactional updater rollback & isolated Moto G acceptance (2026-11-14, merged at `894e4b3`)

- PR #87 (`fix/p0-updater-crash-window-serialization`, merged into `main` at `894e4b368e44a1f2a59f17b69533330340a48516`) completes transactional rollback evidence preservation and isolated Moto G acceptance on top of merged PR #86 (`f48b865`). App code and tests landed cleanly at `1c9bae7a9c55fd22837c693f61d389ac14257edf`; follow-up build fix `80d85462b4fb848657936a733850d5128d950e0d` gated `create("updaterAcceptance")` and `updaterAcceptance*` configurations in `android/app/build.gradle` behind `-PupdaterAcceptanceTest=true` after Android CI (`Flutter 3.50.0`) flagged `applicationIdSuffix` propagation into `:android_file_picker`.
- `updater.py` now checks `shutil.rmtree` errors during `_recover()`, verifies live target integrity before removing backup/staging/journal files, retains backup and journal with `recovery_required: true` / `recovery_error` when recovery fails, propagates core recovery status through `execute_full_scorched_earth()`, and surfaces `RECOVERY REQUIRED:` in `SettingsScreen` for both `updateCore` and `updateFullStack`.
- `MainActivity.kt` delegates `updateCore`/`updateFullStack` through `CoreUpdaterBridge` (production implementation in `src/production/kotlin`; fail-closed isolated acceptance implementation in `src/updaterAcceptance/kotlin` compiled only when `-PupdaterAcceptanceTest=true` for `com.sovereigntagger.updateracceptance`).
- Verified local gates at `80d8546`: Python `unittest` **37/37** passed (`24` in `test_transactional_updater.py`; **15/15** stress runs clean at `1c9bae7` base); `flutter analyze --no-pub` clean; `flutter test --no-pub` **213/213** passed (`7` in `test/updater_settings_test.dart`); `flutter build apk --debug --no-pub --target-platform android-arm64` built cleanly (`app-debug.apk` SHA-256 `9ced77fa...`); `./gradlew.bat :app:testDebugUnitTest` passed. GitHub Actions CI passed on `bed4c75a392a09875cf86ecf8be2d94b005d63b8` (`Dart` & `Android native build` `arm64`/`x64`).
- Clean-provenance (`source_dirty: false`) post-`80d8546` Moto G (`ZT4222BMWN`) acceptance executed directly on `bed4c75a392a09875cf86ecf8be2d94b005d63b8` (APK SHA-256 `cc0bf57181102ef3246e215b62b3df6bd6b924c3b7b726f7f020fc33778a408f`): `failure` (`pid: 27934`, `51.794s`) -> `am force-stop` -> `restart` (`pid: 29050`, `39.597s`) and `all` (`pid: 29408`, `43.044s`) all passed (`OK (1 test)`), proving backup SHA-256 (`e902e556...`) and journal preservation across process restart, `"RECOVERY REQUIRED"` UI surfacing, retry recovery/upgrade, untouched Chaquopy runtime (`yt_dlp` `2026.10.26`), and untouched `com.sovereigntagger` (`appId=10821`). Acceptance packages were uninstalled afterward; see [transactional-updater-acceptance.md](../docs/transactional-updater-acceptance.md) for verified evidence and remaining fixture/pip/release limitations.

### Earlier delta — PR #86 atomic Save recovery (2026-11-14, merged at `f48b865`)

- PR #86 remains open, ready for review and unmerged. The atomic Save amendment was recovered from local edits on `feat/p1-independent-15-band-dsp` at baseline `825978e027263b138613bc4dadd97452b1fafaec`. Exact pushed commit and CI evidence are recorded in the PR description. Remote `main` was verified at `b8d5c29a07bf1f75563250f3356def5369537bbd`.
- Baseline Dart run `43577428020` and Android native run `43577428018` passed at `825978e`. The amendment's local end-of-phase gates also passed: Genesis/comment/mojibake checks, strict Flutter analysis, **206/206 Flutter tests** (zero skips), and **5/5 executed Android JVM tests** (zero skips). The 12 added Save regressions include both post-Save interleavings, repeated Saves, pending Discard, failed preference writes/retry, final-write acknowledgement, native failure and disposal. No new device smoke was performed.
- The recorded live-slider Save/Discard re-smoke used source commit `152a5e5280cfd9ea046e38151adb6ee258a3f64a`; `825978e` only updates `docs/independent-15-band-eq.md`. Physical tests used local clean debug APKs, not downloaded CI artifacts. External acoustic/loopback measurement, wired/Bluetooth route switching, release-build acceptance, and physical API 26–27 fallback remain unverified.
- Recovered the uncommitted immutable-snapshot FIFO and four regression cases without resetting or discarding local work. Save commands cannot coalesce; native application and all fifteen preference writes use the tap-time snapshot. Only confirmed persistence advances `_saved`; later edits remain dirty. Checked writes roll back prior preferences on failure and report failed rollback; native-apply failure is reported separately from successful persistence.
- Added pending-Save navigation protection, frozen editing during Discard, correct committed-baseline restoration, and mounted checks for asynchronous completion. Expanded deterministic tests cover overlapping Saves, pending Discard, preference failure/retry, final-write confirmation, and disposal.
- Source/diff review found only intended EQ source, tests and documentation changes; original edits were preserved. The next milestone is the merge decision after the new-head CI evidence linked in PR #86 is green. Do not merge in this session. PR #87 transactional updater acceptance remains separate.

### Earlier session context

**Date:** 2026-11-13
**Phase:** All 15 draft PRs (#71–#85) reconciled, merged to main, and closed. `flutter analyze` 0 issues; `flutter test` 183/183 passed; Python 22/22 passed. P1 device-acceptance pass on the Moto G (`ZT4222BMWN`) complete: voice fallback 7/7, transactional updater test-verified, Keystore/MediaStore/Workbench gates green.

**Standing operator directives (2026-11-13, still in force):** Complete Implementation PRs only — source change + regression tests + integration + CI + acceptance evidence; containment fixes and CI-only PRs do not qualify. Disposable test media and credentials only; never overwrite the real Genius/ACRCloud credentials during device testing. Do not record private audio contents in logs.

## What shipped — P1 Device Acceptance: Grabber FFmpeg bridge, Keystore, MediaStore, Voice Fallback (2026-11-13)

1. **Grabber FFmpeg capability false-negative fixed (PR #85, branch `fix/p1-ffmpegkit-ffi-bridge` @ `10f8e52`)**:
   - Root cause: `capabilities()` imported `com.arthenica.ffmpegkit.*`, which is absent from the
     APK — `ffmpeg_kit_extended_flutter` is an FFI package (empty 22-byte `classes.jar`; the only
     Java class is `com.akashskypatel.ffmpegkit.FFplayKitAndroid`; `libffmpegkit.so` exports 114
     C symbols).
   - Fix: load `libffmpegkit.so` via ctypes and bind the C API (`ffmpeg_kit_execute`,
     `ffprobe_kit_execute`, session getters). Only a successful patch is cached so transient
     failures retry; failures still surface in `capabilities()`.
   - Tests: `test/python/test_ffmpegkit_bridge.py` (+7). CI green (arm64 7m41s, x64 8m7s, Dart 1m34s).
   - Device: Moto G reports `GRABBER CAPABILITIES: {"ffmpeg": true, "ffmpegkit": true, "ffmpegkit_version": "9d4ca21"}`.
2. **Keystore P0 — PASS on device.** Disposable `hf_token` saved via WRITE TO KERNEL; vault
   `sovereign_credentials_v1.xml` gained `hf_token` with zero plaintext residue in
   `FlutterSharedPreferences.xml`; restart + relaunch showed the field masked (retrieval PASS).
3. **MediaStore + Workbench P0 — PASS on device.** EXECUTE ON THE MACHINE (EXTRACT AUDIO /
   VIDEO TO MP3) published `workbench_1794552462031.mp3` (6,510,013 B, `is_pending=0`, valid
   ID3v2.4). `StorageBridge.kt:141-242` commits `IS_PENDING=1` → copy → readback digest compare
   → `IS_PENDING=0`, deleting the row on mismatch.
4. **Workbench pending-import recovery — PASS on device.** Staged payload + manifest carrying the
   real digest in `files/workbench_pending_imports/`; RECOVER PENDING LIBRARY IMPORTS → RETRY
   IMPORT produced a digest-identical MediaStore entry and emptied the pending dir.
5. **Voice fallback — 7 of 7 criteria PASS on device.** Whistle transcript; controlled Whistle
   failure (model removed + directory read-only + restart) drove the Whisper fallback, which
   returned `forge workbench. playlist equalizer ghost.`; the WAV reached the fallback intact;
   cancel mid-Whisper published nothing; post-restart Whistle transcription worked; corrupt/missing
   models → actionable error; evidence hygiene — no private audio in logs.
6. **Transactional updater rollback (PR #82) — implementation complete and test-verified.** The transactional updater stages the release tarball beside the live package, verifies structure/version/byte-compilation, then swaps with atomic renames and a durable state file. The live package is never deleted before its replacement is verified. Crash recovery via `recover()` rolls back an interrupted swap (backup restored) or completes a committed one (backup dropped). `execute_scorched_earth()` auto-recovers any dangling transaction before starting. `update_python_stack()` records installed versions before upgrade and reinstalls previous versions if pip fails. Settings screen re-wired to the `ytdlp` channel (`updateCore` / `updateFullStack`) with honest status reporting including the `partial` outcome. 9 transactional Python tests + 2 doctor tests pass; 190 Dart tests pass; `flutter analyze --no-pub` clean. **On-device verification deferred per operator constraint** (avoid destructive updater tests against the installed runtime; Chaquopy filesystem behavior, GitHub reachability, and atomic-rename semantics on Android storage would need a device smoke but are not required for merge).
7. **Known finding:** the Whisper fallback is slow on the Moto G — roughly two minutes for a
   ~7 second clip (pure CPU inference on a 147 MB model). Correct, but not quick.

## What shipped — Stage B.8–B.10: Executor Hook Race Closure, Pre-Publication MediaStore SHA-256 & Concurrency Suite (2026-11-12)

1. **FFmpeg Startup Cancellation Window & Lifecycle (B.8)**:
   - In `FFmpegExecutor._drain()`, closed the startup cancellation race window by checking `_canceledDescriptions` across three distinct checkpoints: before awaiting `beforeExecuteHook`, immediately after `await hook()`, and immediately following `FFmpegSession.create()`. If cancellation is requested while `beforeExecuteHook` is in-flight, the job aborts immediately without launching the FFmpeg binary.
   - In `TabWorkbench.dispose()`, added `_activeQueue?.cancel(); _activeQueue = null;` to ensure active batch tasks are cancelled immediately upon tab departure or widget unmount, preventing orphaned processes and background MediaStore insertions.

2. **Pre-Publication MediaStore SHA-256 Verification & Rollback Logging (B.9)**:
   - In native `StorageBridge.addToMediaStore()`, added cryptographic stream hash verification (`destSha == srcSha`) *prior* to setting `IS_PENDING = 0` for Android Q+, asserting that the destination stream bytes match the source file SHA-256 before the media becomes visible to the OS or third-party players.
   - Added destination SHA-256 validation for legacy Android < Q prior to scanning.
   - Replaced silent error swallowing with structured warning and error logging (`android.util.Log.w` / `Log.e`) if `contentResolver.delete(uri)` returns `<= 0` during rollback.
   - Formalized transactional boundary: cancellation prior to `mediaStoreInjector` halts immediately and deletes staged temporary files; once MediaStore publication succeeds, the media is committed and the temporary copy is purged; if a failure occurs during native insertion, the destination entry is rolled back and the staged file is retained in cache.

3. **Real Concurrency Regression Tests (B.10)**:
   - In `test/workbench_queue_test.dart`, implemented a Completer-controlled `beforeExecuteHook` test proving that cancellation during hook execution aborts before `FFmpegSession` starts.
   - Implemented real executor-backed test proving that cancelling a Workbench batch task leaves unrelated concurrent tasks (e.g. forensics, grabber) untouched in the queue.
   - Implemented queue lifecycle cancellation test verifying that `WorkbenchQueue.cancel()` immediately halts the active job and skips all remaining jobs with `BatchJobStatus.skipped`.
   - Verified 145/145 Flutter unit and widget tests passing cleanly.

## What shipped — Stage B.5–B.7: Scoped Cancellation, Verified Import Commit & Monotonic Invariants (2026-11-12)

1. **Scoped Cancellation & Async Boundary Checks (B.5)**:
   - Tagged each Workbench FFmpeg job with a unique scoped descriptor (`workbench_${job.id}`), passing it to `FFmpegExecutor.execute(..., description: jobDesc)`.
   - In `WorkbenchQueue.cancel()`, invokes `FFmpegExecutor.cancelCurrent(description: _currentJobDescription)`, ensuring cancellation interrupts only the active Workbench task and never disturbs concurrent background sessions (forensics, grabber muxing, or audio audits).
   - Added `handleCancellationIfRequested` checkpoints across all asynchronous boundaries: loop start, post-`durationProbe`, post-`streamProbe` input check, post-`commandBuilder`, pre- and post-`FFmpegExecutor.execute`, post-`streamProbe` output check, and pre-`mediaStoreInjector`.
   - Cancellation at any point marks the job `BatchJobStatus.skipped` (with explicit reason `'Batch cancelled by user.'`), purges any staged temporary output immediately, and halts subsequent batch processing without misreporting cancellation as an execution failure.

2. **Verified Import Commit & Destination Readback (B.6)**:
   - In `WorkbenchQueue.execute()`, strictly validated the destination URI string returned by `mediaStoreInjector`.
   - If `mediaStoreInjector` returns null, whitespace, or throws, the queue checks if the staged file exists on disk: if present, it preserves the file in cache, records `outputUri = outPath`, and logs `CACHE ONLY ${job.fileName}: $outPath` without deleting the generated audio/video. If missing, it fails fast.
   - Only when a non-empty, valid content URI is returned is the staged temporary file purged from disk.
   - In native `StorageBridge.addToMediaStore()`:
     - Checked that `contentResolver.update(uri, values, null, null)` returns affected rows `> 0`.
     - Added independent destination readback assertion: opens `contentResolver.openInputStream(uri)`, counts readback bytes, and asserts `readbackBytes == file.length()`.
     - On short read or update failure, cleans up the MediaStore entry and throws `IOException`, guaranteeing transactional commit.

3. **Monotonic Progress & Expanded Test Suite (B.7)**:
   - Clamped batch progress calculation with `_maxReportedOverall = max(_maxReportedOverall, calculatedOverall)`, guaranteeing strictly non-decreasing progress even if FFmpeg stats events arrive out-of-order or with erratic timestamps.
   - Expanded unit test suite in `test/workbench_queue_test.dart` from 34 to **44 tests** (144 total repository tests) with fault-injection coverage:
     - Scoped cancellation description matching and active cancellation of Workbench sessions.
     - Early cancellation aborts at duration probe, stream probe, command builder, and output stream probe.
     - Preserving staged output as `CACHE ONLY` on null or empty MediaStore responses.
     - Automatic deletion of staged output only upon verified MediaStore commit.
     - Verification of monotonic progress across simulated out-of-order stats timestamps.
     - Unrelated active FFmpeg tasks remain unaffected by Workbench cancellation.

## What shipped — Stage B: Workbench Models & Batch Queue Hardening (2026-11-12)

1. **Output Contract & Format Override Fix (B.1)**:
   - Passed user-selected audio (`_targetFormat`) and video (`_targetVideoFormat`) formats to `WorkbenchQueue.execute()`, preventing default `.mp3` / `.mp4` overrides on batch conversions.
   - Refined `DspOperation` with `producesVideoOutput`, `producesAudioOutput`, and `requiresVideoInput`.
   - Fixed `Extract Audio (Video to M4A)` output verification: correctly asserts audio stream presence (`(outStreams['audio'] ?? 0) > 0`) instead of expecting a video stream on audio output.
2. **Native MediaStore Commit Safety (B.2)**:
   - In `StorageBridge.addToMediaStore()`, explicitly rejected null `openOutputStream(uri)` with `IOException`.
   - Verified that total bytes copied matches source file length (`bytesCopied == file.length()`), preventing 0-byte ghost imports.
   - On copy failure or short write, immediately purges incomplete MediaStore URI before throwing, guaranteeing staged files remain intact for cache recovery.
3. **Queue Lifecycle, Cancellation & Centralized Cleanup (B.3)**:
   - Wired active `_activeQueue` in `TabWorkbench` with an on-screen `CANCEL BATCH` action while running.
   - In `WorkbenchQueue.cancel()`, invokes `FFmpegExecutor.cancelCurrent()`, instantly interrupting running GPU/CPU FFmpeg sessions and skipping remaining queued jobs.
   - Wrapped per-job staging in `try-finally` with automatic cleanup for non-cached temporary outputs, eliminating temporary directory leakage across unhandled exceptions or cancellations.
4. **Monotonic Progress & Test Expansion (B.4)**:
   - Mapped batch progress as `overallProgress = (i + jobProgress) / totalJobs`, guaranteeing strictly non-decreasing progress across multi-file queues.
   - Expanded `test/workbench_queue_test.dart` to cover format override resolution (WAV, FLAC, WebM), M4A extraction classification, MediaStore injection failures with cache preservation, and monotonic progress calculation.
5. **Decoupled Data Structures & Enums (`lib/workbench/workbench_models.dart`)**:
   - Extracted `MixTrack` with path validation, gain, and pan bounds checking and `copyWith`.
   - Extracted `DspOperation` with centralized operation registries (45 total, 20 chainable, 8 video, 3 forensic, 20 preserve), categorization predicates (`isBatchable`, `isVideoOp`, `isForensicOp`, `isPreserveOp`), and lossless-preserving output extension resolver.
   - Extracted `BatchJob` and `BatchJobStatus` enum (`pending`, `running`, `completed`, `failed`, `skipped`) with filename extraction, status summaries, and execution tracking.
   - Extracted `MasteringTarget` with preconfigured presets for streaming (-14 LUFS), broadcast (-23 LUFS), podcast (-16 LUFS), and dynamic compression.
   - Extracted `AudioInspectResult` holding structured volume, silence, ReplayGain, and LUFS scan metrics.
6. **TabWorkbench Refactored**:
   - Replaced all inline batch loops and data models in `lib/tabs/tab_workbench.dart` with `WorkbenchQueue` and `workbench_models.dart`, removing obsolete `_MixTrack` class and duplicated operation lists.

## What shipped — Stage A: Workbench Pure DSP Modularization & Hardening (2026-11-12)

1. **100% Pure Audio DSP Command Builders (`lib/workbench/dsp_builders.dart`)**:
   - Extracted 100% of pure audio filter generators from `lib/tabs/tab_workbench.dart` into `lib/workbench/dsp_builders.dart`, adding 12 new pure builder functions: `buildMonoFoldFilter`, `buildInsertSilenceFilter`, `buildDeclickFilter`, `buildDeEsserFilter`, `buildLimiterFilter`, `buildMcompandFilter`, `buildHighpassFilter`, `buildTrimSilenceFilter`, `buildChorusFilter`, `buildCompandFilter`, `buildDenoiseFilter`, and `buildCompressorFilter`.
2. **Centralized Media Path & Time Parameter Validation**:
   - Added `validateMediaPath` enforcing non-empty and rejecting control characters (`\u0000`, `\n`, `\r`).
   - Added `validateTimeHms` enforcing strict `HH:MM:SS` format.
   - Enforced strict numerical bounds across limiters, compressors, de-essers, gains, pans, and filter parameters.
3. **Hardened Sequential Stream & Metric Parsers**:
   - Replaced naive index-based silence parsing with sequential state-machine parsing handling unclosed `silence_start` at EOF (`end: null`), consecutive starts, and boundary edge cases.
   - Hardened `parseLoudnormMeasurements` against missing `input_i` and malformed JSON payloads.
4. **Automated DSP Unit Test Suite (`test/workbench_dsp_test.dart`)**:
   - Added synthetic 44-byte RIFF/WAVE header + PCM16 sample generator (`createSyntheticWavBytes`) and verified format compatibility.
   - Added realistic integration probe fixtures for `volumedetect` (mean/max volume, headroom, sample count) and `ebur128` (Integrated LUFS, True Peak, ReplayGain delta).
   - Added comprehensive parameter validation and unclosed silence boundary test suites, expanding the test suite from 81 to 99 passing unit tests.
5. **TabWorkbench Refactored**:
   - Replaced all 13 inline filter cases in `_filtersForOperation` with the new builder functions; 100% of audio and video DSP operations in `tab_workbench.dart` now route through pure, standalone builders. Pruned 5 redundant private helper methods.

## What shipped — Phase 39 Audit Code-Fix Integrations (2026-11-12)

1. **OAuth Host Validation (P0 — PR #30)**:
   - Validates pCloud OAuth callback `hostname` against allowlisted `CloudRegion` hosts before saving tokens or sending authenticated API requests, eliminating host substitution risk. Added `test/cloud_host_security_test.dart`.
2. **Atomic Offline Cloud Cache (P1 — PR #24)**:
   - Preserves existing offline pCloud cache on replacement failures by staging to `.part` and atomically renaming upon verification. Added `test/cloud_cache_test.dart`.
3. **Isolated Cloud Download Staging (P1 — PR #25)**:
   - Isolates concurrent pCloud file downloads inside unique OS temporary directories (`Directory.createTemp`), preventing temporary file collision and truncation.
4. **Truncated Download Rejection (P1 — PR #32)**:
   - Enforces `Content-Length` verification on pCloud file downloads; rejects and purges partial media when received bytes do not match expected length.
5. **Fail-Closed Crash Recovery Scanning (P1 — PR #27)**:
   - Propagates platform-channel recovery scan errors rather than rendering an empty list; surfaces explicit error state and sentinel `-1` indicator in UI.
6. **UUID-Backed Recovery Transaction Identifiers (P1 — PR #29)**:
   - Appends random UUIDs to millisecond timestamps in `StorageBridge.overwriteMedia` backup/journal naming (`sov_rec_${time}_${uuid}.bak`), eliminating collision risk across concurrent writes.
7. **Documentation Drift & Dead Code Pruning (P3 — PR #26, #28, #37)**:
   - Pruned dead `SentinelNamingPolicy` wrappers (`stripNoiseAndNormalizeFeat`, `toTitleCase`).
   - Corrected documentation drift across `AGENTS.md`, `ARCHITECTURE.md`, `README.md`, `LICENSES.md`, `SECURITY.md`, and `CONTRIBUTING.md`.
8. **6-Module Architecture Decomposition Blueprint Authored**:
   - Authored `.blueprints/ARCHITECTURE_DECOMPOSITION.md` defining 3-stage modularization plans for `tab_workbench.dart`, `settings_screen.dart`, `ghost_brain.dart`, `tab_grabber.dart`, `main_shell.dart`, and `StorageBridge.kt`.
9. **Permanent Audit Register & Work Orders Landed (PR #31, #33, #34, #35, #36, #38)**:
   - Landed `docs/remote-audit-2026-11-12.md` and five dedicated work-order specifications in `docs/audit-workorders/` covering Python updater rollback safety, pCloud OAuth state/Keystore token storage, voice fallback, media integrity verification, and Sentinel/native dead-ends.

## What shipped — Phase 38.3 PR #23 Review Hardening & Revisions (2026-11-12)

1. **Disallow Blind Trust in `STATUS=COMMITTED`**:
   - In `StorageBridge.recoverPendingOverwrites()`, requires a fresh live stream hash readback from MediaStore matching `srcSha` (`currentDestSha == srcSha`) before classifying any backup as `COMMITTED_PRE_CLEANUP`.
   - If the destination hash does not match or the destination URI is unreadable, it is assigned `DESTINATION_HASH_UNVERIFIED` and retains full operator `RESTORE` and `DISCARD` controls in the UI.
2. **Discard Success & Incomplete Status Validation**:
   - In `SettingsScreen._discardPendingMedia()`, verifies the boolean return of `StorageClient.discardPendingOverwrite()`.
   - Surfaces explicit failure notice (`> ERR: DISCARD INCOMPLETE — UNABLE TO PURGE ALL VAULT FILES.`) if any vault artifact fails to delete, preventing false-positive purge confirmation.
3. **Idempotent Discard Cleanup & Orphan Sweeping**:
   - In `StorageBridge.discardPendingOverwrite()`, logs partial deletion failures and flags orphaned `.meta` files if `.bak` was deleted.
   - In `StorageBridge.recoverPendingOverwrites()`, automatically sweeps orphaned `.meta` files whose corresponding `.bak` binary is absent, guaranteeing recovery idempotence.
4. **Collision-Safe Native Self-Test Files & Guaranteed Cleanup**:
   - In `StorageBridge.runNativeSecuritySelfTest()`, replaced fixed `sov_rec_999999.bak` / `.meta` with collision-safe unique filenames (`sov_rec_selftest_${System.currentTimeMillis()}_$randomSuffix.bak`) wrapped in guaranteed `try-finally` cleanup.
   - Surfaces `discard_cleanup_success` and `discard_atomic_success` verification assertions.
5. **Gated On-Demand Diagnostic Self-Test & Startup Latency Elimination**:
   - Removed unconditional `StorageClient.runNativeSecuritySelfTest()` from `SplashScreen._bootSequence()` in `lib/main.dart`, eliminating the 21-second startup delay.
   - Converted self-test to an on-demand diagnostic action in `SettingsScreen` (`CRASH RECOVERY VAULT` > `RUN SECURITY & INTEGRITY SELF-TEST`) with live structured readout.
   - Verified physical hardware execution on BLU View 5 (`7040016025040287`, Android 14 / API 34): all 9 assertions pass (`all_passed: true`).
6. **Expanded Cryptographic & Recovery Test Suite**:
   - Added unit tests in `test/backup_crypto_test.dart` for unverified destination hash handling (`DESTINATION_HASH_UNVERIFIED`), incomplete discard failure preservation, and cleanup assertions, expanding test suite to 49 unit tests.
   - Added unit tests in `test/backup_crypto_test.dart` for unverified destination hash handling (`DESTINATION_HASH_UNVERIFIED`), incomplete discard failure preservation, and cleanup assertions, expanding test suite to 49 unit tests.

## What shipped — Phase 38.3: Defensive Hardening & Native Test Verification (2026-11-12)

1. **Path Traversal Confinement**:
   - Added `validateRecoveryFile(backupPath: String): File` in `StorageBridge.kt` enforcing canonical directory containment within `context.filesDir/sov_recovery`.
   - Rejects any traversal attempt (`../`, `/data/system/`, external storage) with `SecurityException` and restricts file names strictly to `sov_rec_*.bak`.
2. **Strict Discard Atomicity**:
   - Updated `discardPendingOverwrite` to require both backup binary and metadata file deletion (`bOk && mOk`), preventing misleading partial success reports.
3. **Interrupted Write Disambiguation**:
   - In `overwriteMedia`, commits `STATUS=COMMITTED\nSRC_SHA=$srcSha\nDEST_SHA=$destSha\n` immediately upon successful SHA-256 verification before cleanup.
   - In `recoverPendingOverwrites()`, resolves status to `COMMITTED_PRE_CLEANUP` when destination matches `srcSha` or status is `COMMITTED`.
   - In `SettingsScreen`, surfaces distinct `[PURGE (LANDED)]` action for completed writes, preventing redundant restore confusion.
4. **Bounded PBKDF2 Iterations**:
   - Bounded iteration counts in `decryptConfig` to `1,000 <= iterations <= 2,000,000`. Rejects out-of-bounds or malformed iteration counts with `IllegalArgumentException`.
5. **Native Security Self-Test & Expanded Test Coverage**:
   - Implemented `StorageBridge.runNativeSecuritySelfTest()` exercising envelope format, roundtrip decryption, tamper rejection, iteration bounds, legacy Phase 38 fallback, traversal rejection, and atomic discard.
   - Expanded `test/backup_crypto_test.dart` to 47 unit tests covering self-test integration, `COMMITTED_PRE_CLEANUP` state preservation, and traversal bubbling.
6. **Security Documentation Synchronized**:
   - Updated `SECURITY.md` Section 3 with full documentation of AES-256-GCM authenticated storage, KDF bounding, StrongBox/TEE Keystore mode, the migration role and plaintext caveat of `LEGACY_PHASE38_SECRET` (removed by PR-L, audit-2; no fallback remains), and the `sov_recovery` safety model.

## What shipped — Phase 38.2: Reliability & Vault Verification Closeout (2026-11-12)

1. **Operator-Visible Crash Recovery Workflow**:
   - Surfaced an actionable **Crash Recovery Vault** UI card in `SettingsScreen` displaying all uncommitted pre-overwrite backups from `sov_recovery`.
   - Implemented 1-tap **RESTORE** to MediaStore with byte-for-byte SHA-256 verification readback, alongside **DISCARD** (purge) actions.
   - Integrated startup scanning in `lib/main.dart` with a top-level amber alert banner in `MainShell` and badge counter on the Settings icon whenever pending backups exist.
2. **Cryptographic SHA-256 Content Verification**:
   - Replaced pure byte-count checks in `StorageBridge.overwriteMedia` with streaming SHA-256 digest computation before and after overwrite.
   - MediaStore destination stream is re-read and hashed directly via `contentResolver.openInputStream(uri)`; overwrite is declared verified only when `destSha == srcSha`.
   - Restore fallback asserts both byte length and `restoredSha == bakSha` before marking restore verified and purging backup files.
3. **Legacy Phase 38 SOV2 Migration Compatibility**:
   - Added seamless decryption support for intermediate Phase 38 `SOV2:<salt>:<iv>:<cipher>` envelopes in `StorageBridge.decryptConfig`.
   - Automatically falls back to `LEGACY_PHASE38_SECRET` (`"SovereignVault::KernelMasterKey::v2"`) if user passphrase is omitted or fails. (Removed by PR-L, audit-2 — no fallback remains; Phase 38 envelopes without a passphrase are no longer decryptable.)
4. **Stronger Key Stretching & Explicit KDF Envelope**:
   - Upgraded default PBKDF2 iterations to 250,000 for portable passphrase backups.
   - Parameterized format as `SOV2:P:<iterations>:<salt>:<iv>:<cipher>` with backward compatibility for legacy 10,000-iteration envelopes (`SOV2:P:<salt>:<iv>:<cipher>`).
   - Android KeyStore initialization attempts `setIsStrongBoxBacked(true)` with graceful fallback to standard TEE.
5. **Test Suite Expansion**:
   - Expanded `test/backup_crypto_test.dart` to cover iteration parameter parsing, Phase 38 legacy fallback envelope delegation, vault reports parsing, restore execution with verification, and discard operations.

## What shipped — Phase 38.1: Security & Data Integrity Corrections (2026-11-11)

1. **Elimination of Static Master Secret & Operator Passphrase / Keystore Cryptography (P0 Fixed)**:
   - Completely eradicated static key string `SovereignVault::KernelMasterKey::v2` from `StorageBridge.kt`.
   - Portable backup exports derive AES-256 keys via PBKDF2WithHmacSHA256 (10,000 iterations, 16-byte random salt, 12-byte IV, 128-bit authentication tag) yielding `SOV2:P:` envelopes with an operator-prompted passphrase.
   - Device-local exports lock to Android hardware via `AndroidKeyStore` (`SovereignLocalVaultKey`) yielding `SOV2:K:` envelopes.
2. **Rejection of Silent Fallback & Strict Tag Enforcement (P0 Fixed)**:
   - Eliminated silent XOR fallback on catch blocks in `StorageBridge.kt` and `StorageClient.dart`. Failed encryption throws `StateError` immediately.
   - Decryption of `SOV2:` envelopes bubbles `AEADBadTagException` / authentication errors and never falls back to XOR. Legacy XOR `0x53` payloads are rejected outright (removed in PR-L); no migration path for payloads that do not start with `SOV2:` remains.
3. **Fail-Safe Media Overwrite, Verified Byte Restoration & Crash Recovery Vault (P0 Fixed)**:
   - Enforced fail-fast pre-overwrite backup in `StorageBridge.overwriteMedia`: if staging to `.sov_recovery/sov_rec_*.bak` fails or returns 0 bytes, write-back aborts immediately before destination streams open.
   - Destination streams open with `"rwt"` (with `"wt"` fallback).
   - On write failure or short write, restoration is attempted and strictly verified by byte length. If restoration cannot be verified, backup files are retained permanently in the recovery vault and never deleted in `finally`.
   - Added `StorageBridge.recoverPendingOverwrites()` called during `_bootSequence` in `main.dart` to discover and report any previous crash remnants.
4. **Photo Orientation Geometry & Cryptographic Tests**:
   - Added explicit regression test suites in `test/photo_geometry_test.dart` for Orientations 5 (`transpose=0`) and 7 (`transpose=3`).
   - Expanded `test/backup_crypto_test.dart` with passphrase forwarding, `SOV2` envelope enforcement, error bubbling, and authentication tag rejection.

## What shipped — Phase 38: Integration Hardening & Runtime Verification (2026-11-11)

1. **Security & Data Integrity (Authenticated AES-256-GCM Backups & Recovery Protection)**:
   - Migrated configuration and credential backups from legacy XOR `0x53` obfuscation to authenticated AES-256-GCM (`SOV2` envelope format) in `StorageBridge.kt` and `StorageClient.dart` utilizing PBKDF2-HMAC-SHA256 (10,000 iterations), 16-byte random salt, 12-byte random IV, and 128-bit authentication tag. Legacy XOR `0x53` payloads are rejected outright (removed in PR-L).
   - Preserved seamless backward compatibility in `StorageBridge.decryptConfig` and splash boot (`main.dart` `autoImportConfig`) to automatically detect legacy XOR `0x53` backup files and reject them (removed in PR-L; `decryptConfig` throws `ArgumentError` on non-`SOV2:` payloads).
   - Implemented pre-truncate failure recovery in `StorageBridge.overwriteMedia`: stages `.sov_recover_*.tmp` backup files in the app cache before opening `openOutputStream("rwt")`, and automatically restores the original file content if an I/O error or short write occurs.
2. **Photo Viewer EXIF Orientation**:
   - Integrated native EXIF orientation detection in `_PhotoPageState` (`lib/screens/photos_screen.dart`) via `StorageClient.photoOrientation`.
   - Applied `PhotoEditGeometry` rotation matrices and dimension swaps around `Alignment.center` to ensure portrait and rotated photos render upright in the full-screen photo viewer.
3. **Automated Test Suite Expansion (33/33 Tests Passing)**:
   - Added `test/backup_crypto_test.dart` validating rejection of legacy XOR payloads, authenticated AES-256-GCM, and error handling for malformed data.
   - Added `test/photo_geometry_test.dart` verifying EXIF orientation matrices (1, 2, 3, 4, 6, 8), dimensions swapping, crop calculation (`largestCenteredRect`), and crop boundary rotations.
   - Added `test/sentinel_policy_test.dart` validating Sentinel Title Case normalization, canonical `ft.` formatting, and illegal filename character sanitization.
   - Added `test/dart_spider_test.dart` verifying bracket noise removal, channel noise stripping, and diacritic preservation for artist names.
   - Expanded unit test coverage from 6 to 33 passing tests (plus 2 Python doctor tests) with 0 static analyzer issues.

## What shipped — PR #8 through #22 Full PR Suite Sweep (2026-11-11)

1. **Workbench Video & Advanced Audio (PR #18, #15)**:
   - 8 new video operations in `TabWorkbench`: frame-accurate Video Trim (Re-Encode), Rotate / Flip (`transpose` chain), Scale / Resize (1080p/720p/480p), Center Crop (16:9, 4:3, 1:1, 9:16), Mute Video (`-c:v copy`), Extract Audio (`.m4a`), Container Convert (`.mp4`/`.mkv`/`.webm`), and Video + Audio Mux with container-safe re-encoding and `-shortest`.
   - Advanced audio: silence splitting, audio op chains, and batch processing queue with `FileType.video`/`FileType.audio` multi-file execution.
2. **Grabber Sources, Auth & FFmpegKit Bridge (PR #14, #12)**:
   - Source badges for 1000+ sites and secure Netscape `cookies.txt` import for age-gated/member content. Fixed `FilePicker.pickFile` API compatibility.
   - Popen redirection of yt-dlp `ffmpeg`/`ffprobe` invocations directly through `com.arthenica.ffmpegkit.FFmpegKit.executeWithArguments` with quiet mode on json probe calls.
3. **Cloud Streaming & Storage (PR #11)**:
   - Native pCloud integration in player: OAuth authentication flow, multi-region API hosts (US/EU), folder tree browser, direct audio streaming, offline song/folder caching to MediaStore Music, and cloud settings card.
4. **Photo Editor Suite (PR #10)**:
   - `PhotoEditorScreen`: interactive crop box, 90° rotation, horizontal/vertical flip, contrast/brightness/saturation/unsharp adjustments, and non-destructive copy-only export to `Pictures/Sovereign Tagger/`. Fixed constructor key, `decodeImageFromList`, and `Matrix4.scaleByDouble`.
5. **Sentinel Policy Migration & Workflow (PR #19, #13)**:
   - Slice 2: full hit-list filtering, sticky status resolution, `RadioGroup` Flutter 3.32 compatibility, and 1-tap handoffs to Forge/Pipeline.
   - Slice 2b: `TitleCleaner.buildSentinelFileName` shape engine, automatic policy formatting across Forge, Pipeline, and Grabber downloads, and the Sentinel screen `MIGRATION` view.
6. **SDK & Pure-Dart Cascade (PR #9)**:
   - Pure-Dart `DartSpider` (`lib/core/dart_spider.dart`) implementing the complete metadata cascade (iTunes, Deezer, MusicBrainz, LRCLIB, Genius) using `dart:io` `HttpClient` only, with parallel experimental toggle in Settings.
7. **Python & Doctor Maintenance (PR #8, #20)**:
   - Hard build-time pins for `yt-dlp==2026.10.26`, `mutagen==1.48.1`, and `lyricsgenius==3.15.0`.
   - Fixed `doctor.py` release string parsing via `from yt_dlp.version import __version__` and added Python unit tests (`test/python/test_doctor.py`).
8. **Documentation, Security & Audits (PR #16, #17, #21, #22)**:
   - Disclosed unencrypted `.bin` export warnings across UI and documentation.
   - Checked in Sentinel Slice 5 auto-apply spec and remote audit report.
   - Updated `AGENTS.md` toolchain and test status.

## In flight — Ghost ↔ Sentinel (plan/ghost-sentinel.md T1–T9, draft PR pending)

- Ghost reads the real Sentinel hit-list through the `GhostWorld` contract (`sentinelSummary` / `sentinelHits` / `sentinelHit` / `sentinelCurrentHit` / `sentinelScanStart` / `sentinelScanStatus` / `sentinelOpenInForge` / `sentinelSendToPipeline` / `sentinelMarkUncompletable` / `sentinelIgnore` / `sentinelOpenScreen`), backed by `SentinelStore` — no second bridge, no new store.
- Commands: library-health summary from real counts (never invented; "No scan yet" when none ran; staleness flagged when the library changed since the last scan), per-issue lists (first 5, "next 5" / "next one" paging), fix-this with the Sentinel expected name prefilled, send-to-Pipeline with the 80% gate intact, mark-uncompletable with the locked reason inferred from the hit's issues. 7 new KB entries (sentinel, library health, missing art, missing lyrics, bad names, uncompletable, scan).
- Safety (T5): "fix my library" / "fix everything" paraphrases are refused; every Ghost-initiated status change is recorded in the hit record (`ghost`, voice/text, date, reason); the overlay labels voice-originated input via `_voiceFilledInput` (transcripts still land in the field and never auto-send — D2/D3 untouched).
- Scan: Ghost starts the same `SentinelScanner` run the screen runs (shared instance = single-flight; progress visible in the Sentinel screen via a store listener; CANCEL works on a Ghost-started scan). `SentinelStore.onOpenInForge` is now wired by the Sentinel screen (was never assigned); `AppGhostWorld` falls back to a direct `ForgeRequest` with the expected name when the screen was never opened.
- NOT done here: Sentinel slice 4 (S8 embeddings/Ghost fuzzy-match proposals) — consumes this plan's T2, comes next. No `flutter analyze` / Moto G smoke yet (T8/T9 outstanding).

## What shipped — PR #7 Grabber Choices: Sorted Format Picker, Audio Quality, Embed Toggles, Playlist Range, Player Client (2026-11-11)

1. **Format & Quality Selection (`lib/tabs/tab_grabber.dart`, `android/app/src/main/python/sovereign_yt/bridge.py`)**:
   - Sorted format picker categorized by audio/video resolution and bitrate.
   - User-configurable audio quality preference (best, 320k, 256k, 192k, 128k).
   - Player client override (`android`, `web`, `ios`, `mweb`, `tv`).
2. **Embed Toggles & Playlist Range (`lib/tabs/tab_grabber.dart`)**:
   - Toggles for embedding subtitles, chapters, and rich metadata.
   - Playlist item range selector (`playlist_items` start/end index).
   - Fixed deprecated Flutter 3.31 `Switch.activeColor` -> `Switch.activeThumbColor`.

## What shipped — PR #6 Workbench Audio Suite Core: Readouts, Ducking, New DSP, Multitrack Mix, Wave-Region Delete (2026-11-11)

1. **Audio DSP Suite Core (`lib/tabs/tab_workbench.dart`)**:
   - Live waveform and audio readouts (LUFS, RMS, True Peak).
   - Sidechain audio ducking DSP processor.
   - Multi-track mixing engine with time offsets and gain staging.
   - Waveform region deletion and non-destructive slice excision.
   - Cleaned unused analyzer variables (`meanDb`) and normalized `_MixTrack` constructor.

## What shipped — PR #5 Photo Viewer: MediaStore Grid, Full-Screen Viewer, EXIF, Share/Save (2026-11-11)

1. **Photo Inspection & Viewer (`lib/screens/photos_screen.dart`)**:
   - Device MediaStore photo asset grid and full-screen viewer.
   - Double-tap and pinch-to-zoom interactive viewer using upgraded `Matrix4.translateByDouble(..., 0.0, 1.0)` and `Matrix4.scaleByDouble(scale, scale, 1.0, 1.0)`.
   - Detailed EXIF metadata inspector, image sharing, and direct export.

## What shipped — PR #4 Sentinel Slice 1: Policy Engine, Two-Tier Scanner, Hit-List Store, Scan UI (2026-11-11)

1. **Policy Engine (`lib/core/sentinel_policy.dart`, `lib/core/sentinel_names.dart`)**:
   - Canonical locked filename format `TT - Album Artist · Song Title.ext` with formal name dictionary (`SentinelNames`), Title Case normalization with formal-name exceptions, canonical `ft. X & Y`, and 16-issue audit (`NAME_MISMATCH`, `TITLE_CASE_DRIFT`, `FEAT_NOT_CANONICAL`, `MISSING_*`).
2. **Two-Tier Scanner (`lib/core/sentinel_scanner.dart`)**:
   - MediaStore triage to TagIO verdict with 5% sample of clean files, artwork/lyrics confirmation for candidates only, batches of 10, cancel/resume, incremental skip, and collision detection pass.
3. **Store & Issue Architecture (`lib/services/sentinel_store.dart`)**:
   - Unified `SentinelNamingPolicy` delegation to `SentinelPolicy`, expanded `SentinelIssue` constants (`artistAlbumArtistMismatch`, `nameCollision`, `unreadableTags`, `featNotCanonical`, `titleCaseDrift`), atomic persistence (`sentinel_hits.json`), and status transitions (`in_forge`, `in_pipeline`, `uncompletable`, `ignored`, `stale`).
4. **Scan Screen & Library Entry (`lib/screens/sentinel_screen.dart`, `lib/tabs/tab_library.dart`)**:
   - Dedicated cyber-styled Sentinel screen with severity + issue counts, scan/resume/cancel controls, and 1-tap "Open in Forge" routing; shield action button in `TabLibrary` header.
5. **Test Suite Verification (`test/ghost_foundations_test.dart`)**:
   - Aligned unit tests with the canonical middle-dot formatting and verified clean test suite (`6/6 passed`) and static analysis (`No issues found!`).

## What shipped — Phase 36 Zero-Stub Finalization & Comprehensive Documentation / Licensing Overhaul (2026-11-10)

1. **Complete Documentation Suite & Architectural White Paper**:
   - Overhauled `README.md` into an exhaustive, highly-detailed classified architectural white paper detailing micro and macro mechanics across all 9 subsystems (Grabber, Forge, Pipeline, Workbench, Player, Ghost AI & 3D Hologram, MediaInfo Forensics, Sensory Engine, and Cryptographic Vault).
   - Authored official `LICENSE` (GNU General Public License v3.0, GPL-3.0-or-later) ensuring copyleft compliance with the bundled FFmpeg GPL build.
   - Authored `LICENSES.md` with complete dependency license matrix, neural model governance (Whistle, Whisper, EmbeddingGemma), and F-Droid inclusion pathways (IzzyOnDroid / Self-Hosted repo vs F-Droid main repository).
   - Authored `SECURITY.md` detailing the air-gapped threat model, Scoped Storage safety, zero-telemetry guarantee, and the SOV2 AES-256-GCM vault format (XOR `0x53` removed in PR-L).
   - Authored `CONTRIBUTING.md` outlining the Sovereign Directives: Genesis header, zero-comments-after-line-4, shell gate, explicit git staging, and async UI mounted checks.
   - Updated `.blueprints/ARCHITECTURE.md` with the full modern platform channel and subsystem matrix.
2. **Full-Repository Static Audit & Hygiene**:
   - Audited all 75 source files across Dart, Kotlin, C++, Python, and GLSL.
   - Normalized Genesis headers and ensured zero comments after line 4 across all files.
   - Verified 100% `if (!mounted) return;` coverage across all async `setState` paths.

## What shipped — Phase 35 3D Raymarched Volumetric Hologram Ghost & Blender-MCP Bridge (2026-11-02)

1. **Real-Time 3D Volumetric SDF Hologram Ghost (`shaders/ghost.frag` + `lib/widgets/ghost_avatar.dart`)**:
   - Built a 28-step GPU Signed-Distance-Field raymarcher (~9 KB shader, 0 MB raster APK bloat) rendering a 3D capsule head & 5-fold animated cloth cloak, recessed dark-glass cyber-visor with specular highlights, smooth-blended (`smin`) floating 3D hands that gesture during speech/listening/thinking, full 3D `yaw`/`pitch`/`roll` gaze tracking, inner pulsing soul core, Fresnel rim glow, 3 expressions (`serious`, `happy` cyan crescents + blush, `sarcastic` red smirk), 5-bar oscilloscope waveform mouth, depth-occluded 3D orbital thinking halo, listening sonar rings, spiral materialize/dematerialize beam, and RGB slice glitch (G50).
   - `GhostAvatar` caches `FragmentProgram.fromAsset('shaders/ghost.frag')` once across instances with an upgraded 2.5D cyber-visor + floating-hands `CustomPainter` fallback, spring-damped `poke()` recoil, `AudioService.isPlaying` subtle beat sync, shaped vector wisps, and battery-safe ticker throttling.
2. **Full `GhostBrain` Emotion/Laugh/Hide & Live `VoicePhase` Wiring (`lib/widgets/ghost_chat_overlay.dart`, `GH8`) + `blender-mcp`**:
   - Wired `GhostReply.tone` -> `setEmotion`, `GhostReply.laugh` -> `glitchLaugh`, `GhostReply.hide` & red power close -> 3D vortex `dematerialize()` before persisting `GhostSettings.setVisible(false)`, live `VoiceInput.phase` -> `GhostMood.listening` / `GhostMood.thinking`, tap -> `poke()`, and avatar size `64 -> 76`.
   - Registered `"blender-mcp"` (`C:\GitHub\antigravity-blender-mcp\src\mcp-server\dist\index.js`, `127.0.0.1:9876`) in `C:\Users\612co\.gemini\config\mcp_config.json` alongside `"rea"` so live Blender MCP tools are ready whenever Blender's addon socket is active.
3. **`EmbeddingGemma-300M` Download Fix (`lib/core/embedding_model.dart` + `lib/screens/settings_screen.dart`, `EG1`/G51)**:
   - Fixed 3 stacked causes of Hugging Face download failures: (a) corrected case-sensitive upstream `.tflite` filename from `embeddinggemma-300m_seq256_mixed-precision.tflite` -> `embeddinggemma-300M_seq256_mixed-precision.tflite`, (b) replaced default `HttpClient` redirect following with manual hop resolution (`followRedirects = false`) that sends `Authorization: Bearer <token>` only to `huggingface.co` and strips it on pre-signed `xethub.hf.co`/S3 CDN redirects, and (c) added automatic zero-token fallback to the ungated `litert-community/embeddinggemma-300m` ModelScope mirror + 1-tap license/token links and `.bin` config backup/restore for `hf_token` (confirmed installed on Moto G).
4. **Ghostbot Chat History Red `ErrorWidget` Fix (`lib/widgets/ghost_chat_overlay.dart`, `GH9`/G52)**:
   - Fixed `_ChatMessage.copyWith` retaining a disposed `ValueNotifier<String>` (`typingTextNotifier`) after `_typewriterSay` completed, which threw `FlutterError: A ValueNotifier<String> was used after being disposed` inside `ValueListenableBuilder` and replaced previous responses with Flutter's red `ErrorWidget` box. Cleared `typingTextNotifier` in `_finalizeTypingMessage` (`try/finally`), deferred `notifier.dispose()` to `addPostFrameCallback`, gated `ValueListenableBuilder` on `msg.isTyping && msg.typingTextNotifier != null`, and promoted sanitized `_sessionMessages` so previous responses persist across minimize/reopen and visibility toggles.
5. **Android 15 Impeller GLES `BLASTBufferQueue` (`max:5 + 2`) Fix (`MainActivity.kt`, `cyber_backdrop.dart`, `ghost_chat_overlay.dart`, `ghost_avatar.dart`, `shaders/backdrop.frag`, `shaders/ghost.frag`, `GH10`/G53)**:
   - Identified exact upstream Flutter engine bug `#189359` (`[Impeller] BLASTBufferQueue overflow on Android 15 with OpenGL backend`) where `FlutterSurfaceView` overflows `SurfaceView`'s `BLASTBufferQueue` (`max:5 + 2`) on Vulkan-denylisted Adreno/Mali GPUs; overrode `MainActivity.getRenderMode(): RenderMode = RenderMode.texture` so Flutter renders via `FlutterTextureView` (`SurfaceTexture` synchronized with `ViewRootImpl` Choreographer VSync, eliminating `SurfaceView`'s `BLASTBufferQueue` completely).
   - Replaced 90/120Hz `createTicker` loops in `CyberBackdrop` and `GhostAvatar` with `TickerMode`-gated `Timer`s (`45ms`/22fps backdrop, `33ms` active / `50ms` idle Ghost so idle VSyncs never call `PlatformDispatcher.scheduleFrame()`), removed `BackdropFilter(sigma: 16)` + steady-state `Opacity` from `GhostChatOverlay._buildPanel`, cached `ColorFiltered` scene art in `RepaintBoundary`, replaced `sin()` hashes in `shaders/backdrop.frag` with sin-free ALU `fract` hashing, and added analytical sphere culling to `shaders/ghost.frag`.
6. **`EmbeddingGemma-300M` Post-Download Ghostbot Lockup Fix & Live Self-Test (`EmbeddingGemmaBridge.kt`, `SentencePieceTokenizer.kt`, `embedding_service.dart`, `ghost_brain.dart`, `ghost_vector_index.dart`, `model_lifecycle.dart`, `settings_screen.dart`, `EG2`/G54)**:
   - Fixed the 71-pass synchronous CPU lockup where `GhostBrain.respond()` ran 48 exemplar + 23 KB + full-library 300M-parameter transformer forward passes synchronously on the chat path after downloading `EmbeddingGemma-300M`: ordered lexical `_crossTabAutomation` and deterministic `_command` ahead of semantic fallback, made `_activeExemplarsForEngine`/`_activeKbVectorsForEngine`/`GhostVectorIndex.search` non-blocking (background `unawaited(ensureIndexed)` with `chunkSize = 4` + 25ms yield), added 6s timeout on `embedText`, reused direct `ByteBuffer`s in `EmbeddingGemmaBridge.kt`, and added native `selfTest` cosine/latency verification + SnackBar confirmation on download/activation.
7. **Android API 36 `just_audio` `AndroidEqualizer` NPE Fix (`lib/core/playback_fx.dart` + `MainActivity.kt`, `FX1`/G55)**:
   - Fixed `PlatformException(java.lang.NullPointerException: Attempt to invoke virtual method 'short android.media.audiofx.Equalizer.getNumberOfBands()' on a null object reference)` on Moto G Android API 36 (which aborted `setAudioSources` on startup and broke ReplayGain boost) by removing `just_audio`'s `AndroidEqualizer` from `AudioPipeline` and attaching hardware `Equalizer` + `LoudnessEnhancer` via native `com.sovereign.tagger/audio_fx` in `MainActivity.kt` once `player.androidAudioSessionIdStream` emits a valid `sessionId > 0`.
8. **Cross-Tab Automation Stubs & Comment Cleanup (`tab_workbench.dart`, `tab_forge.dart`, `tab_grabber.dart`, `ghost_world.dart`, `ghost_commands.dart`, `GH11`)**:
   - Wired `GhostCommandBus.pendingWorkbenchCommand` in `TabWorkbench` (mounts active file and selects Whisper AI or auto-runs EBU R128 ReplayGain scan), handled `ForgeAutoTask.fullAutoTagAndLyrics` in `TabForge._onPendingRequest`, wired `autoDownloadTopResult` in `TabGrabber._onGhostGrabCommand` (removing the malformed raw channel call in `ghost_world.dart`), and stripped stray inline comments across `lib/` per `RULES.md` §2.2.

## What shipped — Phase 34 Sovereign MediaInfo Deep Inspector, Audio Forensics & Lossless FFmpeg Surgery (2026-11-02)

1. **`MediaInfo`-Class Deep Container & Stream Inspector (`lib/core/media_forensics.dart` + `lib/screens/media_inspector_screen.dart`)**:
   - Inspects container format/profile, exact byte size, duration, bitrate mode (`CBR`/`VBR`), ISO BMFF `moov`-before-`mdat` `FastStart` streamability (`RandomAccessFile` header walk, G49), audio/video/subtitle streams (`codec`, `profile`, `sampleRate`, `bitDepth`, `sampleFormat`, `channelLayout`, `CFR`/`VFR` FPS, `SAR`/`DAR`, `pix_fmt`, HDR color space/transfer/primaries), chapters, embedded cover dimensions (`PNG`/`JPEG`/`WEBP`), and full tag maps.
   - Four interactive views (`TREE`, classic aligned `MEDIAINFO TEXT`, `RAW FFPROBE JSON`, `FORENSICS`), 1-tap clipboard copy, `.txt`/`.json` export to Android `Downloads` (`StorageBridge.exportTextToDownloads`), and `FilePicker` mounting for any external file.
2. **FFmpeg Audio Forensics & Fake-Lossless Detector**:
   - Runs full bitstream decode health check + `astats` + `ebur128=peak=true` (Integrated LUFS, LRA, True Peak `dBTP`, Crest `DR`, DC offset, NaN/Inf count, effective active bit depth catching 16-bit audio zero-padded into 24-bit containers) + `16.2 kHz` / `19.5 kHz` highpass spectral shelf probes to flag upsampled MP3s disguised as FLAC/WAV, paired with a pinch-zoom `1600x800` logarithmic `showspectrumpic` spectrogram (and fixed `TabWorkbench`'s `showspectrogrampic` typo).
3. **Lossless `-c copy` Container Surgery & Full-App Entry Points**:
   - Pure stream-copy (`-c copy`, zero generation loss) audio extractor, MP4/M4A `+faststart` optimizer, and lossless chapter splitter (with in-place `TagIO` chapter numbering + `probeStreams` verification -> `MediaStore`), accessible from `TabLibrary`, `TabForge`, `TheaterScreen`, `TabWorkbench`, and `GhostBrain` (`"open mediainfo"`, `"what bitrate/codec is this?"`, `"is this true lossless?"`).

## What shipped — Phase 33 Native EmbeddingGemma Engine & Semantic Library/LRC Vector Index (2026-11-02)

1. **Native Google AI Edge `LiteRT` + Pure-Kotlin SentencePiece Bridge (`com.sovereign.tagger/embeddings`)**:
   - Added `com.google.ai.edge.litert:litert:1.4.0` (`arm64-v8a` + `x86_64`, XNNPACK 4-thread CPU) in `android/app/build.gradle` + keep rules in `proguard-rules.pro`.
   - Implemented `SentencePieceTokenizer.kt` (pure-Kotlin `sentencepiece.model` protobuf parser for Gemma BPE + Unigram with `<0xXX>` byte fallback) and `EmbeddingGemmaBridge.kt` (serialized worker thread, `MappedByteBuffer` read-only model mmap, asymmetric Gemma prompt templates, 256-D Matryoshka truncation + L2 normalization), wired into `MainActivity.kt` (`onTrimMemory` + `onDestroy`).
2. **External Model Manager & Moto G RAM Lifecycle (`EmbeddingModel` + `ModelLifecycle`)**:
   - `lib/core/embedding_model.dart` stages `embeddinggemma-300m_seq256_mixed-precision.tflite` + `sentencepiece.model` into `${getApplicationSupportDirectory()}/embedding_gemma/` (0 MB APK bloat, safe from `SettingsScreen._purgeCache`), supporting both Hugging Face download (with optional Read Token for Gemma license gate) and local `FilePicker` `.tflite`/tokenizer import via atomic `.part` rename (G39).
   - `lib/core/model_lifecycle.dart` + `lib/core/ffmpeg_executor.dart` (`beforeExecuteHook`) unload the native interpreter after 5 min idle on `< 6 GB` RAM devices (`15 min` on `>= 6 GB`), on Android `onTrimMemory`, and before FFmpeg/Whisper jobs when free RAM `< 650 MB`.
3. **Persistent Library & LRC Vector Index (`GhostVectorIndex`) + `GhostBrain` v2.1 + `SettingsScreen` UI**:
   - `lib/services/ghost_vector_index.dart` indexes library tracks + `GENRE`/`COMMENT`/`LYRICS` tags + `.lrc`/`.txt` sidecars into `ghost_vectors.bin` (`GVEC` binary format, `engineId` vector-space locked per G48).
   - Upgraded `lib/core/embedding_service.dart`, `lib/services/ghost_brain.dart`, `lib/services/ghost_world.dart`, `lib/widgets/ghost_chat_overlay.dart` (`GEMMA`/`256D` reactive badge), and `lib/screens/settings_screen.dart` (`> GHOSTBRAIN EMBEDDINGGEMMA [256-D AI]` kernel & vector index card).

## What shipped — Phase 32 Hybrid Animated Cyberpunk Backdrops (2026-11-02)

1. **Tab Root Occlusion Fix (G47)**:
   - Discovered all 5 main tabs (`TabGrabber`, `TabForge`, `TabPipeline`, `TabWorkbench`, `TabLibrary`) had opaque `Colors.black` root wrappers that completely hid `MainShell`'s `CyberBackdrop`.
   - Switched root wrappers to `Colors.transparent` (preserving exact widget wrapper types for `AnimatedTabStack` per G32) and added dark-glass (`0.80–0.82`) fills on cards, headers, and input fields.
2. **6 Themed 9:16 Cyberpunk Scene Assets + GPU Accent Tinting**:
   - Packaged `assets/backgrounds/bg_{grabber,forge,pipeline,workbench,library,theater}.webp` and registered `assets/backgrounds/` in `pubspec.yaml`.
   - `CyberBackdrop.accentColorFilter` applies a Rec.709 perceptual luminance `ColorFilter.matrix` on the GPU so every background scene (plus `SplashScreen`'s `splash-screen-bg.png`) dynamically recolors to `SovereignState.accentColor` in real time, animated with 30fps Ken Burns drift, breathing glow, and 420ms crossfades.
3. **6-Variant Additive GPU Shader & Full-Screen Coverage**:
   - Expanded `BackdropVariant` with `library` and updated `shaders/backdrop.frag` (`BlendMode.plus` additive compositing) for all 6 variants (`grabber` packet rain, `forge` crucible sparks, `pipeline` laser scan + data streaks, `workbench` dual-harmonic oscilloscope, `library` archive halo + motes, `generic` concentric soundwave rings).
   - Mounted `CyberBackdrop` on `TheaterScreen` (`tab_player.dart`), `SettingsScreen`, `PlaybackEngineScreen`, `EqPresetsScreen`, and `LyricSyncScreen`.
4. **Settings Toggle & Live Intensity Slider**:
   - Added `FeedbackSettings.backdrop` (`ANIMATED CYBER BACKDROP` toggle, stops ticker when disabled) and `FeedbackSettings.backdropIntensity` (`20%–150%` live slider) to `SettingsScreen` + `.bin` vault backup/restore.

## What shipped — Phase 31 Whistle Native STT Migration + Audio Focus Resume (2026-10-15)

Implemented Cactus Compute's **Whistle** offline STT model as Sovereign Tagger's preferred speech engine, completely independent of FFmpeg:

1. **Whistle Native Engine & NDK/JNI Setup**:
   - Upstream headers: `android/app/src/main/cpp/needle.h` from Cactus Compute Needle 3.
   - JNI bridge: `android/app/src/main/cpp/sovereign_whistle.cpp` wrapping `needle_load`, `needle_transcribe`, with mmap, error translation, and `#if WHISTLE_ARM64_SUPPORTED` ABI switch.
   - CMake: `android/app/src/main/cpp/CMakeLists.txt` links prebuilt `libneedle.a` on `arm64-v8a`; compiles stub library on `x86_64` returning `UNSUPPORTED_ABI` error code (G44). Both `arm64-v8a` and `x86_64` targets compiled and linked into `.so` shared libraries without warnings.
   - Kotlin bridge: `android/app/src/main/kotlin/com/sovereigntagger/WhistleBridge.kt` with dedicated single-threaded serialized inference executor, WAV PCM16 to Float32 sample normalization in [-1.0, 1.0], JSON transcript parsing.
   - MethodChannel: `com.sovereign.tagger/whistle` wired into `MainActivity.kt`.

2. **Model Assets & Provenance**:
   - Verified upstream assets:
     - `android/app/src/main/jniLibs/arm64-v8a/libneedle.a` (2,183,854 bytes, SHA-256: `9be8b4b185ef1710f57179e3cc68835ac67fca8470bdbc6915d6966646d95385`, Apache 2.0).
     - `assets/models/whistle.cact` (16,919,407 bytes, SHA-256: `b6e02f048568ac5d01a2042556c658061e699acbc0aa2a1439f52f3d461dffeb`, Apache 2.0).
   - Created `lib/core/whistle_model.dart` for asset extraction to app-private cache with lazy download fallback.
   - Updated `lib/core/speech_to_text.dart`: `WhistleEngine` preferred when native library is loaded, keeping `WhisperFfmpegEngine` available for fallback/testing. Keyword biasing configured with domain vocabulary (`WhistleKeywords`).

3. **Voice Lifecycle & Auto-Stop Repair**:
   - `PcmRecorderBridge.kt`: `audioRecord.stop()` is now called *first* to cleanly unblock the read loop before `recordingThread.join(1500)`, verifying `writerFinished` before writing the WAV header. Synchronized locks added against concurrent operations.
   - `lib/core/voice_input.dart`: Expanded `VoicePhase` enum (`idle, preparing, listening, stopping, modelLoading, transcribing, completed, failed, canceled`), added broadcast `Stream<String> get onTranscript` to deliver both manual and 12-second auto-stop results to the Ghost query field.

4. **Audio Focus & Notification Resume**:
   - `lib/core/audio_handler.dart`: Updated `SovereignAudioHandler` with `session.interruptionEventStream` and `session.becomingNoisyEventStream` listeners: captures effective pre-duck volume (`_preDuckVolume = player.volume`), ducks volume to 25% of pre-duck volume (`_preDuckVolume * 0.25`), and restores exact `_preDuckVolume` upon completion. Pauses on transient loss and automatically resumes on interruption end only if `wantPlaying` was true (manual pause prevents auto-resume); pauses on headphone disconnect.
   - `lib/screens/main_shell.dart`: Created player with `handleInterruptions: false` to avoid dual-controller conflict (G45) and exposed `wantPlaying` getter to `TransportCallbacks`.

5. **BLASTBufferQueue & Ghost Chatbot Jank**:
   - `lib/widgets/ghost_chat_overlay.dart`: Decoupled typewriter loop from `setState` by using `typingTextNotifier` on `_ChatMessage` with `ValueListenableBuilder<String>` (G46); throttled typing SFX (`SfxId.type`) and ghost talk animation to every 4th character.

Gate: `flutter analyze --no-pub` -> `No issues found!`. `flutter build apk --debug --target-platform android-arm64` -> `app-debug.apk` built.
