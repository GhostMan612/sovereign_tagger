# Decision — TagSplitter NOT wireable (spec only, Glenn's call)

- **Date:** 8 Dec 2026
- **Status:** DECISION — not built, no PR. The grouping it would serve is a feature decision for Glenn, not a wire.
- **Source:** Poweramp REA pass 2 (TagModel / TagSplitter ported in PR #181, merged 7 Dec); TagModel wired in PR #203 (merged 8 Dec, squash 8327ad3).
- **Tagger base verified against:** main `585d7091` (8 Dec 2026, round-2 verification).

## Verdict

`TagSplitter` has no production call site. No production code splits an
ARTIST / COMPOSER / GENRE tag value anywhere in the app, so there is nothing
to wire it into. The Library ARTISTS view groups by the whole MediaStore
artist string; splitting there would be a new multi-artist-grouping feature,
not a wire — and that grouping is Glenn's decision.

## Evidence (verified live on main `585d7091`)

- `lib/tabs/tab_grabber.dart:702` — the grabber takes the first comma-artist
  (`artist.split(',').first.trim()`) when guessing artist/title from download
  metadata. A download hint, not a tag split.
- `lib/services/ghost_brain.dart:2680` — Ghost Brain splits *search queries*,
  not tags (`a.split(RegExp(r'\s*(?:,|\&|feat|ft|x|and)\s*'))` inside
  `_byArtist`). Query matching, not tag parsing.
- `lib/tabs/tab_library.dart:699-702` — the ARTISTS view groups by the whole
  string (`groups.putIfAbsent(t.artist, ...)`). Splitting here changes what
  the Library shows — a feature.
- `TagModel` (the sibling class) *is* wired: `ForgeEditExecutor` YEAR compare
  goes through `TagModel.normalizeYearString` (PR #203). `TagSplitter` has no
  equivalent call site.

## Also considered and rejected

Round-tripping `applyToFile`'s read map through
`TagModel.fromTagMap(...).toTagMap()` — near-identity, and a real regression
for corrupt artwork: undecodable `ARTWORK_BASE64` would be dropped, so an
image-delete would be refused as `noSuchKey` on a file that holds corrupt art.

## What it needs to proceed

- **Glenn's decision:** Library multi-artist grouping — yes/no, and if yes,
  the grouping rule (split on `,`, `&`, `ft.`/`feat.`; how a split artist
  renders in the ARTISTS view; whether the split is display-only or stored).
- No device, no laptop-only step once decided. Pure Dart, CI-verifiable.

## Non-goals

- Do NOT wire `TagSplitter` into the grabber's first-comma-artist guess or
  into Ghost Brain query matching — those are different operations with
  different separators.
- Do NOT split Library grouping without the decision above.
