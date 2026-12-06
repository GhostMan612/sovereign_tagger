# ============================================================
# As Above, So Below. As Within, So Without.
# The Future Dictates the Past and the Past is Always Present.
# ============================================================
"""Input boundary matrix for bridge entry points (audit-3 Q8, audit-4 T5-Q8R).

Covers ``search_media`` / ``get_available_formats`` / ``identify_url``
at the edges the suite never exercised: ``limit`` 0 / -1 / huge,
empty and Unicode queries, non-URL input, and non-integer ``limit``.
``search_media`` clamps ``limit`` to 1-50 in ``bridge.py``
(``_clamp_search_limit``): below 1 clamps up to 1, above 50 clamps
down to 50, a non-integer ``limit`` coerces via ``int()`` when possible
and otherwise falls back to the default 15. The clamp applies to the
search target (``ytsearch{limit}:`` / ``scsearch{limit}:``) and to the
result slice, so no unclamped ``limit`` ever reaches a search target.

Grounding (5 Dec 2026, yt-dlp 2026.11.23, probed live from this VM):
``ytsearch0:``, ``ytsearch-1:`` and ``ytsearch15:`` (empty query) all
fail before any network request — no extractor matches the target, so
``extract_info`` raises and the bridge returns a clean ``error`` JSON.
With the clamp landed, ``limit`` 0 / -1 no longer produce those
targets at all (they become ``ytsearch1:``), so the tests assert the
clamped success instead. A Unicode query (``ytsearch15: Björk —
Gling-Gló``) succeeds live with 3 entries, so it is asserted as
success here, not as an error. A non-URL passed to
``get_available_formats`` raises ``DownloadError`` (``[generic]
'not-a-url' is not a valid URL``) and likewise becomes a clean
``error`` JSON. The stub ``YoutubeDL`` below models exactly that
contract: it accepts only search targets matching yt-dlp's own
``SearchInfoExtractor._VALID_URL`` shape
(``(ytsearch|scsearch)([1-9][0-9]*|all)?:<non-empty query>``) and
raises for anything else, so the tests exercise the bridge's handling
of extractor failure rather than the stub's imagination.

Huge ``limit`` is the one case NOT live-probed: a live fetch would
attempt a billion-result search. Its acceptance is grounded in the
extractor source instead — the count prefix matches ``[1-9][0-9]*``
and ``YoutubeSearchIE`` leaves ``_MAX_RESULTS`` at infinity, so real
yt-dlp accepts the target and starts searching. The clamp makes the
live risk moot: the target the bridge actually builds is
``ytsearch50:``, and the test asserts exactly that.

All tests run offline with a stubbed ``yt_dlp`` module.
"""

import importlib.util
import json
from pathlib import Path
import re
import sys
import types
import unittest
from unittest.mock import patch

PY_DIR = Path(__file__).resolve().parents[2] / "android/app/src/main/python/sovereign_yt"

_SEARCH_RE = re.compile(r"^(?:ytsearch|scsearch)(?:[1-9][0-9]*|all)?:[\s\S]+$")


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
        return _load_module("sovereign_yt_bridge_boundary_test", PY_DIR / "bridge.py")


class ContractYoutubeDL:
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
        if _SEARCH_RE.match(url):
            return dict(type(self).canned_info)
        if url.startswith("http"):
            return dict(type(self).canned_info)
        raise RuntimeError("Unsupported url scheme: %r (urllib)" % url.split(":")[0])

    def prepare_filename(self, info):
        return "/tmp/fake_out.bin"


class BoundaryTests(unittest.TestCase):
    def setUp(self):
        self.bridge = _load_bridge()
        ContractYoutubeDL.canned_info = {"entries": [
            {"id": "s1", "title": "Found Track", "uploader": "X",
             "duration": 200, "url": "https://example.com/s1",
             "thumbnails": []},
        ]}
        ContractYoutubeDL.seen_targets = []

    def _search(self, query, source="youtube", limit=15):
        with patch.object(_YTDLP_STUB, "YoutubeDL", ContractYoutubeDL, create=True):
            return json.loads(self.bridge.search_media(query, source, limit))

    def _formats(self, url):
        with patch.object(_YTDLP_STUB, "YoutubeDL", ContractYoutubeDL, create=True):
            return json.loads(self.bridge.get_available_formats(url))

    def _identify(self, url):
        with patch.dict(sys.modules, {
            "yt_dlp": _YTDLP_STUB,
            "yt_dlp.version": _YTDLP_STUB.version,
            "yt_dlp.extractor": _YTDLP_STUB.extractor,
        }):
            return json.loads(self.bridge.identify_url(url))

    def _assert_clean_error(self, result):
        self.assertEqual(result["status"], "error")
        self.assertIsInstance(result["message"], str)
        self.assertTrue(result["message"])
        self.assertNotIn("results", result)
        self.assertNotIn("formats", result)

    def test_limit_zero_search_clamps_to_one(self):
        result = self._search("found", limit=0)
        self.assertEqual(ContractYoutubeDL.seen_targets, ["ytsearch1:found"])
        self.assertEqual(result["status"], "success")
        self.assertEqual(len(result["results"]), 1)

    def test_limit_negative_one_search_clamps_to_one(self):
        result = self._search("found", limit=-1)
        self.assertEqual(ContractYoutubeDL.seen_targets, ["ytsearch1:found"])
        self.assertEqual(result["status"], "success")
        self.assertEqual(len(result["results"]), 1)

    def test_empty_query_search_returns_clean_error_json(self):
        self._assert_clean_error(self._search("", limit=15))
        self.assertEqual(ContractYoutubeDL.seen_targets, ["ytsearch15:"])

    def test_limit_huge_search_clamps_to_fifty(self):
        result = self._search("found", limit=1000000000)
        self.assertEqual(ContractYoutubeDL.seen_targets, ["ytsearch50:found"])
        self.assertEqual(result["status"], "success")
        self.assertEqual(len(result["results"]), 1)

    def test_limit_huge_soundcloud_search_clamps_to_fifty(self):
        result = self._search("found", source="soundcloud", limit=1000000000)
        self.assertEqual(ContractYoutubeDL.seen_targets, ["scsearch50:found"])
        self.assertEqual(result["status"], "success")
        self.assertEqual(len(result["results"]), 1)

    def test_limit_zero_soundcloud_search_clamps_to_one(self):
        result = self._search("found", source="soundcloud", limit=0)
        self.assertEqual(ContractYoutubeDL.seen_targets, ["scsearch1:found"])
        self.assertEqual(result["status"], "success")
        self.assertEqual(len(result["results"]), 1)

    def test_unicode_query_search_returns_success(self):
        result = self._search("Björk — Gling-Gló 🎵", limit=15)
        self.assertEqual(
            ContractYoutubeDL.seen_targets,
            ["ytsearch15:Björk — Gling-Gló 🎵"],
        )
        self.assertEqual(result["status"], "success")
        self.assertEqual([r["title"] for r in result["results"]], ["Found Track"])

    def test_limit_string_search_coerces_to_int(self):
        result = self._search("found", limit="15")
        self.assertEqual(ContractYoutubeDL.seen_targets, ["ytsearch15:found"])
        self.assertEqual(result["status"], "success")
        self.assertEqual(len(result["results"]), 1)

    def test_limit_none_search_uses_default_fifteen(self):
        result = self._search("found", limit=None)
        self.assertEqual(ContractYoutubeDL.seen_targets, ["ytsearch15:found"])
        self.assertEqual(result["status"], "success")
        self.assertEqual(len(result["results"]), 1)

    def test_non_url_formats_returns_clean_error_json(self):
        ContractYoutubeDL.canned_info = {}
        self._assert_clean_error(self._formats("not-a-url"))

    def test_empty_string_formats_returns_clean_error_json(self):
        self._assert_clean_error(self._formats(""))

    def test_identify_url_empty_string_reports_not_a_url(self):
        result = self._identify("")
        self.assertEqual(result["status"], "success")
        self.assertEqual(result["site"], "UNKNOWN")
        self.assertEqual(result["extractor"], "")
        self.assertFalse(result["is_url"])

    def test_identify_url_plain_text_reports_not_a_url(self):
        result = self._identify("not-a-url")
        self.assertEqual(result["status"], "success")
        self.assertEqual(result["site"], "UNKNOWN")
        self.assertFalse(result["is_url"])

    def test_identify_url_none_reports_not_a_url(self):
        result = self._identify(None)
        self.assertEqual(result["status"], "success")
        self.assertEqual(result["site"], "UNKNOWN")
        self.assertFalse(result["is_url"])

    def test_identify_url_http_url_with_no_matching_extractor_reports_unknown_url(self):
        result = self._identify("https://www.youtube.com/watch?v=DTi8wZ1a1TA")
        self.assertEqual(result["status"], "success")
        self.assertEqual(result["site"], "UNKNOWN")
        self.assertTrue(result["is_url"])


if __name__ == "__main__":
    unittest.main()
