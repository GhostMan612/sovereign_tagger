# ============================================================
# As Above, So Below. As Within, So Without.
# The Future Dictates the Past and the Past is Always Present.
# ============================================================
"""Seal follow-up tests for the yt-dlp bridge (stdlib only).

Covers the Seal REA pass-2 copy (track1-seal.md §4.2/§4.3/§4.4):
declarative format sorters, download-archive dedup with whole-line
matching, and SponsorBlock graceful degradation. All tests run offline
with a stubbed ``yt_dlp`` module.

Deliberate divergences from Seal, per the pass-2 pitfalls:
- archive matching is whole-line, not substring (Seal's ``contains``
  false-positives when one id is a prefix of another);
- the SponsorBlock swallow string is verified against live yt-dlp
  (``postprocessor/common.py`` ``_download_json``), not copied on trust;
- the sorter is built in the bridge and is opt-in — no behaviour
  changes when the caller passes no sorter/archive/sponsorblock keys.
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
        return _load_module("sovereign_yt_bridge_seal_test", PY_DIR / "bridge.py")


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


SPONSORBLOCK_MESSAGE = (
    "ERROR: Unable to communicate with SponsorBlock API: "
    "<urlopen error [Errno -3] Temporary failure in name resolution>"
)


class FormatSorterTests(unittest.TestCase):
    def setUp(self):
        self.bridge = _load_bridge()

    def test_no_options_means_no_sorter(self):
        self.assertEqual(self.bridge.build_format_sort({}), [])

    def test_unknown_preset_means_no_sorter(self):
        self.assertEqual(
            self.bridge.build_format_sort({"formatPreset": "ultrawide"}), [])

    def test_compatibility_preset_prefers_h264(self):
        self.assertEqual(
            self.bridge.build_format_sort({"formatPreset": "compatibility"}),
            ["proto", "vcodec:h264", "ext"])

    def test_compatibility_preset_appends_resolution_cap(self):
        self.assertEqual(
            self.bridge.build_format_sort(
                {"formatPreset": "compatibility", "maxResolution": 720}),
            ["proto", "vcodec:h264", "ext", "res:720"])

    def test_quality_preset_is_resolution_first_vp9(self):
        self.assertEqual(
            self.bridge.build_format_sort(
                {"formatPreset": "quality", "maxResolution": 1080}),
            ["res:1080", "vcodec:vp9.2"])

    def test_quality_preset_uses_av1_when_hardware_decode_reported(self):
        self.assertEqual(
            self.bridge.build_format_sort(
                {"formatPreset": "quality", "maxResolution": 1080,
                 "av1Hardware": True}),
            ["res:1080", "vcodec:av01"])

    def test_quality_preset_without_cap_omits_res(self):
        self.assertEqual(
            self.bridge.build_format_sort({"formatPreset": "quality"}),
            ["vcodec:vp9.2"])

    def test_invalid_max_resolution_is_ignored(self):
        self.assertEqual(
            self.bridge.build_format_sort(
                {"formatPreset": "quality", "maxResolution": 99999}),
            ["vcodec:vp9.2"])
        self.assertEqual(
            self.bridge.build_format_sort(
                {"formatPreset": "quality", "maxResolution": "not-a-number"}),
            ["vcodec:vp9.2"])

    def test_freeform_sorter_wins_over_preset(self):
        self.assertEqual(
            self.bridge.build_format_sort(
                {"formatPreset": "compatibility",
                 "formatSorter": "res,ext:mp4:m4a"}),
            ["res", "ext:mp4:m4a"])

    def test_freeform_sorter_is_split_and_trimmed(self):
        self.assertEqual(
            self.bridge.build_format_sort(
                {"formatSorter": " res , vcodec:h264 , "}),
            ["res", "vcodec:h264"])


class FormatSortOptTests(unittest.TestCase):
    def setUp(self):
        self.bridge = _load_bridge()
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        FakeYoutubeDL.captured_opts = []
        FakeYoutubeDL.extract_calls = 0
        FakeYoutubeDL.canned_error = None
        FakeYoutubeDL.canned_info = {"id": "tax123", "title": "Sorter Track"}

    def _download(self, options):
        with patch.object(_YTDLP_STUB, "YoutubeDL", FakeYoutubeDL, create=True):
            return json.loads(self.bridge.download(
                "https://www.youtube.com/watch?v=tax123",
                json.dumps(options),
                "job-sort",
                self.tmp.name,
                FakeProgressCallback(),
            ))

    def test_sorter_reaches_ytdlp_as_a_list(self):
        result = self._download(
            {"formatId": "best", "formatPreset": "compatibility"})
        self.assertEqual(result["status"], "success")
        self.assertEqual(
            FakeYoutubeDL.captured_opts[-1]["format_sort"],
            ["proto", "vcodec:h264", "ext"])
        self.assertIsInstance(
            FakeYoutubeDL.captured_opts[-1]["format_sort"], list)

    def test_no_preset_means_no_format_sort_key(self):
        result = self._download({"formatId": "best"})
        self.assertEqual(result["status"], "success")
        self.assertNotIn("format_sort", FakeYoutubeDL.captured_opts[-1])


class ArchiveTests(unittest.TestCase):
    def setUp(self):
        self.bridge = _load_bridge()
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.archive = Path(self.tmp.name) / "archive.txt"
        self.archive.write_text(
            "Youtube abc123\nYoutube xyz\nSoundcloud abc123\n", encoding="utf-8")

    def test_exact_line_matches(self):
        self.assertTrue(
            self.bridge.is_archived(str(self.archive), "Youtube", "abc123"))

    def test_prefix_id_does_not_match(self):
        # Seal's substring match would false-positive here: "Youtube abc"
        # is a prefix of the stored "Youtube abc123" line.
        self.assertFalse(
            self.bridge.is_archived(str(self.archive), "Youtube", "abc"))

    def test_other_extractor_same_id_does_not_match(self):
        self.assertFalse(
            self.bridge.is_archived(str(self.archive), "Vimeo", "abc123"))

    def test_missing_archive_file_is_not_archived(self):
        self.assertFalse(
            self.bridge.is_archived(
                str(Path(self.tmp.name) / "nope.txt"), "Youtube", "abc123"))

    def test_missing_extractor_or_id_is_not_archived(self):
        self.assertFalse(
            self.bridge.is_archived(str(self.archive), "", "abc123"))
        self.assertFalse(
            self.bridge.is_archived(str(self.archive), "Youtube", ""))


class ArchivePrecheckTests(unittest.TestCase):
    def setUp(self):
        self.bridge = _load_bridge()
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.archive = Path(self.tmp.name) / "archive.txt"
        self.archive.write_text("Youtube tax123\n", encoding="utf-8")
        FakeYoutubeDL.captured_opts = []
        FakeYoutubeDL.extract_calls = 0
        FakeYoutubeDL.canned_error = None
        FakeYoutubeDL.canned_info = {
            "id": "tax123", "title": "Archive Track",
            "extractor_key": "Youtube",
        }

    def _download(self, options):
        with patch.object(_YTDLP_STUB, "YoutubeDL", FakeYoutubeDL, create=True):
            return json.loads(self.bridge.download(
                "https://www.youtube.com/watch?v=tax123",
                json.dumps(options),
                "job-arch",
                self.tmp.name,
                FakeProgressCallback(),
            ))

    def test_archived_video_fails_fast_with_typed_error(self):
        result = self._download(
            {"formatId": "best", "downloadArchive": str(self.archive)})
        self.assertEqual(result["status"], "error")
        self.assertEqual(result["error_code"], "already_downloaded")
        self.assertIn("archive", result["remedy"])
        self.assertFalse(result["retryable"])
        self.assertEqual(result["jobId"], "job-arch")
        # Only the light probe ran; the download itself never started.
        self.assertEqual(FakeYoutubeDL.extract_calls, 1)

    def test_unarchived_video_downloads_and_wires_download_archive(self):
        FakeYoutubeDL.canned_info = {
            "id": "other9", "title": "Fresh Track",
            "extractor_key": "Youtube",
        }
        result = self._download(
            {"formatId": "best", "downloadArchive": str(self.archive)})
        self.assertEqual(result["status"], "success")
        self.assertEqual(FakeYoutubeDL.extract_calls, 2)
        self.assertEqual(
            FakeYoutubeDL.captured_opts[-1]["download_archive"],
            str(self.archive))

    def test_playlist_skips_the_precheck(self):
        result = self._download(
            {"formatId": "best", "playlist": True,
             "downloadArchive": str(self.archive)})
        self.assertEqual(result["status"], "success")
        # No probe: only the download call ran.
        self.assertEqual(FakeYoutubeDL.extract_calls, 1)

    def test_probe_returning_entries_skips_the_precheck(self):
        FakeYoutubeDL.canned_info = {
            "_type": "playlist", "title": "List",
            "entries": [{"id": "tax123", "title": "Archive Track"}],
        }
        result = self._download(
            {"formatId": "best", "downloadArchive": str(self.archive)})
        self.assertEqual(result["status"], "success")
        self.assertEqual(FakeYoutubeDL.extract_calls, 2)

    def test_no_archive_option_means_no_probe(self):
        result = self._download({"formatId": "best"})
        self.assertEqual(result["status"], "success")
        self.assertEqual(FakeYoutubeDL.extract_calls, 1)
        self.assertNotIn("download_archive", FakeYoutubeDL.captured_opts[-1])


class SponsorBlockSwallowTests(unittest.TestCase):
    def setUp(self):
        self.bridge = _load_bridge()
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        FakeYoutubeDL.captured_opts = []
        FakeYoutubeDL.extract_calls = 0
        FakeYoutubeDL.canned_error = Exception(SPONSORBLOCK_MESSAGE)
        FakeYoutubeDL.canned_info = {"id": "tax123", "title": "SB Track"}

    def _download(self, options):
        with patch.object(_YTDLP_STUB, "YoutubeDL", FakeYoutubeDL, create=True):
            return json.loads(self.bridge.download(
                "https://www.youtube.com/watch?v=tax123",
                json.dumps(options),
                "job-sb",
                self.tmp.name,
                FakeProgressCallback(),
            ))

    def _plant(self, name):
        path = Path(self.tmp.name) / name
        path.write_bytes(b"fake media")
        return str(path)

    def test_api_failure_with_file_keeps_the_download(self):
        kept = self._plant("job-sb_0_tax123.mp4")
        result = self._download(
            {"formatId": "best", "sponsorblock": "remove"})
        self.assertEqual(result["status"], "success")
        self.assertEqual(result["filePath"], kept)
        self.assertFalse(result["isSplit"])
        self.assertFalse(result["isPlaylist"])
        self.assertIn("SponsorBlock", result["notes"][0])

    def test_api_failure_without_file_is_still_an_error(self):
        result = self._download(
            {"formatId": "best", "sponsorblock": "remove"})
        self.assertEqual(result["status"], "error")
        self.assertEqual(result["error_code"], "extraction_failed")

    def test_sponsorblock_off_is_not_swallowed(self):
        self._plant("job-sb_0_tax123.mp4")
        result = self._download({"formatId": "best", "sponsorblock": "off"})
        self.assertEqual(result["status"], "error")

    def test_split_file_is_not_swallowed(self):
        self._plant("job-sb_v.mp4")
        result = self._download(
            {"formatId": "best", "sponsorblock": "remove"})
        self.assertEqual(result["status"], "error")

    def test_playlist_is_not_swallowed(self):
        self._plant("job-sb_0_tax123.mp4")
        result = self._download(
            {"formatId": "best", "playlist": True, "sponsorblock": "remove"})
        self.assertEqual(result["status"], "error")

    def test_other_failures_are_not_swallowed(self):
        self._plant("job-sb_0_tax123.mp4")
        FakeYoutubeDL.canned_error = Exception("ERROR: network unreachable")
        result = self._download(
            {"formatId": "best", "sponsorblock": "remove"})
        self.assertEqual(result["status"], "error")
        self.assertEqual(result["error_code"], "extraction_failed")


if __name__ == "__main__":
    unittest.main()
