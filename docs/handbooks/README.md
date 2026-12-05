# Handbooks

## Offline Backup, Restore, Encrypted Portability & Schema Migration — Complete 10-Pack Masterbook

- **Source PDF:** `offline_backup_restore_encrypted_portability_complete_masterbook.pdf`
- **Size:** 1,299,748 bytes, 12 pages (A4)
- **Set:** #59 (Wave 4, book 4 of 5). Closes matrix gap #8: backup, restore & data portability (LexiForge X-M1).
- **Metadata:** Title "Offline Backup, Restore, Encrypted Portability & Schema Migration — Complete 10-Pack Masterbook", Subject "VACUUM INTO, Argon2id + AES-256-GCM, Android SAF, Atomic Staged Restore, Schema Upcasters & Golden CI", Author "Sovereign Engineering Masterbook Series", Producer pypdf. No date/version metadata.
- **Notes:** `~/workspace/research_notes/offline-backup-restore-portability-master-handbook-notes.md`

### Fit for Sovereign Tagger

Tagger ALREADY has full backup/restore — this book is hardening, not greenfield.

- `vault_backup.dart`: AES-256-GCM encrypted backup, passphrase mode (PBKDF2-HMAC-SHA256, 250k iterations) or Keystore-locked mode.
- Pack 1's manifest shape is the gap: no per-file manifest with SHA-256, no schema-version field in the archive.
- No staged restore / rollback: a corrupt or wrong-version archive is applied to live data with no rollback copy.
- Media files are NOT backed up — only the database/vault payload.
- PBKDF2 250k iterations is below OWASP's 600k recommendation (and below the book's Argon2id shape in Pack 3).
- The book's Pack 9 six-gate golden/fuzz restore CI suite has no equivalent in the Tagger.

### Corrections to the book

- **C1:** The book's size numbers are template values, not Glenn's repos — "137 MB lexicons, 141 MB Whisper weights, 140 MB models" describe no repo here. LexiForge's bundled lexicon.db is 0.19 MB; its GGUF models are 491 / 1,117 / 2,105 MB. The direction (rebuildable assets in `noBackupFilesDir`, never in backups) is right; the numbers are invented — do not quote them.
- **C2:** `allowBackup="false"` does NOT stop device-to-device transfer on API 31+ — that needs `data_extraction_rules`. Three repos have the hole (LexiForge, IndiOSINT, HuntingDog). Atlas has no `allowBackup` attribute at all (Auto Backup ON). MemoirForge is the model: `allowBackup="false"` + `fullBackupContent="false"` + `data_extraction_rules.xml` excluding everything.

### Decisions

- D1: adopt the Pack 1 manifest (per-file bytes + schema version + SHA-256) in `vault_backup.dart`?
- D2: staged restore with rollback copy (Pack 5) before touching live data?
- D3: PBKDF2 250k → 600k iterations, or Argon2id per Pack 3?
- D4: back up media files (content-addressed, Pack 7) or keep database-only and document it?
- D5: adopt the Pack 9 six-gate restore CI suite?
