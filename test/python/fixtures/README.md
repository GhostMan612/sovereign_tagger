<!-- ============================================================ -->
<!-- As Above, So Below. As Within, So Without. -->
<!-- The Future Dictates the Past and the Past is Always Present. -->
<!-- ============================================================ -->

# Golden yt-dlp fixtures (audit-3 Q7)

Real yt-dlp response payloads, fetched 5 Dec 2026 with yt-dlp 2026.11.23
(`yt-dlp --flat-playlist` shape via `YoutubeDL.extract_info`, the same
call the bridge makes). Public YouTube data only; nothing user-identifying
was ever in these payloads, and the run-specific / token-bearing fields
were stripped before check-in (see below).

## Files

- `ytsearch_flat.json` — `ytsearch5:youtube-dl test video` with
  `extract_flat=True` (the exact options `search_media` uses): 5 entries.
- `formats_video.json` — `https://www.youtube.com/watch?v=DTi8wZ1a1TA`
  with `extract_flat="in_playlist"`, `noplaylist=True` (the exact options
  `get_available_formats` uses): full info dict, 16 formats.
- `playlist_flat.json` — `https://www.youtube.com/channel/UCX5DG0bBjnQbwKRCyYzxZdw/videos`
  with `extract_flat=True`: playlist shape (`_type: playlist`, 2 entries),
  for the `get_available_formats` playlist branch.

## Redactions (applied before check-in)

- Dropped everywhere: `__x_forwarded_for_ip` (egress IP yt-dlp records),
  `http_headers`, `epoch`, `requested_downloads`, `requested_formats`,
  `requested_subtitles`, `heatmap`, `automatic_captions`, `subtitles`,
  `chapters`.
- `formats_video.json` top level trimmed to the fields the bridge reads
  (`_info_block` + `formats`) plus public context (`view_count`,
  `duration_string`); per-format entries trimmed to `format_id`, `ext`,
  `resolution`, `filesize`, `filesize_approx`, `vcodec`, `acodec`, `abr`,
  `vbr`, `format_note`. Signed per-format `url` values (googlevideo,
  token-bearing, expiring) were dropped; the bridge never reads them.
- Thumbnails trimmed to the first 2 per entry. Descriptions kept as
  returned (short public video text).

## Companion golden file (Dart side)

`test/resources/vectors.bin` — 2-record `ghost_vectors.bin` in the exact
layout `GhostVectorIndex` reads (see `lib/services/ghost_vector_index.dart`
and the `_vectorBin` builder in `test/audit2_n_small_test.dart`): 20-byte
little-endian header `magic 0x47564543 ("GVEC")`, version `1`, engine id
`1` (`EmbeddingGemmaService.fallbackEngineId`), dims `256`, count `2`;
each record is `u16 pathLen + path bytes + u16 snippetLen + snippet
bytes + i64 modifiedMs + u32 snippetHash + 256 x f32`. Record 1 is
`/sample/reference-1.flac` / `sample` / `123456789` / `42` with vector
`[1, 0, …]`; record 2 is `/sample/reference-2.flac` / `chorus` /
`123456790` / `43` with vector `[0, 1, 0, …]`. Total 2160 bytes. Unlike
`_vectorBin(count: 2)`, the two records differ, so the file proves the
parser walks records instead of re-reading the first one twice.

## Refreshing

Re-fetch with the same yt-dlp version and queries, re-apply the redactions
above, and update `test_bridge_golden_fixtures.py` if YouTube's live
results changed (titles / ids / counts are live data and will drift).
If a fixture goes stale, prefer re-fetching over hand-editing: the point
of a golden file is that it is a real response, not a hand-built dict.
