# ============================================================
# As Above, So Below. As Within, So Without.
# The Future Dictates the Past and the Past is Always Present.
# ============================================================
"""Defensive-guard tests for the yt-dlp bridge (stdlib only).

Covers the Dec 2026 audit minors m7/m8/m9/m12: malformed yt-dlp output must
never kill a whole picker/search/download, a string genre must stay whole,
playlist per-item failures must be surfaced, and the real ffmpeg return code
must survive the FFmpegKit backend. All tests run offline with a stubbed
``yt_dlp`` module. Each test fails on the pre-guard code.
"""

import importlib.util
import json
from pathlib import Path
import sys
import tempfile
import types
import unittest
from unittest.mock import patch

PY_DIR = Path(__file__).resolve().parents[2] / "android/app/src/main/python/sovereign_yt"


def _load_module(name, path):
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def _make_ytdlp_stub():
    package = types.ModuleType("yt_dlp")
    package.__path__ = []
    version = types.ModuleType("yt_dlp.version")
    version.__version__ = "2026.10.26"
    package.version = version
    utils = types.ModuleType("yt_dlp.utils")

    class Popen:
        @classmethod
        def run(cls, *args, **kwargs):
            raise RuntimeError("stub Popen.run must not be called")

    utils.Popen = Popen
    package.utils = utils
    extractor = types.ModuleType("yt_dlp.extractor")
    extractor.gen_extractors = lambda: []
    package.extractor = extractor
    return package


_YTDLP_STUB = _make_ytdlp_stub()


def _load_bridge():
    with patch.dict(sys.modules, {"yt_dlp": _YTDLP_STUB, "yt_dlp.version": _YTDLP_STUB.version}):
        return _load_module("sovereign_yt_bridge_test", PY_DIR / "bridge.py")


class FakeYoutubeDL:
    captured_opts = []
    canned_info = {}

    def __init__(self, opts):
        self.opts = opts
        type(self).captured_opts.append(opts)

    def __enter__(self):
        return self

    def __exit__(self, *exc):
        return False

    def extract_info(self, url, download=False):
        return dict(type(self).canned_info)

    def prepare_filename(self, info):
        return "/tmp/fake_out.bin"


class FakeProgressCallback:
    def __init__(self):
        self.payloads = []

    def invoke(self, payload):
        self.payloads.append(json.loads(payload))


def _fake_ffmpegkit_lib(rc, output=b""):
    class FakeLib:
        def __init__(self):
            self.returncode = rc

        def ffmpeg_kit_execute(self, command):
            return 1

        def ffprobe_kit_execute(self, command):
            return 1

        def ffmpeg_kit_session_get_return_code(self, handle):
            return self.returncode

        def ffmpeg_kit_session_get_output(self, handle):
            return output

        def ffmpeg_kit_session_get_logs_as_string(self, handle):
            return b""

        def ffmpeg_kit_config_get_ffmpeg_version(self):
            return b"7.0"

        def ffmpeg_kit_close_session(self, handle):
            return None

    return FakeLib()


GOOD_FORMAT = {
    "format_id": "140", "ext": "m4a", "resolution": None,
    "filesize": 3500000, "filesize_approx": None,
    "vcodec": "none", "acodec": "mp4a.40.2",
    "abr": 128, "vbr": None, "format_note": "",
}


class FormatGuardTests(unittest.TestCase):
    def setUp(self):
        self.bridge = _load_bridge()

    def _fetch(self, formats):
        FakeYoutubeDL.captured_opts = []
        FakeYoutubeDL.canned_info = {
            "title": "Guarded Track",
            "id": "guard123",
            "formats": formats,
        }
        with patch.object(_YTDLP_STUB, "YoutubeDL", FakeYoutubeDL, create=True):
            return json.loads(self.bridge.get_available_formats(
                "https://www.youtube.com/watch?v=guard123"))

    def test_null_formats_returns_empty_list_not_error(self):
        result = self._fetch(None)
        self.assertEqual(result["status"], "success")
        self.assertEqual(result["formats"], [])

    def test_non_list_formats_returns_empty_list_not_error(self):
        result = self._fetch("not-a-list")
        self.assertEqual(result["status"], "success")
        self.assertEqual(result["formats"], [])

    def test_non_dict_format_entry_skipped_and_good_entry_kept(self):
        result = self._fetch(["junk-string", 42, None, dict(GOOD_FORMAT)])
        self.assertEqual(result["status"], "success")
        self.assertEqual([f["format_id"] for f in result["formats"]], ["140"])

    def test_well_formed_formats_still_parse(self):
        result = self._fetch([dict(GOOD_FORMAT)])
        self.assertEqual(result["status"], "success")
        self.assertEqual(len(result["formats"]), 1)
        self.assertEqual(result["formats"][0]["format_id"], "140")


class SearchGuardTests(unittest.TestCase):
    def setUp(self):
        self.bridge = _load_bridge()

    def _search(self, entries):
        FakeYoutubeDL.captured_opts = []
        FakeYoutubeDL.canned_info = {"entries": entries}
        with patch.object(_YTDLP_STUB, "YoutubeDL", FakeYoutubeDL, create=True):
            return json.loads(self.bridge.search_media("guard", "youtube", 15))

    def test_non_numeric_duration_skips_only_that_entry(self):
        result = self._search([
            {"id": "bad1", "title": "Bad Duration", "uploader": "X",
             "duration": "soon", "url": "https://example.com/bad1",
             "thumbnails": []},
            {"id": "good1", "title": "Good Duration", "uploader": "X",
             "duration": 213, "url": "https://example.com/good1",
             "thumbnails": []},
            {"id": "str1", "title": "String Duration", "uploader": "X",
             "duration": "180", "url": "https://example.com/str1",
             "thumbnails": []},
        ])
        self.assertEqual(result["status"], "success")
        self.assertEqual(
            [r["title"] for r in result["results"]],
            ["Good Duration", "String Duration"])
        self.assertEqual(result["results"][1]["duration"], 180)

    def test_non_dict_search_entry_skipped_not_fatal(self):
        result = self._search([
            "junk-string",
            {"id": "good1", "title": "Good Entry", "uploader": "X",
             "duration": 10, "url": "https://example.com/good1",
             "thumbnails": []},
        ])
        self.assertEqual(result["status"], "success")
        self.assertEqual(len(result["results"]), 1)
        self.assertEqual(result["results"][0]["title"], "Good Entry")


class ThumbnailGuardTests(unittest.TestCase):
    def setUp(self):
        self.bridge = _load_bridge()

    def test_non_dict_thumbnail_entry_skipped(self):
        url = self.bridge._best_thumbnail({
            "thumbnails": [
                "junk-string",
                {"url": "https://example.com/img.jpg", "preference": 1,
                 "width": 10, "height": 10},
            ],
            "thumbnail": "https://example.com/fallback.jpg",
        })
        self.assertEqual(url, "https://example.com/img.jpg")

    def test_only_non_dict_thumbnails_fall_back_without_crashing(self):
        url = self.bridge._best_thumbnail({
            "thumbnails": ["junk-string", 42],
            "thumbnail": "https://example.com/fallback.jpg",
        })
        self.assertEqual(url, "https://example.com/fallback.jpg")

    def test_non_list_thumbnails_falls_back_without_crashing(self):
        url = self.bridge._best_thumbnail({
            "thumbnails": "not-a-list",
            "thumbnail": "https://example.com/fallback.jpg",
        })
        self.assertEqual(url, "https://example.com/fallback.jpg")


class GenreTests(unittest.TestCase):
    def setUp(self):
        self.bridge = _load_bridge()

    def test_string_genre_is_kept_whole(self):
        block = self.bridge._info_block({"id": "g1", "genres": "Rock"})
        self.assertEqual(block["genre"], "Rock")

    def test_list_genre_still_takes_first(self):
        block = self.bridge._info_block({"id": "g1", "genres": ["Rock", "Pop"]})
        self.assertEqual(block["genre"], "Rock")

    def test_singular_genre_still_used_when_no_genres(self):
        block = self.bridge._info_block({"id": "g1", "genre": "Jazz"})
        self.assertEqual(block["genre"], "Jazz")

    def test_no_genre_is_empty_string(self):
        block = self.bridge._info_block({"id": "g1"})
        self.assertEqual(block["genre"], "")


class PlaylistFailureTests(unittest.TestCase):
    def setUp(self):
        self.bridge = _load_bridge()
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)

    def test_per_item_failures_surfaced_in_errors_items_kept(self):
        good_path = str(Path(self.tmp.name) / "good.m4a")
        Path(good_path).write_bytes(b"audio")
        FakeYoutubeDL.canned_info = {
            "_type": "playlist",
            "title": "Guarded Playlist",
            "entries": [
                {"title": "Good Track", "playlist_index": 1,
                 "requested_downloads": [{"filepath": good_path}]},
                {"title": "Missing Track", "playlist_index": 2,
                 "requested_downloads": [{"filepath": str(Path(self.tmp.name) / "missing.m4a")}]},
                "boom-entry",
            ],
        }
        callback = FakeProgressCallback()
        with patch.object(_YTDLP_STUB, "YoutubeDL", FakeYoutubeDL, create=True):
            result = json.loads(self.bridge.download(
                "https://www.youtube.com/playlist?list=guard",
                json.dumps({"formatId": "bestaudio", "playlist": True}),
                "job-guard",
                self.tmp.name,
                callback,
            ))
        self.assertEqual(result["status"], "success")
        finished = [p for p in callback.payloads if p.get("status") == "finished"]
        self.assertEqual(len(finished), 1)
        payload = finished[0]
        self.assertTrue(payload["isPlaylist"])
        self.assertEqual(len(payload["items"]), 1)
        self.assertEqual(payload["items"][0]["filePath"], good_path)
        self.assertEqual(len(payload["errors"]), 2)
        by_title = {e["title"]: e for e in payload["errors"]}
        self.assertIn("Missing Track", by_title)
        self.assertIn("downloaded file not found", by_title["Missing Track"]["error"])
        self.assertEqual(by_title["Missing Track"]["playlist_index"], 2)
        self.assertIn("", by_title)
        self.assertTrue(by_title[""]["error"])


class FfmpegReturnCodeTests(unittest.TestCase):
    def setUp(self):
        self.bridge = _load_bridge()
        self.bridge._FFMPEGKIT.update(
            {"lib": None, "version": "", "error": "", "patched": False,
             "argvApi": None}
        )
        self.__original_run = self.bridge.yt_dlp.utils.Popen.run

    def tearDown(self):
        self.bridge.yt_dlp.utils.Popen.run = self.__original_run
        self.bridge._FFMPEGKIT.update(
            {"lib": None, "version": "", "error": "", "patched": False,
             "argvApi": None}
        )

    def _exec(self, rc):
        self.bridge._FFMPEGKIT["lib"] = _fake_ffmpegkit_lib(rc, b"out")
        return self.bridge._ffmpegkit_exec_full(
            ["ffmpeg", "-i", "in.m4a", "out.m4a"])

    def test_real_return_code_preserved_not_collapsed_to_one(self):
        out, status, rc = self._exec(2)
        self.assertEqual(out, "out")
        self.assertEqual(status, 1)
        self.assertEqual(rc, 2)

    def test_success_still_returns_zero(self):
        _, status, rc = self._exec(0)
        self.assertEqual(status, 0)
        self.assertEqual(rc, 0)

    def test_negative_return_code_preserved(self):
        _, status, rc = self._exec(-22)
        self.assertEqual(status, 1)
        self.assertEqual(rc, -22)

    def test_compat_wrapper_still_returns_zero_or_one(self):
        self.bridge._FFMPEGKIT["lib"] = _fake_ffmpegkit_lib(-22, b"out")
        out, status = self.bridge._ffmpegkit_exec(
            ["ffmpeg", "-i", "in.m4a", "out.m4a"])
        self.assertEqual(out, "out")
        self.assertEqual(status, 1)

    def test_patched_run_forwards_real_return_code_to_ytdlp(self):
        lib = _fake_ffmpegkit_lib(0, b"ffmpeg version 7.0")
        self.bridge._FFMPEGKIT["lib"] = lib
        self.bridge._FFMPEGKIT["error"] = ""
        self.assertTrue(self.bridge._install_ffmpegkit_backend())
        lib.returncode = 2
        _, _, rc = self.bridge.yt_dlp.utils.Popen.run(
            ["ffmpeg", "-i", "in.m4a", "out.m4a"])
        self.assertEqual(rc, 2)


if __name__ == "__main__":
    unittest.main()
