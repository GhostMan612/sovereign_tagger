# Offline Document Publishing Complete 10-Pack Masterbook (Dec 2026)

Reference set handed over by Glenn, 5 Dec 2026. Keep in repo so any agent working the app can read the same source.

- `offline_document_publishing_complete_masterbook_3_h06h.pdf` — Offline Document Publishing & Export (PDF, EPUB3, DOCX & Print) — Complete 10-Pack Masterbook, all 10 packs, 12 pp (A4; Pack 10 sits first in file order, 3 pp, then Packs 1–9 at 1 pp each). Packs: 1 Canonical Manuscript AST; 2 Android PdfDocument; 3 CSS Paged Media & Engines; 4 EPUB 3.3 Packaging; 5 OOXML .docx; 6 Trim, Bleed & Spine Math; 7 Fonts, 300 DPI & PDF/A; 8 Metadata & Bookmarks; 9 Preflight & Golden CI; 10 Gallery, Decoder & Index (4 architectures, 22-row decoder, 4 agent prompts, 10 Golden Rules).

Fit here: slice 3 (local export) is real, but atomicity is at the native layer, unverified from Dart. storage_client.dart exports (exportToLibrary :111, exportTextToDownloads :117, exportPhotoToPictures :182) are all MethodChannel calls; vault_backup.dart:81–84 wires exportSentinel/Vectors/Memory/Library. Packs 2 + 9 are the lens; the native side must be read before claiming crash-safety.

Decision for Glenn: D7 Tagger — native-layer export atomicity audit for slice 3?

Working notes (tuned to this repo): `~/workspace/research_notes/offline-document-publishing-master-handbook-notes.md` (382 lines) on Phoenix's side.
