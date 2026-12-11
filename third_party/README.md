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
## aves

`aves` (deckerst/aves, BSD-3-Clause) orientation model adapted for the
photos grid (B2): EXIF orientation code → (`rotationDegrees`, `isFlipped`)
plus the render-time flip + `RotatedBox` transform, in
`lib/core/exif_orientation.dart`, wired into the grid in
`lib/screens/photos_screen.dart`. Only the orientation model and the
render-time transform were adapted — no Aves thumbnail fetching, catalogue,
or native code was copied. The full BSD-3-Clause notice is kept in the
header of `lib/core/exif_orientation.dart` and copied in
`third_party/aves/LICENSE`.

Source: deckerst/aves, `develop` @
`a0a34d2c0761b966ae76c22fd912f8ce98ef4244` (checked 2026-12-08):
`android/app/src/main/kotlin/deckers/thibault/aves/metadata/Metadata.kt`
(`getRotationDegreesForExifCode`, `isFlippedForExifCode`, `getExifCode`),
`lib/widgets/viewer/visual/raster.dart` ("apply EXIF orientation" block),
`lib/model/entry/entry.dart` (`rotationDegrees`, `isFlipped`, `isRotated`).

One deliberate deviation: Aves centers its flip mirror on the post-rotation
box (swapped w/h for odd quarter turns), which misplaces non-square tiles;
this port centers on the child's own box. The two agree for square boxes,
which is what the photos grid uses.

Device gate: `ContentResolver.loadThumbnail` does not document whether it
applies EXIF orientation, so the grid transform must be verified on-device
with EXIF 6/8 photos before merge. If the provider already orients, drop
the grid wrap and correct `StorageBridge.loadPhotoThumbnail` instead.
