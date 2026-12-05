# Git/CI-CD Master Handbook (Dec 2026)

Reference set handed over by Glenn, 4 Dec 2026. Keep in repo so any agent working the repo or its CI can read the same source.

- `git_cicd_master_handbook_2_xwvx.pdf` — Git/CI-CD master set, all 4 packs (Git rescue + gh CLI, Actions core/matrix/caching, security/OIDC/releases, capstone)

Fit: highest PR velocity of any repo, active audit-fix loop. Note the workflow-scope limit: every template writes .github/workflows/*, which this VM's token cannot touch — workflow changes are draft-from-here / Glenn-applies-it (same as the M7 patch). The handbook never mentions the 2,000 min/month cap, 20+ min queue waits, draft-PRs-needing-ready-for-review, MERGEABLE/CLEAN, or never-chain-branch-delete — all added as his Rules 9–12 in the notes.

Working notes (tuned to this repo): `~/workspace/research_notes/git-cicd-master-handbook-notes.md` on Phoenix's side.
