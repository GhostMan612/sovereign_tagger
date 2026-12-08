# Vendored packages

## audio_waveforms

`audio_waveforms` is vendored here because the newest pub release (2.0.2,
published 2026-01-09) still applies the legacy Kotlin Gradle Plugin (KGP) in
`android/build.gradle`. Flutter fails over to legacy KGP while any plugin in
the build applies it, and future Flutter versions will refuse to build.

The upstream package has no release that supports Built-in Kotlin, so this
copy is 2.0.2 with only its Gradle setup migrated:

- dropped the `buildscript` block (AGP + KGP classpaths) — the app's
  `settings.gradle.kts` pluginManagement and AGP 9's built-in Kotlin supply
  both;
- removed `apply plugin: 'kotlin-android'`;
- replaced `kotlinOptions { jvmTarget = '1.8' }` with the built-in
  `kotlin { compilerOptions { jvmTarget = JvmTarget.JVM_17 } }` DSL;
- raised `compileOptions` to Java 17 to match the app and avoid an
  inconsistent JVM-target error.

Dart (`lib/`), Android (`android/`) and iOS (`ios/`) sources are unchanged from
2.0.2. `example/`, `preview/` and `doc/` are omitted because they are not part
of the published plugin payload.

The app pins it with a `dependency_overrides` entry in `pubspec.yaml`. When
upstream ships a Built-in Kotlin release, delete this directory and the
override, and bump `audio_waveforms` normally.

To refresh from upstream:

```powershell
flutter pub cache add audio_waveforms --version <new-version>
$src = "$env:LOCALAPPDATA\Pub\Cache\hosted\pub.dev\audio_waveforms-<new-version>"
# copy lib/, android/, ios/, pubspec.yaml, LICENSE, README.md, CHANGELOG.md
# then re-apply the Gradle migration above
```

## llamadart

`llamadart` is vendored here as a **partial copy** of leehack/llamadart
v0.26.0 (main `5257438473b97c297dcb7010028a162a0422bed6): the pure-Dart GGUF fd-load status contract
(`ModelFdStatus`, `modelFdFailure`, `modelFdUnsupported`) and the
GPU-memory-fit decision surface (`GpuMemoryFitStatus`, outcome / report /
device types, skip-reason / outcome / log-message helpers), plus the four
exception classes they need. MIT License, Copyright (c) 2024 Jhin Lee — kept
in full in `llamadart/LICENSE` and in each file header.

The full pub package is not used because it drags in the generated FFI
bindings, the llamadart-native runtime, LiteRT-LM and the whole backend tree
— none of which Tagger ships. The FFI resolver (`ModelFdApi.tryResolve`),
`GpuMemoryFitRequest` / `GpuMemoryFitRunner`, the native fit runner, and the
whole engine are NOT vendored: the fd load and the native fit call are
unwired, and this slice is the status/decision contract for the shared GGUF
store (`Documents/.Sovereign_GGUFs`) only.

The app pins it with a `dependency_overrides` entry in `pubspec.yaml`. When
upstream ships a Tagger-usable native runtime and the app is ready to depend
on the full package, delete this directory and the override, and depend on
`llamadart` from pub.dev normally.

To refresh from upstream:

```
# copy the line ranges listed in each file header from the pinned version,
# re-apply the ModelFdApi constants-only adaptation, then run:
dart analyze third_party/llamadart
flutter test test/llamadart_contract_test.dart
```
