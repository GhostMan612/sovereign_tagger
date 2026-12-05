# Android Sensors / GNSS / CameraX Complete 10-Pack Masterbook (Dec 2026)

Reference set handed over by Glenn, 4 Dec 2026. Keep in repo so any agent working the app can read the same source.

- `android_sensors_gnss_camerax_complete_masterbook_15_xcdv.pdf` — Android Sensors / GNSS / CameraX Complete 10-Pack Masterbook, all 10 packs, 21 pp (Offline GNSS & LocationManager; Track Recording/GPX/Battery; Compass/Barometer/Fusion; CameraX Preview & Capture; EXIF/Geotagging/Thumbnails; Field Math/Grids/Solar-Lunar; BLE/Wi-Fi Direct/USB OTG; Permissions/MediaStore/Doze; Field Testing & Device QA; Master Index & Visual Gallery)

Fit here (narrow, Pack 5 only): Pack 5 — the B2 fix shape, with a refinement. Tagger B2 REFINED, verified in code: the rotation helper already exists (ExifOrientation.kt, all 8 orientation values, unit-tested) + StorageBridge.applyExifRotation() exist, and the full-photo path always applies them (loadPhoto, :367-368). But the grid (photos_screen.dart:120 → loadPhotoThumbnail, :346) tries the OS-cached contentResolver.loadThumbnail FIRST (:352, no explicit rotation) and only falls back to decode + rotate (:356) when it is null. So the audit's "grid thumbnails never EXIF-corrected" is precise about the PRIMARY path, not the whole app. The book's §5.3 presents loadThumbnail as the instant-grid answer WITHOUT warning that its orientation depends on the MediaStore thumbnailer. Remaining B2 work is forcing rotation on the loadThumbnail path (or dropping it for the grid), not writing a rotation helper. Also: the book says never use legacy android.media.ExifInterface ("buggy on streams"); the Tagger's StorageBridge.kt imports exactly that — Vision is already correct (AndroidX 1.4.1).

Decision for Glenn: D3 Tagger B2 path choice (force rotation on the loadThumbnail grid path vs drop it for the decode path) + AndroidX import swap.

Working notes (tuned to this repo): `~/workspace/research_notes/android-sensors-gnss-camerax-master-handbook-notes.md` (1,328 lines) on Phoenix's side.
