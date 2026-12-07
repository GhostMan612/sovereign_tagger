# ============================================================
# As Above, So Below. As Within, So Without.
# The Future Dictates the Past and the Past is Always Present.
# ============================================================
"""Typed bot-wall error taxonomy tests for the yt-dlp bridge (stdlib only).

Covers the NewPipe REA-C3 copy (track9-newpipe.md findings 3-4, 8): generic
yt-dlp failure strings become typed errors (bot-wall / age-restricted /
unavailable / parse-failed / rate-limited), each with its own user-facing
remedy. The bot-wall remedy is cookie import, never a retry loop, and HTTP
429 maps to rate-limited, never to a challenge (NewPipe mislabels every 429
as CAPTCHA; Tagger must not copy that). Also guards the two cache rules:
stream info is never cached or persisted — every call re-resolves.

All tests run offline with a stubbed ``yt_dlp`` module.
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
        return _load_module("sovereign_yt_bridge_taxonomy_test", PY_DIR / "bridge.py")


class ExtractorError(Exception):
    """Stands in for yt_dlp.utils.ExtractorError (the classifier checks the
    exception class name, so the stand-in must carry that name)."""


class FakeYoutubeDL:
    captured_opts = []
    canned_info = {}
    canned_error = None
    extract_calls = 0

    def __init__(self, opts):
        self.opts = opts
        type(self).captured_opts.append(opts)

    def __enter__(self):
        return self

    def __exit__(self, *exc):
        return False

    def extract_info(self, url, download=False):
        type(self).extract_calls += 1
        if type(self).canned_error is not None:
            raise type(self).canned_error
        return type(self).canned_info

    def prepare_filename(self, info):
        return "/tmp/fake_out.bin"


class FakeProgressCallback:
    def __init__(self):
        self.payloads = []

    def invoke(self, payload):
        self.payloads.append(json.loads(payload))


BOT_WALL_MESSAGE = (
    "ERROR: [youtube] XM6U05Py0VY: Sign in to confirm you\u2019re not a bot. "
    "Use --cookies-from-browser or --cookies for the authentication."
)
AGE_MESSAGE = "ERROR: [youtube] abc123: Sign in to confirm your age"
UNAVAILABLE_MESSAGE = "ERROR: [youtube] abc123: Private video. Sign in if you've been granted access to this video"
PARSE_MESSAGE = "ERROR: [youtube] abc123: Unable to extract title; please report this issue"
RATE_LIMIT_MESSAGE = "ERROR: Unable to download webpage: HTTP Error 429: Too Many Requests"


class ClassifierTests(unittest.TestCase):
    def setUp(self):
        self.bridge = _load_bridge()

    def _classify(self, message):
        return self.bridge._classify_extraction_error(Exception(message))

    def test_bot_wall_trigger(self):
        err = self._classify(BOT_WALL_MESSAGE)
        self.assertIsInstance(err, self.bridge.BotWallError)
        self.assertEqual(err.code, "bot_wall")

    def test_age_restricted_trigger(self):
        err = self._classify(AGE_MESSAGE)
        self.assertIsInstance(err, self.bridge.AgeRestrictedError)
        self.assertEqual(err.code, "age_restricted")

    def test_unavailable_trigger(self):
        err = self._classify(UNAVAILABLE_MESSAGE)
        self.assertIsInstance(err, self.bridge.UnavailableError)
        self.assertEqual(err.code, "unavailable")
        err2 = self._classify("ERROR: Video unavailable")
        self.assertEqual(err2.code, "unavailable")

    def test_parse_failed_trigger(self):
        err = self._classify(PARSE_MESSAGE)
        self.assertIsInstance(err, self.bridge.ParseError)
        self.assertEqual(err.code, "parse_failed")

    def test_extractor_error_class_maps_to_parse_failed(self):
        err = self.bridge._classify_extraction_error(
            ExtractorError("something unreadable"))
        self.assertIsInstance(err, self.bridge.ParseError)
        self.assertEqual(err.code, "parse_failed")

    def test_rate_limited_trigger(self):
        err = self._classify(RATE_LIMIT_MESSAGE)
        self.assertIsInstance(err, self.bridge.RateLimitedError)
        self.assertEqual(err.code, "rate_limited")
        self.assertTrue(err.retryable)

    def test_429_is_rate_limited_not_challenge(self):
        # NewPipe mislabels every 429 as CAPTCHA; Tagger must not.
        err = self._classify("HTTP Error 429: Too Many Requests (captcha page?)")
        self.assertEqual(err.code, "rate_limited")
        self.assertNotIn("bot", err.remedy.lower())
        self.assertNotIn("captcha", err.remedy.lower())

    def test_bot_wall_remedy_is_cookie_import_not_retry(self):
        err = self._classify(BOT_WALL_MESSAGE)
        self.assertIn("cookies.txt", err.remedy)
        self.assertFalse(err.retryable)
        self.assertIn("do not retry", err.remedy.lower())

    def test_age_checked_before_bot_wall(self):
        # "Sign in to confirm your age" must not fall through to bot-wall.
        err = self._classify("Sign in to confirm your age")
        self.assertEqual(err.code, "age_restricted")

    def test_unknown_failure_falls_back_to_generic_typed_error(self):
        err = self._classify("weird opaque failure")
        self.assertIsInstance(err, self.bridge.ExtractionError)
        self.assertEqual(err.code, "extraction_failed")
        payload = err.payload()
        self.assertEqual(payload["status"], "error")
        self.assertEqual(payload["message"], "weird opaque failure")
        self.assertIn("remedy", payload)
        self.assertIn("retryable", payload)

    def test_already_typed_error_passes_through(self):
        original = self.bridge.BotWallError("wall")
        self.assertIs(self.bridge._classify_extraction_error(original), original)


class FormatsTaxonomyTests(unittest.TestCase):
    def setUp(self):
        self.bridge = _load_bridge()
        FakeYoutubeDL.captured_opts = []
        FakeYoutubeDL.extract_calls = 0
        FakeYoutubeDL.canned_error = None
        FakeYoutubeDL.canned_info = {
            "title": "Taxonomy Track",
            "id": "tax123",
            "formats": [],
        }

    def _fetch(self):
        with patch.object(_YTDLP_STUB, "YoutubeDL", FakeYoutubeDL, create=True):
            return json.loads(self.bridge.get_available_formats(
                "https://www.youtube.com/watch?v=tax123"))

    def _fetch_error(self, message):
        FakeYoutubeDL.canned_error = Exception(message)
        return self._fetch()

    def test_bot_wall_payload(self):
        result = self._fetch_error(BOT_WALL_MESSAGE)
        self.assertEqual(result["status"], "error")
        self.assertEqual(result["error_code"], "bot_wall")
        self.assertIn("cookies.txt", result["remedy"])
        self.assertFalse(result["retryable"])
        self.assertEqual(result["message"], BOT_WALL_MESSAGE)

    def test_age_restricted_payload(self):
        result = self._fetch_error(AGE_MESSAGE)
        self.assertEqual(result["error_code"], "age_restricted")
        self.assertFalse(result["retryable"])

    def test_unavailable_payload(self):
        result = self._fetch_error(UNAVAILABLE_MESSAGE)
        self.assertEqual(result["error_code"], "unavailable")
        self.assertFalse(result["retryable"])

    def test_parse_failed_payload(self):
        result = self._fetch_error(PARSE_MESSAGE)
        self.assertEqual(result["error_code"], "parse_failed")

    def test_rate_limited_payload(self):
        result = self._fetch_error(RATE_LIMIT_MESSAGE)
        self.assertEqual(result["error_code"], "rate_limited")
        self.assertTrue(result["retryable"])

    def test_non_dict_info_is_parse_failed_naming_info(self):
        class RawYoutubeDL(FakeYoutubeDL):
            def extract_info(self, url, download=False):
                type(self).extract_calls += 1
                return "not-a-dict"

        with patch.object(_YTDLP_STUB, "YoutubeDL", RawYoutubeDL, create=True):
            result = json.loads(self.bridge.get_available_formats(
                "https://www.youtube.com/watch?v=tax123"))
        self.assertEqual(result["error_code"], "parse_failed")
        self.assertIn("Could not get info", result["message"])

    def test_wrongly_typed_entries_is_parse_failed_naming_entries(self):
        FakeYoutubeDL.canned_info = {
            "_type": "playlist",
            "title": "Bad Playlist",
            "entries": "not-a-list",
        }
        result = self._fetch()
        self.assertEqual(result["error_code"], "parse_failed")
        self.assertIn("Could not get entries", result["message"])

    def test_stream_info_is_never_cached(self):
        # Two identical calls must each re-resolve: no extraction cache.
        self._fetch()
        self._fetch()
        self.assertEqual(FakeYoutubeDL.extract_calls, 2)

    def test_no_stream_url_is_persisted_in_module_state(self):
        stream_url = "https://rr1---sn-xyz.googlevideo.com/videoplayback?expire=9999"
        FakeYoutubeDL.canned_info = {
            "title": "Taxonomy Track",
            "id": "tax123",
            "formats": [{
                "format_id": "140", "ext": "m4a", "resolution": None,
                "filesize": 3500000, "filesize_approx": None,
                "vcodec": "none", "acodec": "mp4a.40.2",
                "abr": 128, "vbr": None, "format_note": "",
                "url": stream_url,
            }],
        }
        result = self._fetch()
        self.assertEqual(result["status"], "success")
        for name, value in vars(self.bridge).items():
            if isinstance(value, dict):
                self.assertNotIn(stream_url, value.values(),
                                 "stream URL persisted in bridge.%s" % name)
            if isinstance(value, (list, tuple, set)):
                self.assertNotIn(stream_url, value,
                                 "stream URL persisted in bridge.%s" % name)


class SearchTaxonomyTests(unittest.TestCase):
    def setUp(self):
        self.bridge = _load_bridge()
        FakeYoutubeDL.canned_error = None
        FakeYoutubeDL.canned_info = {"entries": []}

    def test_search_bot_wall_is_typed(self):
        FakeYoutubeDL.canned_error = Exception(BOT_WALL_MESSAGE)
        with patch.object(_YTDLP_STUB, "YoutubeDL", FakeYoutubeDL, create=True):
            result = json.loads(self.bridge.search_media("tax", "youtube", 15))
        self.assertEqual(result["error_code"], "bot_wall")
        self.assertFalse(result["retryable"])

    def test_search_rate_limit_is_typed(self):
        FakeYoutubeDL.canned_error = Exception(RATE_LIMIT_MESSAGE)
        with patch.object(_YTDLP_STUB, "YoutubeDL", FakeYoutubeDL, create=True):
            result = json.loads(self.bridge.search_media("tax", "youtube", 15))
        self.assertEqual(result["error_code"], "rate_limited")
        self.assertTrue(result["retryable"])


class DownloadTaxonomyTests(unittest.TestCase):
    def setUp(self):
        self.bridge = _load_bridge()
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        FakeYoutubeDL.canned_error = None
        FakeYoutubeDL.canned_info = {"id": "tax123", "title": "Taxonomy Track"}

    def test_download_bot_wall_is_typed(self):
        FakeYoutubeDL.canned_error = Exception(BOT_WALL_MESSAGE)
        callback = FakeProgressCallback()
        with patch.object(_YTDLP_STUB, "YoutubeDL", FakeYoutubeDL, create=True):
            result = json.loads(self.bridge.download(
                "https://www.youtube.com/watch?v=tax123",
                json.dumps({"formatId": "bestaudio"}),
                "job-tax",
                self.tmp.name,
                callback,
            ))
        self.assertEqual(result["status"], "error")
        self.assertEqual(result["error_code"], "bot_wall")
        self.assertEqual(result["jobId"], "job-tax")
        self.assertIn("cookies.txt", result["remedy"])
        self.assertFalse(result["retryable"])

    def test_download_rate_limit_is_typed(self):
        FakeYoutubeDL.canned_error = Exception(RATE_LIMIT_MESSAGE)
        callback = FakeProgressCallback()
        with patch.object(_YTDLP_STUB, "YoutubeDL", FakeYoutubeDL, create=True):
            result = json.loads(self.bridge.download(
                "https://www.youtube.com/watch?v=tax123",
                json.dumps({"formatId": "bestaudio"}),
                "job-tax",
                self.tmp.name,
                callback,
            ))
        self.assertEqual(result["error_code"], "rate_limited")
        self.assertTrue(result["retryable"])


if __name__ == "__main__":
    unittest.main()
