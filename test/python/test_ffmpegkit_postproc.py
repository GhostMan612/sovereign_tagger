import ctypes
import importlib.util
import pathlib
import sys
import types
import unittest
from unittest.mock import patch


PY_DIR = pathlib.Path(__file__).resolve().parents[2] / "android/app/src/main/python/sovereign_yt"


def _load_bridge():
    module = types.ModuleType("yt_dlp")
    module.__path__ = []
    version = types.ModuleType("yt_dlp.version")
    version.__version__ = "2026.10.26"
    module.version = version
    utils = types.ModuleType("yt_dlp.utils")

    class Popen:
        @classmethod
        def run(cls, *args, **kwargs):
            raise RuntimeError("stub Popen.run must not be called")

    utils.Popen = Popen
    module.utils = utils
    extractor = types.ModuleType("yt_dlp.extractor")
    extractor.gen_extractors = lambda: []
    module.extractor = extractor
    spec = importlib.util.spec_from_file_location("ffmpegkit_bridge_test", PY_DIR / "bridge.py")
    bridge = importlib.util.module_from_spec(spec)
    with patch.dict(sys.modules, {"yt_dlp": module, "yt_dlp.version": version}):
        spec.loader.exec_module(bridge)
    return bridge


FIXUP_ARGV = [
    "ffmpeg", "-y", "-loglevel", "repeat+info",
    "-i", "file:/storage/emulated/0/Android/data/com.sovereigntagger/files/YTDLP_SKIP_140_0_XM6U05Py0VY.m4a",
    "-map", "0", "-dn", "-ignore_unknown", "-c", "copy", "-f", "mp4",
    "-movflags", "+faststart",
    "file:/storage/emulated/0/Android/data/com.sovereigntagger/files/YTDLP_SKIP_140_0_XM6U05Py0VY.temp.m4a",
]
EMOJI_ARGV = [
    "ffmpeg", "-y", "-loglevel", "repeat+info",
    "-i", "file:/storage/emulated/0/files/bro went straight to sleep 😂 #bendadon.m4a",
    "-c", "copy", "-f", "mp4",
    "file:/storage/emulated/0/files/bro went straight to sleep 😂 #bendadon.temp.m4a",
]


class FakeLib:
    def ffmpeg_kit_session_get_return_code(self, handle):
        return 0

    def ffmpeg_kit_session_get_output(self, handle):
        return b""

    def ffmpeg_kit_close_session(self, handle):
        return None

    def ffmpeg_kit_execute(self, command):
        return None


class FfmpegKitArgsTests(unittest.TestCase):
    def setUp(self):
        self.bridge = _load_bridge()

    def test_program_token_is_dropped_before_native_execution(self):
        args = self.bridge._ffmpegkit_args(FIXUP_ARGV)
        self.assertEqual(args, FIXUP_ARGV[1:])
        self.assertEqual(args[0], "-y")
        self.assertNotIn("ffmpeg", args)
        self.assertEqual(FIXUP_ARGV[0], "ffmpeg")

    def test_fixup_m4a_keeps_file_urls_temp_output_and_faststart(self):
        args = self.bridge._ffmpegkit_args(FIXUP_ARGV)
        self.assertTrue(args[args.index("-i") + 1].startswith("file:"))
        self.assertTrue(args[-1].startswith("file:"))
        self.assertTrue(args[-1].endswith(".temp.m4a"))
        self.assertEqual(args[args.index("-movflags") + 1], "+faststart")
        self.assertEqual(args[args.index("-f") + 1], "mp4")

    def test_unicode_emoji_path_is_preserved_verbatim(self):
        args = self.bridge._ffmpegkit_args(EMOJI_ARGV)
        target = "file:/storage/emulated/0/files/bro went straight to sleep 😂 #bendadon.m4a"
        self.assertIn(target, args)
        self.assertIn(target.replace(".m4a", ".temp.m4a"), args)
        self.assertFalse(any("'" in arg for arg in args))

    def test_ffprobe_json_injection_precedes_arguments(self):
        argv = ["ffprobe", "-print_format", "json", "file:/data/audio.m4a"]
        self.assertEqual(
            self.bridge._ffmpegkit_args(argv, is_ffprobe=True),
            ["-v", "quiet", "-print_format", "json", "file:/data/audio.m4a"],
        )

    def test_argv_api_receives_arguments_without_program(self):
        captured = {}

        def create(argc, argv):
            pointers = ctypes.cast(argv, ctypes.POINTER(ctypes.c_char_p))
            captured["args"] = [pointers[i].decode("utf-8") for i in range(argc)]
            return 1

        def execute(handle):
            captured["executed"] = handle

        original = dict(self.bridge._FFMPEGKIT)
        try:
            self.bridge._FFMPEGKIT.update({
                "lib": FakeLib(),
                "argvApi": {"ffmpeg": (create, execute)},
            })
            _, returncode = self.bridge._ffmpegkit_exec(EMOJI_ARGV)
        finally:
            self.bridge._FFMPEGKIT.clear()
            self.bridge._FFMPEGKIT.update(original)
        self.assertEqual(returncode, 0)
        self.assertEqual(captured["args"], EMOJI_ARGV[1:])
        self.assertEqual(captured["executed"], 1)

    def test_string_fallback_does_not_include_program(self):
        captured = {}

        class StringLib(FakeLib):
            def ffmpeg_kit_execute(self, command):
                captured["command"] = command
                return 1

        original = dict(self.bridge._FFMPEGKIT)
        try:
            self.bridge._FFMPEGKIT.update({"lib": StringLib(), "argvApi": None})
            self.bridge._ffmpegkit_exec(FIXUP_ARGV)
        finally:
            self.bridge._FFMPEGKIT.clear()
            self.bridge._FFMPEGKIT.update(original)
        self.assertTrue(captured["command"].startswith(b"-y "))
        self.assertNotIn(b"ffmpeg ", captured["command"][:20])


if __name__ == "__main__":
    unittest.main()
