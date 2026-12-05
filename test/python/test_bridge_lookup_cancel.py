# ============================================================
# As Above, So Below. As Within, So Without.
# The Future Dictates the Past and the Past is Always Present.
# ============================================================
"""Bridge-layer cancel tests for search and formats lookup (stdlib only).

Covers the Dec 2026 audit M4 fix: ``search_media`` and
``get_available_formats`` register a jobId in ``active_jobs`` and honor
``bridge.cancel(job_id)`` the same way downloads already do. The blocking
``extract_info`` call runs on a daemon worker thread, so a canceled lookup
returns ``{"status": "canceled"}`` promptly instead of waiting for the
extraction to finish. All tests run offline with a stubbed ``yt_dlp``
module. Each cancel test fails on the pre-fix code (no jobId is tracked,
so cancel has nothing to stop).
"""

import importlib.util
import json
from pathlib import Path
import sys
import threading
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
        return _load_module("sovereign_yt_bridge_cancel_test", PY_DIR / "bridge.py")


class CannedYoutubeDL:
    canned_info = {}

    def __init__(self, opts):
        self.opts = opts

    def __enter__(self):
        return self

    def __exit__(self, *exc):
        return False

    def extract_info(self, url, download=False):
        type(self).seen_jobs.append(dict(type(self).bridge.active_jobs))
        return dict(type(self).canned_info)

    def prepare_filename(self, info):
        return "/tmp/fake_out.bin"


class BlockingYoutubeDL:
    entered = threading.Event()
    release = threading.Event()

    def __init__(self, opts):
        self.opts = opts

    def __enter__(self):
        return self

    def __exit__(self, *exc):
        return False

    def extract_info(self, url, download=False):
        type(self).entered.set()
        type(self).release.wait(timeout=30)
        return {"entries": []}

    def prepare_filename(self, info):
        return "/tmp/fake_out.bin"


class LookupCancelTests(unittest.TestCase):
    def setUp(self):
        self.bridge = _load_bridge()
        CannedYoutubeDL.canned_info = {}
        CannedYoutubeDL.seen_jobs = []
        CannedYoutubeDL.bridge = self.bridge
        BlockingYoutubeDL.entered.clear()
        BlockingYoutubeDL.release.clear()

    def tearDown(self):
        BlockingYoutubeDL.release.set()

    def _run_blocked(self, target, job_id):
        outcome = {}
        worker = threading.Thread(
            target=lambda: outcome.__setitem__("result", target(job_id)),
            daemon=True,
        )
        worker.start()
        self.assertTrue(
            BlockingYoutubeDL.entered.wait(timeout=5),
            "lookup never reached extract_info",
        )
        self.assertIn(job_id, self.bridge.active_jobs)
        cancel = json.loads(self.bridge.cancel(job_id))
        self.assertEqual(cancel["status"], "success")
        worker.join(timeout=5)
        self.assertFalse(worker.is_alive(), "canceled lookup did not return promptly")
        self.assertNotIn(job_id, self.bridge.active_jobs)
        return json.loads(outcome["result"])

    def test_search_registers_job_and_clears_it_on_success(self):
        CannedYoutubeDL.canned_info = {"entries": [
            {"id": "s1", "title": "Found Track", "uploader": "X",
             "duration": 200, "url": "https://example.com/s1",
             "thumbnails": []},
        ]}
        with patch.object(_YTDLP_STUB, "YoutubeDL", CannedYoutubeDL, create=True):
            result = json.loads(self.bridge.search_media("found", "youtube", 15, job_id="job-search-1"))
        self.assertEqual(result["status"], "success")
        self.assertEqual([r["title"] for r in result["results"]], ["Found Track"])
        self.assertEqual(CannedYoutubeDL.seen_jobs, [{"job-search-1": True}])
        self.assertNotIn("job-search-1", self.bridge.active_jobs)

    def test_search_cancel_returns_canceled_promptly(self):
        with patch.object(_YTDLP_STUB, "YoutubeDL", BlockingYoutubeDL, create=True):
            result = self._run_blocked(
                lambda job_id: self.bridge.search_media("slow", "youtube", 15, job_id=job_id),
                "job-search-cancel",
            )
        self.assertEqual(result["status"], "canceled")
        self.assertEqual(result["jobId"], "job-search-cancel")
        self.assertNotIn("results", result)

    def test_formats_registers_job_and_clears_it_on_success(self):
        CannedYoutubeDL.canned_info = {
            "title": "Format Track",
            "id": "f1",
            "formats": [
                {"format_id": "140", "ext": "m4a", "resolution": None,
                 "filesize": 3500000, "filesize_approx": None,
                 "vcodec": "none", "acodec": "mp4a.40.2",
                 "abr": 128, "vbr": None, "format_note": ""},
            ],
        }
        with patch.object(_YTDLP_STUB, "YoutubeDL", CannedYoutubeDL, create=True):
            result = json.loads(self.bridge.get_available_formats(
                "https://www.youtube.com/watch?v=f1", job_id="job-formats-1"))
        self.assertEqual(result["status"], "success")
        self.assertEqual([f["format_id"] for f in result["formats"]], ["140"])
        self.assertEqual(CannedYoutubeDL.seen_jobs, [{"job-formats-1": True}])
        self.assertNotIn("job-formats-1", self.bridge.active_jobs)

    def test_formats_cancel_returns_canceled_promptly(self):
        with patch.object(_YTDLP_STUB, "YoutubeDL", BlockingYoutubeDL, create=True):
            result = self._run_blocked(
                lambda job_id: self.bridge.get_available_formats(
                    "https://www.youtube.com/watch?v=slow", job_id=job_id),
                "job-formats-cancel",
            )
        self.assertEqual(result["status"], "canceled")
        self.assertEqual(result["jobId"], "job-formats-cancel")
        self.assertNotIn("formats", result)

    def test_cancel_unknown_job_reports_no_active_job(self):
        result = json.loads(self.bridge.cancel("no-such-job"))
        self.assertEqual(result["status"], "error")
        self.assertEqual(result["jobId"], "no-such-job")

    def test_lookup_without_job_id_still_registers_a_generated_id(self):
        CannedYoutubeDL.canned_info = {"entries": []}
        with patch.object(_YTDLP_STUB, "YoutubeDL", CannedYoutubeDL, create=True):
            result = json.loads(self.bridge.search_media("found", "youtube", 15))
        self.assertEqual(result["status"], "success")
        self.assertEqual(len(CannedYoutubeDL.seen_jobs), 1)
        self.assertEqual(len(CannedYoutubeDL.seen_jobs[0]), 1)
        self.assertEqual(list(CannedYoutubeDL.seen_jobs[0].values()), [True])
        self.assertEqual(self.bridge.active_jobs, {})


if __name__ == "__main__":
    unittest.main()
