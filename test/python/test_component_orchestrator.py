# ============================================================
# As Above, So Below. As Within, So Without.
# The Future Dictates the Past and the Past is Always Present.
# ============================================================

"""Tests for the versioned component orchestrator (REA-C4, YTDLnis spec).

Fresh implementation; no YTDLnis source used. Covers registry
resolution (bundled vs downloaded vs pinned), rollback removing the
downloaded copy, SHA-256 verification failing closed on mismatch, the
env builder producing the pinned component set, the process registry,
and log redaction. Downloads are served by a local HTTP server; no
network leaves the VM.
"""

import hashlib
import http.server
import io
import json
import os
import socketserver
import subprocess
import sys
import tempfile
import threading
import unittest
import zipfile

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
PYTHON_SRC = os.path.join(REPO_ROOT, "android", "app", "src", "main", "python")
if PYTHON_SRC not in sys.path:
    sys.path.insert(0, PYTHON_SRC)

from sovereign_yt import component_orchestrator as co


def _sha256(data):
    return hashlib.sha256(data).hexdigest()


class _PayloadHandler(http.server.BaseHTTPRequestHandler):
    payloads = {}

    def do_GET(self):
        data = self.payloads.get(self.path)
        if data is None:
            self.send_response(404)
            self.end_headers()
            return
        self.send_response(200)
        self.send_header("Content-Type", "application/octet-stream")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def log_message(self, *args):
        pass


class _LocalServer(object):
    def __enter__(self):
        self.httpd = socketserver.TCPServer(("127.0.0.1", 0), _PayloadHandler)
        self.port = self.httpd.server_address[1]
        self.thread = threading.Thread(target=self.httpd.serve_forever, daemon=True)
        self.thread.start()
        return self

    def __exit__(self, *exc):
        self.httpd.shutdown()
        self.httpd.server_close()
        return False

    def url(self, path):
        return "http://127.0.0.1:%d%s" % (self.port, path)


class VersionComparisonTests(unittest.TestCase):
    def test_calver_orders(self):
        self.assertEqual(co.compare_versions("2026.10.26", "2026.10.26"), 0)
        self.assertEqual(co.compare_versions("2026.11.1", "2026.10.26"), 1)
        self.assertEqual(co.compare_versions("2025.12.31", "2026.1.1"), -1)

    def test_digit_groups_not_lexicographic(self):
        # 1.10 > 1.9 numerically; lexicographic compare would say otherwise.
        self.assertEqual(co.compare_versions("1.10.0", "1.9.9"), 1)
        self.assertEqual(co.compare_versions("9.0.2", "9.0.10"), -1)

    def test_v_prefix_and_missing_groups(self):
        self.assertEqual(co.compare_versions("v9.0.2", "9.0.2"), 0)
        self.assertEqual(co.compare_versions("9.0", "9.0.0"), 0)
        self.assertEqual(co.compare_versions("9.0.1", "9.0"), 1)
        self.assertEqual(co.compare_versions("", "0"), 0)


class RegistryResolutionTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.registry = co.ComponentRegistry(self.tmp.name)

    def tearDown(self):
        self.tmp.cleanup()

    def _fake_downloaded(self, name, version):
        comp = self.registry.get(name)
        comp.downloaded_version = version
        comp.downloaded_sha256 = "0" * 64
        os.makedirs(self.registry.downloaded_dir(name), exist_ok=True)
        self.registry._save()

    def test_defaults_match_build_pins(self):
        status = self.registry.status()
        self.assertEqual(status["yt-dlp"]["bundled_version"], "2026.10.26")
        self.assertEqual(status["python"]["bundled_version"], "3.14")
        self.assertEqual(status["yt-dlp"]["source"], "bundled")

    def test_bundled_only_resolves_bundled(self):
        source, version, _path = self.registry.resolve("yt-dlp")
        self.assertEqual((source, version), ("bundled", "2026.10.26"))

    def test_auto_newer_downloaded_wins(self):
        self._fake_downloaded("yt-dlp", "2026.11.5")
        source, version, _path = self.registry.resolve("yt-dlp")
        self.assertEqual((source, version), ("downloaded", "2026.11.5"))

    def test_auto_older_downloaded_loses(self):
        self._fake_downloaded("yt-dlp", "2026.9.1")
        source, version, _path = self.registry.resolve("yt-dlp")
        self.assertEqual((source, version), ("bundled", "2026.10.26"))

    def test_auto_tie_goes_to_downloaded(self):
        self._fake_downloaded("yt-dlp", "2026.10.26")
        source, version, _path = self.registry.resolve("yt-dlp")
        self.assertEqual((source, version), ("downloaded", "2026.10.26"))

    def test_pin_bundled_overrides_newer_downloaded(self):
        self._fake_downloaded("yt-dlp", "2026.11.5")
        self.registry.set_pin("yt-dlp", "bundled")
        source, version, _path = self.registry.resolve("yt-dlp")
        self.assertEqual((source, version), ("bundled", "2026.10.26"))

    def test_pin_downloaded_without_copy_falls_back_and_drops_pin(self):
        self.registry.set_pin("yt-dlp", "downloaded")
        source, version, _path = self.registry.resolve("yt-dlp")
        self.assertEqual((source, version), ("bundled", "2026.10.26"))
        self.assertIsNone(self.registry.get("yt-dlp").pin)

    def test_pin_downloaded_with_copy_wins_even_when_older(self):
        self._fake_downloaded("yt-dlp", "2026.9.1")
        self.registry.set_pin("yt-dlp", "downloaded")
        source, version, _path = self.registry.resolve("yt-dlp")
        self.assertEqual((source, version), ("downloaded", "2026.9.1"))

    def test_invalid_pin_rejected(self):
        with self.assertRaises(ValueError):
            self.registry.set_pin("yt-dlp", "newest")

    def test_unknown_component_raises(self):
        with self.assertRaises(co.ResolutionError):
            self.registry.resolve("nope")

    def test_state_survives_reload(self):
        self._fake_downloaded("ffmpeg", "9.0.2")
        self.registry.set_pin("ffmpeg", "downloaded")
        reloaded = co.ComponentRegistry(self.tmp.name)
        self.assertEqual(reloaded.resolve("ffmpeg")[0:2], ("downloaded", "9.0.2"))
        self.assertEqual(reloaded.get("ffmpeg").pin, "downloaded")


class RollbackTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.registry = co.ComponentRegistry(self.tmp.name)

    def tearDown(self):
        self.tmp.cleanup()

    def test_rollback_removes_downloaded_copy(self):
        comp = self.registry.get("yt-dlp")
        comp.downloaded_version = "2026.11.5"
        comp.downloaded_sha256 = "0" * 64
        comp.pin = "downloaded"
        marker = os.path.join(self.registry.downloaded_dir("yt-dlp"), "yt-dlp")
        os.makedirs(self.registry.downloaded_dir("yt-dlp"), exist_ok=True)
        with open(marker, "w") as fh:
            fh.write("fake binary")
        self.registry._save()
        self.assertEqual(self.registry.resolve("yt-dlp")[0], "downloaded")
        self.assertTrue(self.registry.rollback("yt-dlp"))
        self.assertFalse(os.path.isdir(self.registry.downloaded_dir("yt-dlp")))
        self.assertIsNone(self.registry.get("yt-dlp").downloaded_version)
        self.assertIsNone(self.registry.get("yt-dlp").pin)
        self.assertEqual(self.registry.resolve("yt-dlp")[0:2], ("bundled", "2026.10.26"))

    def test_rollback_with_nothing_returns_false(self):
        self.assertFalse(self.registry.rollback("yt-dlp"))
        self.assertEqual(self.registry.resolve("yt-dlp")[0], "bundled")


class VerifiedDownloadTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.registry = co.ComponentRegistry(self.tmp.name)

    def tearDown(self):
        self.tmp.cleanup()

    def test_matching_hash_installs(self):
        payload = b"fake yt-dlp binary v2026.11.5"
        with _LocalServer() as server:
            _PayloadHandler.payloads = {"/yt-dlp": payload}
            source, version, path = self.registry.install_downloaded(
                "yt-dlp", server.url("/yt-dlp"), _sha256(payload), "2026.11.5"
            )
        self.assertEqual((source, version), ("downloaded", "2026.11.5"))
        with open(os.path.join(path, "yt-dlp"), "rb") as fh:
            self.assertEqual(fh.read(), payload)
        with open(os.path.join(path, "component.json")) as fh:
            meta = json.load(fh)
        self.assertEqual(meta["sha256"], _sha256(payload))
        self.assertEqual(meta["version"], "2026.11.5")

    def test_mismatched_hash_refuses_install(self):
        payload = b"tampered bytes"
        with _LocalServer() as server:
            _PayloadHandler.payloads = {"/yt-dlp": payload}
            with self.assertRaises(co.VerificationError):
                self.registry.install_downloaded(
                    "yt-dlp", server.url("/yt-dlp"), "a" * 64, "2026.11.5"
                )
        self.assertFalse(os.path.isdir(self.registry.downloaded_dir("yt-dlp")))
        self.assertEqual(self.registry.resolve("yt-dlp")[0], "bundled")
        self.assertIsNone(self.registry.get("yt-dlp").downloaded_version)

    def test_mismatch_leaves_previous_copy_untouched(self):
        good = b"good v1"
        bad = b"tampered v2"
        with _LocalServer() as server:
            _PayloadHandler.payloads = {"/v1": good, "/v2": bad}
            self.registry.install_downloaded("yt-dlp", server.url("/v1"), _sha256(good), "2026.11.5")
            with self.assertRaises(co.VerificationError):
                self.registry.install_downloaded("yt-dlp", server.url("/v2"), "b" * 64, "2026.12.1")
        self.assertEqual(self.registry.resolve("yt-dlp")[0:2], ("downloaded", "2026.11.5"))
        with open(os.path.join(self.registry.downloaded_dir("yt-dlp"), "yt-dlp"), "rb") as fh:
            self.assertEqual(fh.read(), good)

    def test_non_hex_expected_hash_rejected_before_fetch(self):
        with _LocalServer() as server:
            _PayloadHandler.payloads = {"/yt-dlp": b"x"}
            with self.assertRaises(co.VerificationError):
                self.registry.install_downloaded(
                    "yt-dlp", server.url("/yt-dlp"), "not-a-hash", "2026.11.5"
                )
        self.assertFalse(os.path.isdir(self.registry.downloaded_dir("yt-dlp")))

    def test_download_failure_fails_closed(self):
        # Nothing listening on this port: connection refused.
        with self.assertRaises(co.ComponentError):
            self.registry.install_downloaded(
                "yt-dlp", "http://127.0.0.1:1/yt-dlp", "c" * 64, "2026.11.5"
            )
        self.assertFalse(os.path.isdir(self.registry.downloaded_dir("yt-dlp")))

    def test_zip_payload_extracts_and_zip_slip_rejected(self):
        buf = io.BytesIO()
        with zipfile.ZipFile(buf, "w") as zf:
            zf.writestr("yt_dlp/__init__.py", "# fake package\n")
            zf.writestr("yt_dlp/version.py", '__version__ = "2026.11.5"\n')
        payload = buf.getvalue()
        with _LocalServer() as server:
            _PayloadHandler.payloads = {"/pkg.zip": payload}
            source, version, path = self.registry.install_downloaded(
                "yt-dlp", server.url("/pkg.zip"), _sha256(payload), "2026.11.5"
            )
        self.assertEqual(source, "downloaded")
        self.assertTrue(os.path.isfile(os.path.join(path, "yt_dlp", "version.py")))

        slip = io.BytesIO()
        with zipfile.ZipFile(slip, "w") as zf:
            zf.writestr("../escape.txt", "escape")
        with _LocalServer() as server:
            _PayloadHandler.payloads = {"/evil.zip": slip.getvalue()}
            with self.assertRaises(co.VerificationError):
                self.registry.install_downloaded(
                    "ffmpeg", server.url("/evil.zip"), _sha256(slip.getvalue()), "9.0.2"
                )
        self.assertFalse(os.path.exists(os.path.join(self.tmp.name, "escape.txt")))
        self.assertFalse(os.path.isdir(self.registry.downloaded_dir("ffmpeg")))


class EnvBuilderTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.registry = co.ComponentRegistry(self.tmp.name)

    def tearDown(self):
        self.tmp.cleanup()

    def test_env_produces_pinned_component_set(self):
        base = {"PATH": "/usr/bin", "SSL_CERT_FILE": "/etc/ssl/certs/ca.pem"}
        env = self.registry.build_environment(base_env=dict(base))
        bin_dir = os.path.join(self.tmp.name, "bin")
        self.assertTrue(env["PATH"].startswith(bin_dir + os.pathsep))
        self.assertIn("/usr/bin", env["PATH"])
        # Caller env not mutated.
        self.assertEqual(base["PATH"], "/usr/bin")
        # SSL_CERT_FILE passes through untouched; never pointed at a bypass.
        self.assertEqual(env["SSL_CERT_FILE"], "/etc/ssl/certs/ca.pem")
        self.assertTrue(os.path.isdir(env["TMPDIR"]))

    def test_env_includes_resolved_downloaded_lib_dirs(self):
        comp = self.registry.get("ffmpeg")
        comp.downloaded_version = "9.0.2"
        comp.downloaded_sha256 = "0" * 64
        os.makedirs(os.path.join(self.registry.downloaded_dir("ffmpeg"), "lib"), exist_ok=True)
        self.registry._save()
        env = self.registry.build_environment(base_env={"PATH": "/usr/bin"})
        self.assertIn(self.registry.downloaded_dir("ffmpeg"), env["LD_LIBRARY_PATH"])
        self.assertIn(
            os.path.join(self.registry.downloaded_dir("ffmpeg"), "lib"),
            env["LD_LIBRARY_PATH"],
        )

    def test_env_pythonhome_points_at_resolved_python(self):
        python_dir = os.path.join(self.tmp.name, "python-home")
        os.makedirs(python_dir, exist_ok=True)
        self.registry.register("python", bundled_version="3.14", bundled_path=python_dir)
        env = self.registry.build_environment(base_env={})
        self.assertEqual(env["PYTHONHOME"], python_dir)


class ProcessRegistryTests(unittest.TestCase):
    def test_spawn_kill_removes_first_then_destroys(self):
        registry = co.ProcessRegistry()
        proc = registry.spawn("dl-1", [sys.executable, "-c", "import time; time.sleep(60)"])
        self.assertIn("dl-1", registry.ids())
        self.assertTrue(registry.kill("dl-1"))
        self.assertNotIn("dl-1", registry.ids())
        self.assertIsNotNone(proc.poll())

    def test_kill_unknown_id_returns_false(self):
        registry = co.ProcessRegistry()
        self.assertFalse(registry.kill("no-such-id"))

    def test_kill_already_exited_returns_false(self):
        registry = co.ProcessRegistry()
        proc = registry.spawn("quick", [sys.executable, "-c", "pass"])
        proc.wait(timeout=10)
        self.assertFalse(registry.kill("quick"))
        self.assertNotIn("quick", registry.ids())

    def test_kill_all(self):
        registry = co.ProcessRegistry()
        registry.spawn("a", [sys.executable, "-c", "import time; time.sleep(60)"])
        registry.spawn("b", [sys.executable, "-c", "import time; time.sleep(60)"])
        killed = registry.kill_all()
        self.assertEqual(sorted(killed), ["a", "b"])
        self.assertEqual(registry.ids(), [])


class RedactionTests(unittest.TestCase):
    def test_secrets_masked(self):
        text = (
            'yt-dlp --extractor-args "youtube:po_token=web.gvs+ABC123" '
            "--config-locations /tmp/cfg password=hunter2 "
            "Authorization: Bearer eyJ0eXAiOiJKV1Q"
        )
        redacted = co.redact_for_log(text)
        self.assertNotIn("ABC123", redacted)
        self.assertNotIn("hunter2", redacted)
        self.assertNotIn("eyJ0eXAiOiJKV1Q", redacted)
        self.assertIn("[REDACTED]", redacted)
        # Non-secret content survives.
        self.assertIn("youtube:", redacted)
        self.assertIn("/tmp/cfg", redacted)

    def test_benign_text_untouched(self):
        text = "download finished: video.mp4 (12.4 MB) in 3s"
        self.assertEqual(co.redact_for_log(text), text)

    def test_empty_input(self):
        self.assertEqual(co.redact_for_log(""), "")
        self.assertEqual(co.redact_for_log(None), "")


class StatusTests(unittest.TestCase):
    def test_status_is_jsonable(self):
        registry = co.ComponentRegistry(tempfile.mkdtemp())
        status = registry.status()
        self.assertEqual(json.loads(json.dumps(status)), status)
        self.assertEqual(status["yt-dlp"]["source"], "bundled")
        self.assertIsNone(status["yt-dlp"]["pin"])


if __name__ == "__main__":
    unittest.main()
