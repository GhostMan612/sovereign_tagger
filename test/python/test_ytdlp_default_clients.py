"""Regression tests for the yt-dlp default player clients fix (stdlib only).

Guards the Dec 2026 FETCH FORMATS bug: bridge.py used to force
``player_client: ["android", "web", "ios"]``, which YouTube now answers with
only the fallback progressive format 18. The fix omits ``player_client`` so
yt-dlp uses its own defaults (tv_samsung/visionos/web) and returns the full
format list. All tests run offline with a stubbed ``yt_dlp`` module.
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


def _load_doctor():
    return _load_module("sovereign_yt_doctor_test", PY_DIR / "doctor.py")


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


FULL_FORMATS = [
    {"format_id": "137", "ext": "mp4", "resolution": "1920x1080", "filesize": None,
     "filesize_approx": 45000000, "vcodec": "avc1.640028", "acodec": "none",
     "abr": None, "vbr": 4500, "format_note": "1080p", "tbr": None, "height": None},
    {"format_id": "248", "ext": "webm", "resolution": "1920x1080", "filesize": None,
     "filesize_approx": None, "vcodec": "vp9", "acodec": "none",
     "abr": None, "vbr": 3200, "format_note": "1080p"},
    {"format_id": "140", "ext": "m4a", "vcodec": "none", "acodec": "mp4a.40.2",
     "abr": 128, "filesize": 3500000, "filesize_approx": None, "format_note": ""},
    {"format_id": "251", "ext": "webm", "vcodec": "none", "acodec": "opus",
     "abr": 160, "filesize": None, "filesize_approx": 4200000, "format_note": ""},
    {"format_id": "139", "ext": "m4a", "vcodec": "none", "acodec": "mp4a.40.2",
     "abr": 48, "filesize": None, "filesize_approx": None, "format_note": ""},
    {"format_id": "18", "ext": "mp4", "resolution": "640x360",
     "filesize": 12000000, "filesize_approx": None,
     "vcodec": "avc1.42001E", "acodec": "mp4a.40.2", "abr": 96, "vbr": None,
     "format_note": "360p"},
    {"format_id": "999", "ext": "mp4", "resolution": None, "filesize": None,
     "filesize_approx": 9000000, "vcodec": "avc1.640028", "acodec": "none",
     "abr": None, "vbr": 1500, "format_note": "720p"},
    {"format_id": "998", "ext": "m4a", "resolution": None, "filesize": None,
     "filesize_approx": None, "vcodec": "none", "acodec": "mp4a.40.2",
     "abr": 96, "format_note": ""},
    {"format_id": "sb0", "ext": "mhtml", "resolution": "320x180", "filesize": None,
     "filesize_approx": 1000, "vcodec": "none", "acodec": "none",
     "abr": None, "vbr": None, "format_note": "storyboard"},
    {"format_id": "sb1", "ext": "mhtml", "resolution": "160x90", "filesize": None,
     "filesize_approx": 500, "vcodec": "none", "acodec": "none",
     "abr": None, "vbr": None, "format_note": "storyboard"},
]


class BaseOptsTests(unittest.TestCase):
    def setUp(self):
        self.bridge = _load_bridge()

    def test_shared_opts_set_no_player_client(self):
        opts = self.bridge._base_opts()
        youtube_args = (opts.get("extractor_args") or {}).get("youtube") or {}
        self.assertNotIn("player_client", youtube_args)
        self.assertNotIn("extractor_args", opts)

    def test_shared_opts_are_fresh_dicts(self):
        first = self.bridge._base_opts()
        first["quiet"] = False
        second = self.bridge._base_opts()
        self.assertTrue(second["quiet"])
        self.assertIsNot(first, second)

    def test_shared_opts_still_pass_cookiefile(self):
        opts = self.bridge._base_opts(cookiefile="/tmp/cookies.txt")
        self.assertEqual(opts.get("cookiefile"), "/tmp/cookies.txt")

    def test_search_media_uses_no_player_client(self):
        FakeYoutubeDL.captured_opts = []
        FakeYoutubeDL.canned_info = {
            "entries": [
                {"id": "dQw4w9WgXcQ", "title": "Rick Astley", "uploader": "Rick",
                 "duration": 213, "url": "https://www.youtube.com/watch?v=dQw4w9WgXcQ",
                 "thumbnails": []},
            ],
        }
        with patch.object(_YTDLP_STUB, "YoutubeDL", FakeYoutubeDL, create=True):
            result = json.loads(self.bridge.search_media("rick astley", "youtube", 15))
        self.assertEqual(result["status"], "success")
        self.assertEqual(len(FakeYoutubeDL.captured_opts), 1)
        self.assertNotIn("extractor_args", FakeYoutubeDL.captured_opts[0])


class FormatNormalizationTests(unittest.TestCase):
    def setUp(self):
        self.bridge = _load_bridge()

    def _fetch(self, formats):
        FakeYoutubeDL.captured_opts = []
        FakeYoutubeDL.canned_info = {
            "title": "Rick Astley - Never Gonna Give You Up",
            "id": "dQw4w9WgXcQ",
            "formats": formats,
        }
        with patch.object(_YTDLP_STUB, "YoutubeDL", FakeYoutubeDL, create=True):
            return json.loads(self.bridge.get_available_formats("https://www.youtube.com/watch?v=dQw4w9WgXcQ"))

    def test_full_default_client_response_parses(self):
        result = self._fetch(FULL_FORMATS)
        self.assertEqual(result["status"], "success")
        self.assertFalse(result["is_playlist"])
        by_id = {f["format_id"]: f for f in result["formats"]}
        for wanted in ("137", "248", "140", "251", "139", "18", "999", "998"):
            self.assertIn(wanted, by_id)

    def test_storyboards_excluded(self):
        result = self._fetch(FULL_FORMATS)
        ids = {f["format_id"] for f in result["formats"]}
        self.assertNotIn("sb0", ids)
        self.assertNotIn("sb1", ids)
        self.assertNotIn("mhtml", {f["ext"] for f in result["formats"]})

    def test_audio_only_and_video_only_classified(self):
        result = self._fetch(FULL_FORMATS)
        by_id = {f["format_id"]: f for f in result["formats"]}
        for audio_id in ("140", "251", "139", "998"):
            self.assertEqual(by_id[audio_id]["resolution"], "audio only")
        self.assertEqual(by_id["137"]["resolution"], "1920x1080")
        self.assertEqual(by_id["999"]["resolution"], "unknown")

    def test_missing_filesize_and_null_fields_do_not_crash(self):
        result = self._fetch(FULL_FORMATS)
        by_id = {f["format_id"]: f for f in result["formats"]}
        self.assertIsNone(by_id["248"]["filesize"])
        self.assertEqual(by_id["251"]["filesize"], 4200000)
        self.assertEqual(by_id["140"]["filesize"], 3500000)
        self.assertIsNone(by_id["137"]["abr"])
        self.assertIsNone(by_id["18"]["vbr"])

    def test_format_fetch_uses_no_player_client(self):
        self._fetch(FULL_FORMATS)
        self.assertEqual(len(FakeYoutubeDL.captured_opts), 1)
        self.assertNotIn("extractor_args", FakeYoutubeDL.captured_opts[0])


class DownloadOptsTests(unittest.TestCase):
    def setUp(self):
        self.bridge = _load_bridge()
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)

    def _download(self, format_id, extra=None):
        FakeYoutubeDL.captured_opts = []
        out_path = str(Path(self.tmp.name) / "out.m4a")
        FakeYoutubeDL.canned_info = {
            "title": "Rick Astley",
            "requested_downloads": [{"filepath": out_path}],
        }
        options = {"formatId": format_id}
        if extra:
            options.update(extra)
        callback = FakeProgressCallback()
        with patch.object(_YTDLP_STUB, "YoutubeDL", FakeYoutubeDL, create=True):
            result = json.loads(self.bridge.download(
                "https://www.youtube.com/watch?v=dQw4w9WgXcQ",
                json.dumps(options),
                "job1",
                self.tmp.name,
                callback,
            ))
        return result, callback

    def test_single_download_opts_preserve_player_skip_no_player_client(self):
        result, _ = self._download("bestaudio")
        self.assertEqual(result["status"], "success")
        self.assertEqual(len(FakeYoutubeDL.captured_opts), 1)
        youtube_args = FakeYoutubeDL.captured_opts[0].get("extractor_args", {}).get("youtube", {})
        self.assertNotIn("player_client", youtube_args)
        self.assertEqual(youtube_args.get("player_skip"), ["configs"])

    def test_split_download_opts_preserve_player_skip_no_player_client(self):
        result, _ = self._download("137+140")
        self.assertEqual(result["status"], "success")
        self.assertEqual(len(FakeYoutubeDL.captured_opts), 2)
        for opts in FakeYoutubeDL.captured_opts:
            youtube_args = opts.get("extractor_args", {}).get("youtube", {})
            self.assertNotIn("player_client", youtube_args)
            self.assertEqual(youtube_args.get("player_skip"), ["configs"])

    def test_download_opts_keep_cookiefile_with_configs_only_skip(self):
        result, _ = self._download("bestaudio", {"cookiefile": "/private/cookies.txt"})
        self.assertEqual(result["status"], "success")
        self.assertEqual(len(FakeYoutubeDL.captured_opts), 1)
        opts = FakeYoutubeDL.captured_opts[0]
        self.assertEqual(opts.get("cookiefile"), "/private/cookies.txt")
        youtube_args = opts.get("extractor_args", {}).get("youtube", {})
        self.assertNotIn("player_client", youtube_args)
        self.assertEqual(youtube_args.get("player_skip"), ["configs"])


class DoctorRegistryTests(unittest.TestCase):
    def setUp(self):
        self.doctor = _load_doctor()

    def test_registry_does_not_emit_broken_player_clients(self):
        entry = self.doctor.PATCH_REGISTRY["youtube_android_blocked"]
        self.assertEqual(entry["current"], [])
        for hotfix in entry["hotfix"]:
            self.assertNotIn(hotfix, ("android,web", "web", "ios"))
        self.assertTrue(any("omit" in h for h in entry["hotfix"]))

    def test_diagnose_still_surfaces_entry_with_fixed_hotfix(self):
        result = json.loads(self.doctor.diagnose("Sign in to confirm you’re not a bot"))
        self.assertEqual(result["status"], "success")
        hits = [h for h in result["hits"] if h["patch_id"] == "youtube_android_blocked"]
        self.assertEqual(len(hits), 1)
        self.assertTrue(any("omit" in h for h in hits[0]["hotfix"]))

    def test_get_registry_never_suggests_broken_clients(self):
        result = json.loads(self.doctor.get_registry())
        slim = result["registry"]["youtube_android_blocked"]
        for hotfix in slim["hotfix"]:
            self.assertNotIn(hotfix, ("android,web", "web", "ios"))


if __name__ == "__main__":
    unittest.main()
