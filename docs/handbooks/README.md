# CV / OCR / Drone Complete 10-Pack Masterbook (Dec 2026)

Reference set handed over by Glenn, 5 Dec 2026. Keep in repo so any agent working the app can read the same source.

- `cv_ocr_drone_complete_masterbook_6_w2tp.pdf` — CV / OCR / Drone Complete 10-Pack Masterbook, all 10 packs, 12 pp (Pack 10 is 3 pp, Packs 1–9 are 1 pp each, cheat-sheet depth throughout). Packs: 1 On-Device Vision Runtimes (LiteRT, ONNX Runtime XNNPACK, MediaPipe, 16 KB ELF); 2 CameraX & Tensor Hygiene; 3 YOLO / RT-DETR, NMS & Track; 4 Offline OCR & Dewarping; 5 pHash/dHash & Forensics; 6 Low-Latency RTSP & Media3; 7 MAVLink & Tactical HUD; 8 Motion, Trail-Cam & Thermal; 9 Golden CI & Latency Budgets; 10 Gallery (4 blueprints, 22-row decoder, 3 prompt templates, Top 8 Golden Rules).

Fit here (Pack 5). Corrections, verified in code: C9 — Pack 5's EXIF rules land directly on Tagger B2. Tagger B2 re-verified at current lines (photos_screen.dart:120 → storage_client.dart:166 → StorageBridge.kt:350, :356 loadThumbnail FIRST, :360 fallback + rotation, :372 full-photo path) — and a SECOND loadThumbnail site at :512 (check which method owns it before claiming B2 closed). Pack 5's dHash is the burst-dedup shape for the photos grid. C1 — the book pins NO versions for anything; filled in live: CameraX 1.7.0 (Nov 18, 2026); Media3 1.11.1; ONNX Runtime 1.32.0; LiteRT 2.4.0; ML Kit bundled text-recognition 16.0.1; Tesseract Android 4.9.0. C7 — Zero RTSP in any repo. Pack 6 is greenfield everywhere.

Decision for Glenn: D7 Tagger B2 — force rotation on BOTH loadThumbnail sites (:356 and :512).

Working notes (tuned to this repo): `~/workspace/research_notes/cv-ocr-drone-master-handbook-notes.md` (625 lines) on Phoenix's side.
