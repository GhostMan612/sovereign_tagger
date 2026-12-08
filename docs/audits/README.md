# docs/audits — audit reports (Sovereign Tagger)

Placed 8 Dec 2026 (living-repo placement). Reports are snapshots of the
main head they audited — read them as records, not current state. Current
state: `docs/REPO_STATE.md`.

| Report | Audited main | Verdict |
|--------|--------------|---------|
| `adversarial-audit-2026-12-04.md` (audit #1, at `docs/`) | `64a0f678` | NOT RECONCILED |
| `adversarial-audit-2-2026-12-04.md` | `f74c027` | NOT RECONCILED |
| `adversarial-audit-3-2026-12-05.md` | `5ae526a` | NOT RECONCILED |
| `adversarial-audit-4-2026-12-05.md` | `de0942a` | NOT RECONCILED (7 MAJOR / 32 MINOR) |
| `adversarial-audit-5-2026-12-05.md` | `de0942a` | NOT RECONCILED (5 MAJOR / 9 MINOR / 1 INFO) |
| `adversarial-audit-6-qa-v12-delta-2026-12-06.md` | — | 0 new findings |
| `adversarial-audit-7-reverification-2026-12-06.md` (+ `audit-7/track-reports/`) | `94d604e` | NOT RECONCILED |
| `sweep-2026-12-07.md` (full-repo sweep, TG-1..TG-10) | `5f90028` | 0 blocker / 4 major / 6 minor |

Reconciliation ledger: `docs/state/reconciliation-ledger-2026-12-08.md`
(76 rows, NOT RECONCILED overall; recon run closed 8 Dec except #190,
which is device-gated). No new audit run yet against main `f827786`.
