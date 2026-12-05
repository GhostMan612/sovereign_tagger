# Android Security Hardening Complete 10-Pack Masterbook (Dec 2026)

Reference set handed over by Glenn, 4 Dec 2026. Keep in repo so any agent working the app can read the same source.

- `android_security_hardening_complete_masterbook_3_lky8.pdf` — Android Security Hardening Complete 10-Pack Masterbook, all 10 packs, 21 pp (Secrets, Keystore & Cryptography; Network, TLS, OkHttp & WebView; Manifest, IPC, Storage & Release; Biometrics, CryptoObject & StrongBox; SQLCipher, Scoped Storage & Privacy; Deep Links, Intent Redirection, Tapjacking & Providers; NDK Memory Safety, JNI & ELF; OAuth2 PKCE, Passkeys & Sessions; Security Testing, R8 & SHA CI; Threat Gallery & Master Index). This is the 10-pack EXPANSION of the original 4-pack (Packs 1–3 reproduced verbatim; Packs 4–9 new; Pack 10 revised — 20-row superset decoder, all 13 original rows preserved + 7 new; Top 8 Golden Rules retained).

Fit here: Packs 1, 2, 5, 6, 8, 9, 10. Pack 5 §5.2 (FLAG_SECURE/EXTRA_IS_SENSITIVE) is the applicable half — §5.1 doesn't apply (no Room store). Pack 7's readelf check is the applicable half (FFmpegKit prebuilt AARs can't take the flags). Pack 8's Custom Tabs + PKCE row needs checking against the pCloud flow (unverified in this read).

Corrections, verified in code: Tagger manifest posture now VERIFIED (allowBackup="false" + dataExtractionRules + fullBackupContent + networkSecurityConfig + usesCleartextTraffic="false" all present). requestLegacyExternalStorage="true" still set — flag, don't assume. SEC2 residual — lazy migration, no boot sweep — still open. Pack 9's CI template has the same two gaps as the Gradle book's Pack 9 (no paths:, no concurrency:); its checkout SHA (11bd7190…) is the real v4.2.2 SHA. Pack 5's finally { passphraseBytes.fill(0) } reproduces IndiOSINT's confirmed SEC-H3 bug — do NOT paste it onto a SupportFactory (Room opens connections lazily, SupportFactory retains the passphrase).

Working notes (tuned to this repo): `~/workspace/research_notes/android-sec-master-handbook-notes.md` (836 → 1,914 lines) on Phoenix's side.
