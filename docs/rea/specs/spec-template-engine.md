# Spec — Beets template-engine shape for Sentinel naming (spec only, no PR)

- **Date:** 8 Dec 2026
- **Status:** SPEC ONLY — no code built, no PR placed.
- **Source:** Beets REA pass 2, `track5-beets.md` B10–B14 (§3.2), §4
  Sentinel cross-check.
- **Tagger base verified against:** main `5368f2e2` (8 Dec 2026; PR #202 merged).

## Standing rule (do not decide, do not change)

Sentinel naming is **LOCKED** (Glenn, 11 Nov 2026):
`TT - Album Artist · Title.ext` (U+00B7); Title Case with a closed
small-words list; `ft. X & Y` at the end of TITLE and ARTIST;
ALBUM_ARTIST main artist only. This spec adopts the *engine shape*
only. It changes no rule, no separator, no case list, and no feat
placement. Any future template that renders a different name is a
naming-policy decision for Glenn, not an implementation detail.

## What is already on main (verified live)

- `lib/core/sentinel_policy.dart:169` `SentinelPolicy.expectedFileName`
  builds the locked name today by direct string assembly
  (title-case → feat split → version-noise strip → track number →
  `TitleCleaner.buildSentinelFileName(albumArtist:title:trackNo:ext:)`).
  It is one fixed template expressed as code, not an engine.
- `lib/core/title_case.dart` — the Title Case function (Kid3
  `toTitleCase()`, MIT, attribution kept). Beets' `%title{}`
  (`string.capwords`, no small-words list) is **NOT** the Sentinel
  Title Case and must never be substituted for it.
- `lib/core/sentinel_names.dart` — the formal-names table.
- `lib/services/ghost_matcher.dart` — the Beets port (Distance,
  string distance) already landed with its MIT attribution row
  (`LICENSES.md` row 37). No new attribution is owed by an
  engine-shape adoption (fresh implementation, no Beets code pasted).

## Engine shape (to build once the policy decisions below land)

Port Beets' *shape*, not its compiler (`track5-beets.md` B10):

1. **Parser, not AST-`exec`.** Beets compiles templates to Python
   AST and `exec`s them — a non-starter on Android and unnecessary
   for a fixed template. Port the parser shape only: a left-to-right
   scanner for `$var` and `%func{arg1,arg2}` with safe-substitute
   semantics (unknown symbols left intact) and an
   interpret-with-fallback discipline (a failing function call
   renders as a visible marker, never a crash, never a silent drop).
2. **One production template.** The locked Sentinel name as a single
   template string, e.g. (illustrative, not a new rule):
   `%{track.2} - $albumartist · $title` — where `$title` already
   carries Title Case + `ft. X & Y` from the existing Sentinel
   functions, and `%{track.2}` is Kid3's width suffix (already
   documented in `track3-kid3.md` D6). The template must render
   byte-identical names to `expectedFileName` today; the migration
   is proven by a test asserting old-vs-new equality over the
   existing `sentinel_policy_test.dart` corpus.
3. **Function registry, not string concatenation.** A small registry
   (`%sentinel_title{}`, `%track{}`-style) so a future variant adds
   a function, not a new code path. The registry must contain
   Sentinel's own Title Case — never Beets' `capwords`.
4. **Query dispatch (Beets B11) as the extension point.** Beets
   walks an ordered `paths` list and takes the first query that
   matches (`comp:true`, `singleton:true`, else `default`). The
   engine should support that dispatch shape — but with **one**
   entry (the locked template) until Glenn decides the
   compilation/singleton variants (see below).
5. **Disambiguation-first collisions (Beets B13).** A Sentinel
   collision (same `TT - Album Artist · Title`) should first gain a
   *meaningful* disambiguator (year/label/catalog#) and only then a
   mechanical suffix — never silently overwrite, never silently
   renumber the track. The disambiguator list is a policy decision
   (see below); the engine must support `%aunique{keys, disam,
   bracket}`-shaped resolution once the list exists.
6. **Sanitisation as a visible table (Beets B14).** What happens to
   `/`, `:`, `?`, control chars, leading dots — one replacement
   table in the engine, not ad-hoc `replace()` calls. The `·`
   (U+00B7) separator and `ft.` handling belong in that table as
   explicit entries.

## Policy decisions owed (Glenn's call — the build is blocked on these)

- **D1 — Compilation variant.** How does a Various-Artists release
  render? (Beets' `comp:` split is the shape; the Sentinel rendering
  is undecided.) Until decided, the engine ships with one template.
- **D2 — Singleton variant.** How does a track with no album render?
  Same status as D1.
- **D3 — Disambiguator list.** Ordered fields for `%aunique{}`
  (suggest: year, label, catalog number — Glenn's call).
- **D4 — Length cap.** Sentinel's 150-char cap is always on
  (stricter than Kid3's off-by-default 255); the engine must enforce
  it in *bytes* for ext4/FAT compatibility. Confirm the cap stays
  150 and stays always-on.

## Acceptance criteria (for the build PR, when unblocked)

- `expectedFileName` output is byte-identical before/after, proven
  by the existing `sentinel_policy_test.dart` corpus plus a
  dedicated old-vs-new equality test.
- Unknown `$var` / failing `%func{}` renders a visible marker and
  never crashes, never silently drops the name.
- No Beets default template (`$track $title`, no separator, no case
  rule) and no Beets `%title{}` (`capwords`) anywhere in the code.
- `sentinel_policy_test.dart`, `sentinel_date_test.dart`, and the
  Forge handoff tests still pass; `flutter analyze` clean.

## What it needs to proceed

- **Glenn's decisions D1–D4** (above). The engine core (parser +
  registry + one template) is buildable without them; the
  query-dispatch entries and disambiguation list are not.
- **No device, no laptop-only step.** Pure Dart, CI-verifiable.
