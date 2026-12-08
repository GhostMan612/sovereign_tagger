# llamadart (vendored contract surface)

Partial vendoring of [leehack/llamadart](https://github.com/leehack/llamadart)
v0.26.0, main `5257438473b97c297dcb7010028a162a0422bed6` (verified live 2026-12-08, REA copy pass, candidate 1 of 3).
Upstream license: **MIT License, Copyright (c) 2024 Jhin Lee** — kept in full
in `LICENSE`, per the MIT notice condition. MIT into Tagger's GPLv3 is
compatible; the notice stays with every copied file.

## Why this is vendored, not a pub dependency

Tagger has no llama.cpp inference yet: its GGUF handling (`lib/core/`) covers
integrity, digest, download and lifecycle, but no model load. The full
`llamadart` pub package drags in the generated FFI bindings, the
llamadart-native runtime, LiteRT-LM and the whole backend tree — none of which
Tagger ships. This slice vendors only the pure-Dart contract surface the
shared GGUF store (`Documents/.Sovereign_GGUFs`) needs first:

- **fd-load status contract** — `lib/model_fd_api.dart`: `ModelFdStatus`
  (native status codes 0–6) plus `modelFdFailure` / `modelFdUnsupported`,
  the exact error mapping for the in-place file-descriptor load
  (`llama_dart_model_load_from_fd`). The fd load itself is NOT wired yet.
- **GPU-memory-fit decision surface** — `lib/gpu_memory_fit.dart`:
  `GpuMemoryFitStatus`, `GpuMemoryFitOutcome` / `GpuMemoryFitReport` /
  `GpuMemoryFitDevice`, `gpuMemoryFitSkipReason`, `gpuMemoryFitOutcome`,
  `gpuMemoryFitLogMessage`. The native fit call (`llama_dart_fit_params`)
  is NOT wired yet.
- **Exception types the two files above need** — `lib/llama_exceptions.dart`:
  `LlamaException`, `LlamaModelException`, `LlamaArgumentException`,
  `LlamaUnsupportedException` only.

## What was copied, what was adapted, what was left

| File | Upstream source | Treatment |
|---|---|---|
| `lib/model_fd_api.dart` | `lib/src/backends/llama_cpp/model_fd_api.dart` lines 21–73, 150–226 | Verbatim, except `ModelFdApi` reduced to its two constants (see header) |
| `lib/gpu_memory_fit.dart` | `lib/src/backends/llama_cpp/gpu_memory_fit.dart` lines 7–27, 75–110, 116–174; `lib/src/core/models/config/gpu_device_info.dart` lines 74–183 | Verbatim |
| `lib/llama_exceptions.dart` | `lib/src/core/exceptions.dart` lines 7–30, 86–99, 201–206 | Verbatim excerpt; other exception classes not copied |
| `LICENSE` | repo-root `LICENSE` | Verbatim |

**Ideas-only (NOT copied, NOT wired):** the `ModelFdApi.tryResolve` FFI
resolver and `_bindingsSymbol` lookup; `GpuMemoryFitRequest` /
`GpuMemoryFitRunner` and `native_gpu_memory_fit.dart`; the whole
`llama_cpp_backend.dart` / `llama_cpp_service.dart` engine, LiteRT-LM
backend, tokenizer, sampler, chat-template and multimodal code; the
llamadart-native binaries. Wiring any of those is a separate, larger PR:
it needs the native library in the Android build, the generated
`bindings.dart`, and Moto G runtime proof.

## Wiring

The app pins this copy with a `dependency_overrides` entry in `pubspec.yaml`
(same pattern as `audio_waveforms`). When upstream ships a Tagger-usable
native runtime and the app is ready to depend on the full package, delete
this directory and the override and depend on `llamadart` from pub.dev.

## Refresh

```powershell
# From the upstream repo at the pinned version:
# copy the line ranges listed in each file header, re-apply the ModelFdApi
# constants-only adaptation, then run:
dart analyze third_party/llamadart
flutter test test/llamadart_contract_test.dart
```

## Tests

`test/llamadart_contract_test.dart` exercises the pure logic: status
round-trip, every `modelFdFailure` branch, the fit skip-reason / outcome /
log-message helpers. No device, no native library, no model file needed.
