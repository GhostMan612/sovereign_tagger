# Android Gradle KTS / NDK / 16 KB Complete 10-Pack Masterbook (Dec 2026)

Reference set handed over by Glenn, 4 Dec 2026. Keep in repo so any agent working the app can read the same source.

- `android_gradle_kts_ndk_16kb_complete_masterbook_13_4qnk.pdf` — Android Gradle KTS / NDK / 16 KB Complete 10-Pack Masterbook, all 10 packs, 21 pp (Gradle KTS & Version Catalogs; Build Types & Product Flavors; BOMs/KSP/Convention Plugins; R8 Shrinking & ProGuard Rules; Android NDK/CMake/ABIs; Play Store 16 KB Compliance; APK/AAB Signing & Bundletool; Build Speed & Cache Isolation; Android CI/CD & Release Gates; Master Index & Visual Gallery)

Fit here: Pack 6 (prebuilt-AAR warning — FFmpegKit — is the live 16 KB case, not the NDK pin rule), Pack 5 (NDK/CMake — FFmpegKit AARs), Pack 7 (signing for sideload APKs). Verified repo facts: Groovy Gradle, compileSdk 36, targetSdk/minSdk/ndkVersion all Flutter-managed, 64-bit only, minifyEnabled true. No libs.versions.toml.

Corrections: the Pack 6 CI script is BROKEN as written — strtonum() is a gawk extension; ubuntu-latest runners have mawk. Do not copy the script verbatim. Pack 9's workflow is tag-pinned (not SHA-pinned), has no paths: filter and no concurrency: cancel-in-progress.

Working notes (tuned to this repo): `~/workspace/research_notes/android-gradle-kts-ndk-16kb-master-handbook-notes.md` (1,142 lines) on Phoenix's side.
