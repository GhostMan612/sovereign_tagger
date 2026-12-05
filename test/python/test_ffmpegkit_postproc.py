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
    "-i", "file:/storage/emulated/0/files/SAMPLE ANCESTOR A 😂 #fixture.m4a",
    "-c", "copy", "-f", "mp4",
    "file:/storage/emulated/0/files/SAMPLE ANCESTOR A 😂 #fixture.temp.m4a",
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
        self.assertEqual(args, ["-nostdin", "-hide_banner", *FIXUP_ARGV[1:]])
        self.assertEqual(args[0], "-nostdin")
        self.assertEqual(args[1], "-hide_banner")
        self.assertNotIn("ffmpeg", args)
        self.assertEqual(FIXUP_ARGV[0], "ffmpeg")

    def test_ffmpeg_argv_gains_nostdin_hide_banner_first(self):
        args = self.bridge._ffmpegkit_args(FIXUP_ARGV)
        self.assertEqual(args[:2], ["-nostdin", "-hide_banner"])
        self.assertEqual(args[2:], FIXUP_ARGV[1:])

    def test_ffprobe_argv_is_not_given_nostdin_hide_banner(self):
        self.assertEqual(
            self.bridge._ffmpegkit_args(["ffprobe", "-version"], is_ffprobe=True),
            ["-version"],
        )

    def test_fixup_m4a_keeps_file_urls_temp_output_and_faststart(self):
        args = self.bridge._ffmpegkit_args(FIXUP_ARGV)
        self.assertTrue(args[args.index("-i") + 1].startswith("file:"))
        self.assertTrue(args[-1].startswith("file:"))
        self.assertTrue(args[-1].endswith(".temp.m4a"))
        self.assertEqual(args[args.index("-movflags") + 1], "+faststart")
        self.assertEqual(args[args.index("-f") + 1], "mp4")

    def test_unicode_emoji_path_is_preserved_verbatim(self):
        args = self.bridge._ffmpegkit_args(EMOJI_ARGV)
        target = "file:/storage/emulated/0/files/SAMPLE ANCESTOR A 😂 #fixture.m4a"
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
        self.assertEqual(captured["args"], ["-nostdin", "-hide_banner", *EMOJI_ARGV[1:]])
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
        self.assertTrue(captured["command"].startswith(b"-nostdin -hide_banner -y "))
        self.assertNotIn(b"ffmpeg ", captured["command"][:20])


class NativeFunction:
    def __init__(self, function):
        self.function = function

    def __call__(self, *args):
        return self.function(*args)


class RecordingLib:
    def __init__(self, returncode=0, output=b"ffmpeg version 9.0"):
        self.calls = []
        self.returncode = returncode
        self.output = output
        self.fail_execute = False
        self.fail_read = False
        self.null_handle = False
        self.ffmpeg_kit_execute = NativeFunction(lambda command: self.string("ffmpeg", command))
        self.ffprobe_kit_execute = NativeFunction(lambda command: self.string("ffprobe", command))
        for name in ("ffmpeg", "ffprobe"):
            setattr(self, name + "_kit_create_session_from_argv",
                    NativeFunction(lambda argc, argv, name=name: self.create(name, argc, argv)))
            setattr(self, name + "_kit_session_execute",
                    NativeFunction(lambda handle, name=name: self.execute(name, handle)))
            setattr(self, name + "_kit_close_session",
                    NativeFunction(lambda handle, name=name: self.calls.append(("close", name, handle))))
        self.ffmpeg_kit_session_get_return_code = NativeFunction(lambda handle: self.returncode)
        self.ffmpeg_kit_session_get_output = NativeFunction(self.read)
        self.ffmpeg_kit_session_get_logs_as_string = NativeFunction(lambda handle: b"")
        self.ffmpeg_kit_config_get_ffmpeg_version = NativeFunction(lambda: b"9.0")

    def create(self, name, argc, argv):
        self.calls.append(("create", name, [argv[i].decode("utf-8") for i in range(argc)]))
        return None if self.null_handle else 101

    def execute(self, name, handle):
        self.calls.append(("execute", name, handle))
        if self.fail_execute:
            raise RuntimeError("synthetic execute failure")

    def string(self, name, command):
        self.calls.append(("string", name, command))
        return None if self.null_handle else 101

    def read(self, handle):
        if self.fail_read:
            raise RuntimeError("synthetic read failure")
        return self.output


class NativePostprocessorTests(unittest.TestCase):
    def setUp(self):
        self.bridge = _load_bridge()
        self.lib = RecordingLib()
        with patch.object(self.bridge.ctypes, "CDLL", return_value=self.lib):
            self.assertIs(self.bridge._load_ffmpegkit_library(), self.lib)

    def created_args(self):
        return [call[2] for call in self.lib.calls if call[0] == "create"][-1]

    def test_loader_binds_both_native_argv_apis_and_closers(self):
        for name in ("ffmpeg", "ffprobe"):
            create, execute = self.bridge._FFMPEGKIT["argvApi"][name]
            self.assertEqual(create.argtypes, [ctypes.c_int, ctypes.POINTER(ctypes.c_char_p)])
            self.assertIs(create.restype, ctypes.c_void_p)
            self.assertEqual(execute.argtypes, [ctypes.c_void_p])
            self.assertIsNone(execute.restype)
            self.assertEqual(getattr(self.lib, name + "_kit_close_session").argtypes, [ctypes.c_void_p])

    def test_fixup_m4a_command_reaches_native_argv_without_program(self):
        self.bridge._ffmpegkit_exec(FIXUP_ARGV)
        self.assertEqual(self.created_args(), ["-nostdin", "-hide_banner", *FIXUP_ARGV[1:]])
        self.assertEqual([call[:2] for call in self.lib.calls],
                         [("create", "ffmpeg"), ("execute", "ffmpeg"), ("close", "ffmpeg")])

    def test_audio_extraction_preserves_ipod_muxer_and_bitstream_filter(self):
        argv = [
            "/native/ffmpeg", "-y", "-i", "file:/data/SAMPLE ANCESTOR A.aac",
            "-vn", "-acodec", "copy", "-bsf:a", "aac_adtstoasc", "-f", "ipod",
            "-movflags", "+faststart", "file:/data/SAMPLE ANCESTOR A.m4a",
        ]
        self.bridge._ffmpegkit_exec(argv)
        self.assertEqual(self.created_args(), ["-nostdin", "-hide_banner", *argv[1:]])

    def test_merger_preserves_both_inputs_stream_maps_and_temp_output(self):
        argv = [
            "ffmpeg", "-y", "-i", "file:/data/SAMPLE VIDEO.mp4",
            "-i", "file:/data/SAMPLE AUDIO.m4a", "-c", "copy",
            "-map", "0:v:0", "-map", "1:a:0", "-movflags", "+faststart",
            "file:/data/SAMPLE MERGED.temp.mp4",
        ]
        self.bridge._ffmpegkit_exec(argv)
        self.assertEqual(self.created_args(), ["-nostdin", "-hide_banner", *argv[1:]])

    def test_quotes_backslashes_and_emoji_are_passed_as_single_utf8_arguments(self):
        source = 'file:/data/SAMPLE ANCESTOR A "quoted" \'apostrophe\' \\ literal 😂.m4a'
        argv = ["ffmpeg", "-i", source, "-c", "copy", source.replace(".m4a", ".temp.m4a")]
        self.bridge._ffmpegkit_exec(argv)
        self.assertEqual(self.created_args(), ["-nostdin", "-hide_banner", *argv[1:]])

    def test_ffprobe_json_uses_probe_create_execute_and_close(self):
        self.lib.output = b'{"streams": []}'
        argv = ["ffprobe", "-show_streams", "-print_format", "json", "file:/data/SAMPLE.m4a"]
        output, code = self.bridge._ffmpegkit_exec(argv)
        self.assertEqual(self.created_args(), ["-v", "quiet", *argv[1:]])
        self.assertEqual(output, '{"streams": []}')
        self.assertEqual(code, 0)
        self.assertEqual([call[:2] for call in self.lib.calls],
                         [("create", "ffprobe"), ("execute", "ffprobe"), ("close", "ffprobe")])

    def test_ffprobe_version_keeps_banner_and_does_not_inject_quiet(self):
        self.lib.output = b"ffprobe version 9.0"
        output, code = self.bridge._ffmpegkit_exec(["ffprobe", "-version"])
        self.assertEqual(self.created_args(), ["-version"])
        self.assertIn("ffprobe version", output)
        self.assertEqual(code, 0)

    def test_nonzero_return_code_preserves_error_output(self):
        self.lib.returncode = -22
        self.lib.output = b"Error opening output files: Invalid argument"
        output, code = self.bridge._ffmpegkit_exec(FIXUP_ARGV)
        self.assertEqual(code, 1)
        self.assertEqual(output, self.lib.output.decode("utf-8"))
        self.assertEqual(self.lib.calls[-1], ("close", "ffmpeg", 101))

    def test_null_create_is_not_executed_closed_or_retried_as_string(self):
        self.lib.null_handle = True
        with self.assertRaisesRegex(OSError, "no session handle"):
            self.bridge._ffmpegkit_exec(FIXUP_ARGV)
        self.assertEqual(len(self.lib.calls), 1)
        self.assertEqual(self.lib.calls[0][:2], ("create", "ffmpeg"))

    def test_execute_failure_closes_created_session(self):
        self.lib.fail_execute = True
        with self.assertRaisesRegex(RuntimeError, "synthetic execute"):
            self.bridge._ffmpegkit_exec(FIXUP_ARGV)
        self.assertEqual(self.lib.calls[-1], ("close", "ffmpeg", 101))

    def test_output_read_failure_closes_correct_probe_session(self):
        self.lib.fail_read = True
        with self.assertRaisesRegex(RuntimeError, "synthetic read"):
            self.bridge._ffmpegkit_exec(["ffprobe", "-version"])
        self.assertEqual(self.lib.calls[-1], ("close", "ffprobe", 101))

    def test_missing_argv_symbols_uses_compatible_options_only_fallback(self):
        bridge = _load_bridge()
        del self.lib.ffprobe_kit_create_session_from_argv
        with patch.object(bridge.ctypes, "CDLL", return_value=self.lib):
            bridge._load_ffmpegkit_library()
        self.assertIsNone(bridge._FFMPEGKIT["argvApi"])
        bridge._ffmpegkit_exec(FIXUP_ARGV)
        self.assertEqual(self.lib.calls[0], ("string", "ffmpeg",
                         bridge._ffmpegkit_command(["-nostdin", "-hide_banner", *FIXUP_ARGV[1:]]).encode("utf-8")))
        self.assertEqual(self.lib.calls[-1], ("close", "ffmpeg", 101))


if __name__ == "__main__":
    unittest.main()
