# Git/CI-CD Master Handbook (Dec 2026)

Reference set handed over by Glenn, 4 Dec 2026. Keep in repo so any agent working the repo or its CI can read the same source.

- `git_cicd_master_handbook_2_xwvx.pdf` — Git/CI-CD master set, all 4 packs (Git rescue + gh CLI, Actions core/matrix/caching, security/OIDC/releases, capstone)

Fit: highest PR velocity of any repo, active audit-fix loop. Note the workflow-scope limit: every template writes .github/workflows/*, which this VM's token cannot touch — workflow changes are draft-from-here / Glenn-applies-it (same as the M7 patch). The handbook never mentions the 2,000 min/month cap, 20+ min queue waits, draft-PRs-needing-ready-for-review, MERGEABLE/CLEAN, or never-chain-branch-delete — all added as his Rules 9–12 in the notes.

Working notes (tuned to this repo): `~/workspace/research_notes/git-cicd-master-handbook-notes.md` on Phoenix's side.

## Update — Git / CI-CD 10-Pack (Dec 2026)

The 4-pack PDF has been swapped for the Git / GitHub Actions Complete 10-Pack Masterbook (`git_github_actions_complete_masterbook_5_xshs.pdf`, 20 pp). Packs 1–3 reproduced verbatim; Packs 4–9 new (Worktrees/Bisect/Clean Rebase; Supply-Chain & 40-Char SHA Pinning; Release Engineering & Attestations; Portability & Composite Actions; Rulesets/CODEOWNERS/PR Hygiene; .gitattributes/Hooks/Secret Purge); Pack 10 revised (20-row superset decoder — all 13 original rows preserved + 7 new).

Headlines: Pack 8 §2 names the token-scope limit IN THE BOOK ITSELF (first handbook to state it: standard fine-grained PATs without the workflows scope cannot push edits to .github/workflows/*.yml — agents draft workflow patches for human review and local push). Pack 8's draft-PR lifecycle command VIOLATES Glenn's Rule 11 (gh pr ready && gh pr merge --squash --delete-branch chains the branch delete after the merge — the exact pattern that killed PR #23's head branch on 4 Dec; the && does not save it — ready → verify the merge commit on main → delete as a separate step). All three SHAs printed in Packs 5–7 are REAL (verified live via gh api). Template 2's hostile audit was run against current heads — headline items clean (no pull_request_target anywhere; no raw ${{ github.event.* }} in run: blocks; continue-on-error and || true hits benign); remaining: mutable @v4 tags everywhere except Atlas; missing concurrency in 6 repos' workflows; missing .gitattributes in 7 of 9 repos; no release.yml anywhere; no Dependabot anywhere. Pack 6 is the direct answer to G3-4/G4-4 (no release.yml); its windows-2022 pin matches TCS; its R8 mapping.txt archive row closes the LexiForge K2 gap. Pack 7 names the exact bug that broke the Gradle book's Pack 6 script (strtonum() on ubuntu-latest's mawk — use python3 for hex/math/ELF checks). Glenn's Rules 9–12 still need appending (the 10-pack absorbed only one — the token limit). M7 patch: removes branches: [main] from pull_request: in both Tagger workflows (still unpushed — token scope).

Working notes: ~/workspace/research_notes/git-cicd-master-handbook-notes.md (595 → 1,320 lines) on Phoenix's side.
