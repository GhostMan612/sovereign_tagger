# ============================================================
# As Above, So Below. As Within, So Without.
# The Future Dictates the Past and the Past is Always Present.
# ============================================================
"""Registry-truth tests for the Doctor patch registry (stdlib only).

Each entry in doctor.py PATCH_REGISTRY describes what the code does today
(`current`) or prescribes as a fix (`hotfix`). The Dec 2026 adversarial audit
(M3) found three entries stating things that are not true. These tests pin
each entry's claims against the actual bridge.py / spider.py source so a
stale entry fails the suite instead of misleading the user.
"""

import importlib.util
import json
from pathlib import Path
import unittest


PY_DIR = Path(__file__).resolve().parents[2] / "android/app/src/main/python/sovereign_yt"


def _load_doctor():
    spec = importlib.util.spec_from_file_location(
        "sovereign_yt_doctor_registry_test", PY_DIR / "doctor.py"
    )
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


doctor = _load_doctor()
BRIDGE_SRC = (PY_DIR / "bridge.py").read_text(encoding="utf-8")
SPIDER_SRC = (PY_DIR / "spider.py").read_text(encoding="utf-8")
SECRET_STORE_SRC = (
    Path(__file__).resolve().parents[2] / "lib/core/secret_store.dart"
).read_text(encoding="utf-8")
SETTINGS_SRC = (
    Path(__file__).resolve().parents[2] / "lib/screens/settings_screen.dart"
).read_text(encoding="utf-8")


class DoctorRegistryTruthTests(unittest.TestCase):
    def test_impersonate_entry_matches_code(self):
        self.assertNotIn("impersonate", BRIDGE_SRC)
        self.assertNotIn("impersonate", SPIDER_SRC)
        entry = doctor.PATCH_REGISTRY["youtube_impersonate_removed"]
        current = " ".join(entry["current"])
        self.assertIn("no impersonate configured", current)
        self.assertIn("player_skip", BRIDGE_SRC)
        self.assertNotIn("generic: impersonate", current)

    def test_throttle_entry_matches_code(self):
        self.assertNotIn("time.sleep", BRIDGE_SRC)
        self.assertNotIn("user_agent", BRIDGE_SRC)
        self.assertEqual(BRIDGE_SRC.count("USER_AGENT"), 2)
        self.assertIn("fetch_thumbnail", BRIDGE_SRC)
        entry = doctor.PATCH_REGISTRY["youtube_403_throttle"]
        current = " ".join(entry["current"])
        hotfix = " ".join(entry["hotfix"])
        self.assertIn("no throttling implemented", current)
        self.assertIn("thumbnail-fetch only", current)
        self.assertIn("none exists today", hotfix)
        self.assertNotIn("sleep 2s between extract_info calls", hotfix)

    def test_genius_429_entry_matches_code(self):
        self.assertIn("retries=1", SPIDER_SRC)
        self.assertNotIn("sleep_interval", SPIDER_SRC)
        entry = doctor.PATCH_REGISTRY["spider_genius_429"]
        current = " ".join(entry["current"])
        hotfix = " ".join(entry["hotfix"])
        self.assertIn("retries=1", current)
        self.assertIn("no sleep_interval", current)
        self.assertIn("currently retries=1, no sleep_interval", hotfix)

    def test_secret_store_sweep_entry_matches_code(self):
        entry = doctor.PATCH_REGISTRY["secret_store_boot_sweep_failed"]
        self.assertEqual(entry["field"], "secret_store.boot_sweep")
        self.assertEqual(entry["file"], "lib/core/secret_store.dart")
        signature = entry["signature"][0]
        self.assertIn(signature, SECRET_STORE_SRC)
        self.assertIn("debugPrint", SECRET_STORE_SRC)
        current = " ".join(entry["current"])
        self.assertIn("returns per-key failures", current)
        self.assertIn("secret_store_boot_sweep_failed_keys", current)
        self.assertIn("stays plaintext in SharedPreferences", current)
        self.assertIn("retries it on every boot", current)
        self.assertIn("migrateLegacyTokens", SECRET_STORE_SRC)
        self.assertIn("failed", SECRET_STORE_SRC)
        self.assertIn("bootSweepFailures", SETTINGS_SRC)
        self.assertIn("secretStoreBootSweepFailed", SETTINGS_SRC)
        log = (
            "SecretStore: legacy migration failed for pcloud_token, "
            "plaintext left in place: StateError"
        )
        hits = json.loads(doctor.diagnose(log))["hits"]
        hit_ids = [h["patch_id"] for h in hits]
        self.assertIn("secret_store_boot_sweep_failed", hit_ids)
        clean = json.loads(
            doctor.diagnose("BOOT: migrated 2 legacy plaintext credential(s)")
        )
        self.assertNotIn(
            "secret_store_boot_sweep_failed",
            [h["patch_id"] for h in clean["hits"]],
        )


if __name__ == "__main__":
    unittest.main()
