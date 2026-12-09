# llamadart loader-wiring — verdict: NO PR (no GGUF load path exists to wire into)

- Repo: GhostMan612/sovereign_tagger (public, Dart/Flutter, GPLv3)
- Base verified live: `2c66d3e741d2fc6ae8cd58a3b8e559ad52fbaf37` (8 Dec 2026 ~17:26 CST)
- Worker: llamadart loader-wiring leg, REA auto-copy + auto-distill run, 8 Dec 2026
- Work dir: `~/workspace/tagger-prs/rea-distill-2026-12-08/llamadart-loader/`
- Outcome: **NO PR opened.** Nothing was pushed. No files in the repo were changed.
  No execution-risk flag tripped; this is a verdict, not a stop.

## Verdict (verified)

Tagger has **no GGUF model load path**. The llamadart contract surface merged
in PR #188 is explicitly ideas-only: the fd-load native call and the GPU-memory-fit
native call were deliberately NOT vendored, and there is no llama.cpp runtime,
no GGUF model, and no GGUF file anywhere in the repo to load. Wiring the
contract into the actual loader would mean wiring llama.cpp concepts into a
LiteRT `.tflite` load — an invented mapping, not a wiring. Per the task
(step 4), that is not built; it is specced here instead, and the decisions
that gate it belong to Glenn.

## Evidence (all read live from main at the base above, no git fetch/checkout)

### 1. The actual loader is LiteRT `.tflite`, not GGUF / llama.cpp

- `lib/core/embedding_model.dart:28` — the only model this class handles is
  `embeddinggemma-300m_seq256_mixed-precision.tflite` (EmbeddingGemma-300M,
  LiteRT). `lib/core/embedding_model.dart:116` — it lives in
  `getApplicationSupportDirectory()/embedding_gemma` (app-private storage).
  `lib/core/embedding_model.dart:190` — `download()` fetches the `.tflite` +
  SentencePiece tokenizer from Hugging Face / ModelScope mirrors.
- `lib/core/embedding_service.dart:102-118` — the real load path:
  `loadNativeModel()` passes the model/tokenizer **file paths** over a method
  channel (`invokeMethod('loadModel', {'modelPath': ..., 'tokenizerPath': ...})`)
  to the Kotlin `EmbeddingGemmaBridge`. A path load, not an fd load, and a
  LiteRT runtime, not llama.cpp.
- The other two model classes are not GGUF either: `lib/core/whisper_model.dart`
  loads `ggml-base.en.bin` (whisper.cpp ggml format, app-private
  `whisper_model/` dir); `lib/core/whistle_model.dart` loads `whistle.cact`
  (app-private `whistle_model/` dir). Neither goes through llama.cpp.
- Zero `.gguf` files in the whole main tree (`gh api .../git/trees/<base>?recursive=1`,
  grep for `.gguf` → 0 hits). No GGUF model exists in the app's catalog.

### 2. The llamadart surface is contract-only by design (PR #188)

- `third_party/llamadart/README.md:11` — "Tagger has no llama.cpp inference yet:
  its GGUF handling (`lib/core/`) covers integrity, digest, download and
  lifecycle, but no model load."
- `third_party/llamadart/README.md:21,26` — "The fd load itself is NOT wired
  yet." / "The native fit call (`llama_dart_fit_params`) is NOT wired yet."
- `third_party/llamadart/README.md:40` — Ideas-only (NOT copied, NOT wired):
  the `ModelFdApi.tryResolve` FFI resolver, `GpuMemoryFitRequest` /
  `GpuMemoryFitRunner`, `native_gpu_memory_fit.dart`, the whole
  `llama_cpp_backend.dart` / `llama_cpp_service.dart` engine, and the
  llamadart-native binaries. "Wiring any of those is a separate, larger PR:
  it needs the native library in the Android build, the generated
  `bindings.dart`, and Moto G runtime proof."
- `third_party/llamadart/lib/model_fd_api.dart:80-83` — `ModelFdApi` is reduced
  to two constants (`minimumNativeRelease = 'v1.1.0-1'`, `minimumVersion = 1`);
  the FFI resolver was deliberately not copied.
- `pubspec.yaml:26,45-50` — `llamadart: ^0.26.0` with a `dependency_overrides`
  path entry to `third_party/llamadart`, commented as a partial copy to be
  deleted "when the app is ready to depend on the full pub package".

### 3. The GPU-memory-fit contract explicitly does not apply on Android

- `third_party/llamadart/lib/gpu_memory_fit.dart:190` —
  `gpuMemoryFitSkipReason()` returns a skip reason whenever the OS is not
  Linux/Windows: Android shares memory between CPU and GPU.
- `test/llamadart_contract_test.dart:109` — test name, verbatim: "Android
  shares memory, so the fit never applies" (os `android`, 99 GPU layers,
  still skipped). Applying the fit to Tagger's Android load path would
  always no-op by the contract's own rule — fake wiring, not real wiring.

### 4. The GGUF integrity library has no caller

- `lib/core/gguf_integrity.dart:484` — `GgufIntegrity.verifyWholeFile` /
  `verifyTensorManifest` (pure-Dart GGUF parse + per-tensor hash, D4 rule).
- GitHub code search on main: `GgufIntegrity` appears only in
  `lib/core/gguf_integrity.dart` and `test/gguf_integrity_test.dart`. No
  loader, download, or lifecycle code calls it. There is no GGUF file for
  it to verify on any real path.
- `android/app/src/main/cpp/` contains only `sovereign_whistle.cpp` (+
  `CMakeLists.txt`, `needle.h`) — no llama.cpp, no llamadart-native `.so`.

### 5. The shared-store spec already anticipates this

- `~/workspace/shared-gguf-store/SPEC.md` §12: "Tagger (not in this wave):
  verify live main for GGUF code; when it gains an on-device local model it
  adopts this spec unchanged." Tagger has not gained one.

## Why the "smallest real wiring" does not exist yet

Candidates considered and rejected, with reasons:

1. **Call `gpuMemoryFit*` from `EmbeddingService.loadNativeModel`.** Rejected:
   the contract skips on Android by design (§3 above), and the fit's inputs
   (`n_gpu_layers`, Vulkan device free/total bytes) do not exist for a
   LiteRT `.tflite` load. It would be dead code that always reports
   "skipped".
2. **Call `GgufIntegrity.verifyWholeFile` from a load path.** Rejected: no
   GGUF file is ever loaded; the call would have no caller site and no
   input. Wiring a validator into nothing is not wiring.
3. **Retarget `EmbeddingModel.download()` at the shared folder
   (`Documents/.Sovereign_GGUFs`) + D6 2× free-space gate.** Rejected: SPEC
   D6/D7 govern GGUF downloads into the shared GGUF store; EmbeddingGemma
   is a `.tflite`, not a GGUF, and the shared store's catalog (§1) is
   Qwen3.5-0.8B + LFM3-1.7B. Moving a non-GGUF model into the GGUF store
   would pollute the store and break the scanner's assumptions. Also the
   LiteRT bridge loads by app-private path; a SAF URI has no file path.
4. **Build a real GGUF loader now (llamadart-native `.so` + FFI bindings +
   SAF fd platform channel).** Rejected as a distill-leg build: it is a full
   feature, not minimal wiring, and it is gated on Glenn's decisions below
   (which GGUF model, if any, Tagger should load) plus laptop/device work.
   Building it without those decisions would invent the loader the task
   forbids inventing.

## What the real wiring looks like when the gates clear (spec, not built)

Prerequisites, in order:

1. **Glenn's decision D-T1 — which GGUF model, if any, Tagger gains.** Tagger's
   current AI stack is EmbeddingGemma (embeddings) + Whisper (speech) +
   Whistle (audio); there is no LLM use case on file. Without a named model
   there is nothing to load. Options for Glenn: (a) no GGUF model — Tagger
   stays out of the shared store, this leg closes as "not applicable";
   (b) a named catalog model (e.g. Qwen3.5-0.8B / LFM3-1.7B per SPEC §1) for
   a named feature (on-device chat/summarisation/etc.).
2. **Native runtime (laptop/CI leg).** Either depend on the full `llamadart`
   pub package (delete `third_party/llamadart` + the override, per
   `pubspec.yaml:45-50` and the vendored README) or vendor the
   llamadart-native binaries + generated `bindings.dart` into the Android
   build. Includes the `ModelFdApi.tryResolve` FFI resolver and the
   `GpuMemoryFitRunner` native runner that PR #188 deliberately left out.
3. **SAF fd platform channel (Kotlin leg, cf. SPEC D5).** A `MethodChannel`
   (or the existing `StorageBridge.kt` extended) that opens the chosen
   `.gguf` in `Documents/.Sovereign_GGUFs` via
   `ContentResolver.openFileDescriptor(uri, "r")`, holds the
   `ParcelFileDescriptor` for the model's lifetime, and hands Dart the fd
   number so the loader passes `/proc/self/fd/<n>` to
   `llama_dart_model_load_from_fd`. Status codes map through the already
   vendored `ModelFdStatus` / `modelFdFailure` (0–6).
4. **Loader (Dart leg).** A `GgufModel` loader class mirroring
   `EmbeddingModel`'s shape: resolve `ModelInfo` → SHA-256 verify before
   first load if the index does not mark it verified (SPEC D4, reuse
   `GgufIntegrity.verifyWholeFile` — this is where it finally gains a
   caller) → fd-load via the channel → lease write in `models.json` on open
   (SPEC D13) → close fd on unload. GPU-memory-fit stays skipped on Android
   per the contract; the SPEC §6 suggester fit math (params × bits × 1.15 +
   KV reserve) is the Android-side fit check instead.
5. **Shared-store legs (SPEC D6/D7/D14).** Downloads into the shared folder
   only, with the 2× free-space gate, `.tmp` staging + hash-then-copy-in,
   `models.json` atomic write + merge-on-read, missing-model scan on the
   Models screen. These belong to the download path of the new GGUF model,
   not to `EmbeddingModel`.
6. **Device gates (Moto G, Glenn's laptop/phone).** SPEC §8 acceptance: a
   model loads from the shared folder via the fd path and generates; no copy
   of the `.gguf` exists in app-private storage afterwards. Plus grant-loss
   re-prompt (D11) and migration (D8) if a legacy private GGUF ever exists.

## Tests / verification done on this leg

- None run: no code was written, so there was nothing to analyze or test.
  `flutter analyze` / `flutter test` were not run (nothing touched).
- Existing coverage on main (verified, not re-run): `test/llamadart_contract_test.dart`
  (283 lines, pure-Dart contract tests incl. the Android fit-skip test) and
  `test/gguf_integrity_test.dart` (669 lines). Both already pass in CI per
  the #188 merge; they test the contract surface, not a load path.

## Decisions owed (Glenn's, not to be settled in a PR body)

- D-T1: Does Tagger gain a GGUF model at all, and if so which one and for
  which feature? (If no: close this leg as not-applicable.)
- If yes: full `llamadart` pub dependency vs. vendored native runtime
  (affects `third_party/llamadart` deletion + override removal).
- SPEC open points that would then apply to Tagger: D-3 (device-wide
  stray-`.gguf` sweep — Glenn's call), deletion-guard 30-day stale lease
  (already decided, D13 — just adopt).

## Files in this work dir (evidence snapshots, not repo changes)

- `main-lib_core_embedding_model.dart`, `main-lib_core_model_download.dart`,
  `main-lib_core_gguf_integrity.dart`, `main-lib_core_whisper_model.dart`,
  `main-lib_core_whistle_model.dart`, `main-lib_core_model_digest.dart`,
  `main-lib_core_model_lifecycle.dart`, `main-lib_core_embedding_service.dart`
  — files fetched live from main at the base above.
- `main-third_party_llamadart_lib_*.dart`, `main-third_party_llamadart_README.md`,
  `main-third_party_llamadart_pubspec.yaml` — vendored contract surface.
- `main-pubspec.yaml`, `main-test_llamadart_contract_test.dart`,
  `main-test_gguf_integrity_test.dart`, `main-lib-test-tree.txt` — tree +
  test snapshots.
- This spec: `llamadart-loader-wiring-spec-2026-12-08.md`.

## Claim labels

- Verified: everything under "Evidence" (read live from main at base
  `2c66d3e741d2fc6ae8cd58a3b8e559ad52fbaf37` via `gh api`, 8 Dec 2026).
- Assumed: nothing material. The Kotlin `EmbeddingGemmaBridge.loadModel`
  implementation was not fetched (the Dart call site at
  `embedding_service.dart:102-118` already establishes it is a path-based
  LiteRT load; the Kotlin side cannot change that).
- Untested: no code written, no tests run on this leg (see "Tests" above).
  The Moto G fd-load acceptance (§8) is untested by definition — no loader
  exists to run it against.
