# ============================================================
# As Above, So Below. As Within, So Without.
# The Future Dictates the Past and the Past is Always Present.
# ============================================================
"""Golden-fixture tests for the yt-dlp response contract (audit-3 Q7).

The fixtures under ``test/python/fixtures/`` are REAL yt-dlp payloads,
fetched 5 Dec 2026 with yt-dlp 2026.11.23 and redacted before check-in
(see ``fixtures/README.md`` for the fetch commands and the redaction
list): ``ytsearch_flat.json`` is a ``ytsearch5:`` flat search, ``formats
_video.json`` is a single video's full info dict with 16 formats, and
``playlist_flat.json`` is a channel-videos playlist. Each test feeds a
fixture through the real bridge entry point (``search_media`` /
``get_available_formats``) with a stubbed ``YoutubeDL`` returning the
fixture, so a yt-dlp schema change that reshapes a field the bridge
reads fails here instead of at runtime on a device. All tests run
offline with a stubbed ``yt_dlp`` module.
"""

import copy
import importlib.util
import json
from pathlib import Path
import sys
import types
import unittest
from unittest.mock import patch

PY_DIR = Path(__file__).resolve().parents[2] / "android/app/src/main/python/sovereign_yt"
FIXTURES = Path(__file__).resolve().parent / "fixtures"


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
        return _load_module("sovereign_yt_bridge_golden_test", PY_DIR / "bridge.py")


def _load_fixture(name):
    with open(FIXTURES / name, encoding="utf-8") as fh:
        return json.load(fh)


class FixtureYoutubeDL:
    canned_info = {}
    seen_targets = []

    def __init__(self, opts):
        self.opts = opts

    def __enter__(self):
        return self

    def __exit__(self, *exc):
        return False

    def extract_info(self, url, download=False):
        type(self).seen_targets.append(url)
        return copy.deepcopy(type(self).canned_info)

    def prepare_filename(self, info):
        return "/tmp/fake_out.bin"


class GoldenFixtureTests(unittest.TestCase):
    def setUp(self):
        self.bridge = _load_bridge()
        FixtureYoutubeDL.canned_info = {}
        FixtureYoutubeDL.seen_targets = []

    def _run_with_fixture(self, fixture_name, call):
        FixtureYoutubeDL.canned_info = _load_fixture(fixture_name)
        with patch.object(_YTDLP_STUB, "YoutubeDL", FixtureYoutubeDL, create=True):
            return json.loads(call())

    def test_search_fixture_returns_all_five_entries_in_order(self):
        result = self._run_with_fixture(
            "ytsearch_flat.json",
            lambda: self.bridge.search_media("youtube-dl test video", "youtube", 5),
        )
        self.assertEqual(FixtureYoutubeDL.seen_targets, ["ytsearch5:youtube-dl test video"])
        self.assertEqual(result["status"], "success")
        self.assertEqual(
            [r["title"] for r in result["results"]],
            [
                "Drivers License Test • DMV Test in 5 Minutes. Fastest Free Guide for Passing the CA DMV Drive Test",
                "Drive Test #1: Pre-test",
                "youtube-dl test video [BaW_jenozKc]",
                "DVS Road Test - What to Expect",
                "What to Expect on the Driving Test - Road Test Tips",
            ],
        )
        self.assertEqual(
            [r["duration"] for r in result["results"]],
            [310, 176, 10, 272, 906],
        )
        self.assertEqual(
            [r["uploader"] for r in result["results"]],
            [
                "Drivers Ed Direct Driving School",
                "Washington State Department of Licensing",
                "yt-dlp Viewers",
                "Minnesota Department of Public Safety",
                "Zutobi Drivers Ed",
            ],
        )
        self.assertEqual(
            result["results"][2]["url"],
            "https://www.youtube.com/watch?v=DTi8wZ1a1TA",
        )
        for row in result["results"]:
            self.assertTrue(row["thumbnail"].startswith("https://i.ytimg.com/vi/"))

    def test_search_fixture_limit_slices_entries(self):
        result = self._run_with_fixture(
            "ytsearch_flat.json",
            lambda: self.bridge.search_media("youtube-dl test video", "youtube", 2),
        )
        self.assertEqual(result["status"], "success")
        self.assertEqual(len(result["results"]), 2)
        self.assertEqual(
            result["results"][0]["title"],
            "Drivers License Test • DMV Test in 5 Minutes. Fastest Free Guide for Passing the CA DMV Drive Test",
        )

    def test_formats_fixture_returns_fifteen_parsed_formats(self):
        result = self._run_with_fixture(
            "formats_video.json",
            lambda: self.bridge.get_available_formats("https://www.youtube.com/watch?v=DTi8wZ1a1TA"),
        )
        self.assertEqual(result["status"], "success")
        self.assertFalse(result["is_playlist"])
        self.assertEqual(result["title"], "youtube-dl test video [BaW_jenozKc]")
        self.assertEqual(
            [f["format_id"] for f in result["formats"]],
            ["233", "234", "139", "140", "251", "269", "160", "230", "134",
             "605", "243", "232", "136", "270", "137"],
        )
        by_id = {f["format_id"]: f for f in result["formats"]}
        self.assertNotIn("sb0", by_id)
        audio = by_id["140"]
        self.assertEqual(audio["ext"], "m4a")
        self.assertEqual(audio["resolution"], "audio only")
        self.assertEqual(audio["filesize"], 161593)
        self.assertEqual(audio["abr"], 130.08)
        self.assertEqual(audio["acodec"], "mp4a.40.2")
        video = by_id["137"]
        self.assertEqual(video["ext"], "mp4")
        self.assertEqual(video["resolution"], "1920x1080")
        self.assertEqual(video["vbr"], 323.227)
        self.assertEqual(video["filesize"], 399994)
        info = result["info"]
        self.assertEqual(info["id"], "DTi8wZ1a1TA")
        self.assertEqual(info["title"], "youtube-dl test video [BaW_jenozKc]")
        self.assertEqual(info["uploader"], "yt-dlp Viewers")
        self.assertEqual(info["channel"], "yt-dlp Viewers")
        self.assertEqual(info["duration"], 10)
        self.assertEqual(info["release_year"], "2024")
        self.assertEqual(info["webpage_url"], "https://www.youtube.com/watch?v=DTi8wZ1a1TA")
        self.assertEqual(info["extractor"], "Youtube")

    def test_playlist_fixture_reports_playlist_shape(self):
        result = self._run_with_fixture(
            "playlist_flat.json",
            lambda: self.bridge.get_available_formats(
                "https://www.youtube.com/channel/UCX5DG0bBjnQbwKRCyYzxZdw/videos"),
        )
        self.assertEqual(result["status"], "success")
        self.assertTrue(result["is_playlist"])
        self.assertEqual(result["title"], "yt-dlp Viewers - Videos")
        self.assertEqual(result["track_count"], 2)
        self.assertEqual(result["formats"], [])

    def test_fixtures_contain_no_redacted_fields(self):
        banned_keys = {
            "__x_forwarded_for_ip", "http_headers", "epoch",
            "requested_downloads", "requested_formats",
        }

        def walk(node):
            if isinstance(node, dict):
                for key, value in node.items():
                    self.assertNotIn(key, banned_keys)
                    walk(value)
            elif isinstance(node, list):
                for value in node:
                    walk(value)
            elif isinstance(node, str):
                self.assertNotIn("googlevideo.com", node)

        for name in ("ytsearch_flat.json", "formats_video.json", "playlist_flat.json"):
            walk(_load_fixture(name))


if __name__ == "__main__":
    unittest.main()
