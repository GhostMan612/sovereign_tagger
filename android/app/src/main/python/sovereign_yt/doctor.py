# ============================================================
# As Above, So Below. As Within, So Without.
# The Future Dictates the Past and the Past is Always Present.
# ============================================================

import json
import os
import re


PINNED_VERSIONS = {
    "yt-dlp": "2026.10.26",
    "mutagen": "1.48.1",
    "lyricsgenius": "3.15.0",
}


PATCH_REGISTRY = {
    "youtube_android_blocked": {
        "signature": ["Sign in to confirm you’re not a bot", "android.*player.*not available", "confirm you are not a bot"],
        "field": "youtube.player_client",
        "current": [],
        "hotfix": ["omit extractor_args youtube player_client in bridge.py so yt-dlp uses its defaults (tv_samsung/visionos/web); do not set android/web/ios"],
        "file": "bridge.py",
        "lines": "extractor_args youtube player_client"
    },
    "youtube_impersonate_removed": {
        "signature": ["impersonate.*unknown", "impersonate.*not supported", "generic.*impersonate"],
        "field": "generic.impersonate",
        "current": ["no impersonate configured: zero occurrences of impersonate in bridge.py/spider.py; only extractor_args is youtube player_skip [configs] (bridge.py:467)"],
        "hotfix": ["no impersonate configured in bridge.py/spider.py; do not add one - yt-dlp defaults apply (player_skip [configs] only)"],
        "file": "bridge.py / spider.py",
        "lines": "bridge.py:467 extractor_args youtube player_skip [configs] only; no generic impersonate"
    },
    "youtube_403_throttle": {
        "signature": ["HTTP Error 403", "429", "Too Many Requests", "throttled"],
        "field": "youtube.throttle",
        "current": ["no throttling implemented: no sleep between extract_info calls, no yt-dlp User-Agent (USER_AGENT at bridge.py:17 is thumbnail-fetch only, bridge.py:407; the only time.sleep in the stack is spider.py:474, 0.4s artwork retry)"],
        "hotfix": ["add a sleep between extract_info calls in bridge.py (none exists today)", "set a yt-dlp user_agent in _base_opts (none exists today; USER_AGENT is thumbnail-fetch only)"],
        "file": "bridge.py download()",
        "lines": "progress_callback + extract_info throttling"
    },
    "spider_genius_429": {
        "signature": ["genius.*429", "genius.*rate limit", "search_song.*NoneType"],
        "field": "lyricsgenius",
        "current": ["skip_non_songs=True", "retries=1, no sleep_interval (spider.py:380)"],
        "hotfix": ["raise retries=1 to retries=2 and add sleep_interval=1.0 to Genius() at spider.py:380 (currently retries=1, no sleep_interval)"],
        "file": "spider.py scrape_metadata()",
        "lines": "Genius init"
    },
    "secret_store_boot_sweep_failed": {
        "signature": ["SecretStore: legacy migration failed"],
        "field": "secret_store.boot_sweep",
        "current": ["migrateLegacyTokens (lib/core/secret_store.dart) returns per-key failures as (migrated, failed); main.dart persists the failed keys under secret_store_boot_sweep_failed_keys and the Doctor screen injects this registry hit from that persistent state (settings_screen.dart _runDoctor) instead of matching a pasted log string; the debugPrint line remains only as a debug aid; a failed key stays plaintext in SharedPreferences and the sweep retries it on every boot"],
        "hotfix": ["restart the app to re-run the boot sweep and check logcat for the failing key; if the same key fails on every boot, the encrypted-vault write for that key is failing - delete the legacy plaintext value for that key from SharedPreferences and re-enter the credential in Settings so it lands in the encrypted vault"],
        "file": "lib/core/secret_store.dart",
        "lines": "migrateLegacyTokens per-key catch (secret_store.dart:52-54)"
    },
    "ytdlp_outdated_extractor": {
        "signature": ["ExtractorError", "Unsupported URL", "Unable to extract", "yt-dlp.*outdated"],
        "field": "yt-dlp version",
        "current": ["yt-dlp 2026.10.26 (build-time pin, see docs/python-pins.md)"],
        "hotfix": ["execute_scorched_earth() from updater.py - transactional yt-dlp replace (staged, verified, atomic swap, rollback on failure)"],
        "file": "updater.py",
        "lines": "execute_scorched_earth()"
    },
}

def diagnose(error_log: str = ""):
    try:
        error_log = error_log or ""
        lower = error_log.lower()
        hits = []
        for patch_id, info in PATCH_REGISTRY.items():
            for sig in info["signature"]:
                try:
                    if re.search(sig.lower(), lower):
                        hits.append({
                            "patch_id": patch_id,
                            "field": info["field"],
                            "file": info["file"],
                            "hotfix": info["hotfix"],
                        })
                        break
                except Exception:
                    if sig.lower() in lower:
                        hits.append({"patch_id": patch_id, "field": info["field"], "file": info["file"], "hotfix": info["hotfix"]})
                        break

        py_dir = os.path.dirname(os.path.abspath(__file__))
        inventory = []
        for root, _, files in os.walk(py_dir):
            for f in files:
                if f.endswith('.py'):
                    fp = os.path.join(root, f)
                    try:
                        sz = os.path.getsize(fp)
                        inventory.append({"file": os.path.relpath(fp, py_dir), "bytes": sz})
                    except Exception:
                        pass

        ytdlp_version = "unknown"
        try:
            from yt_dlp.version import __version__ as ytdlp_version
        except Exception:
            pass


        extractor_snapshot = ""
        try:
            bridge_path = os.path.join(py_dir, "bridge.py")
            with open(bridge_path, "r", encoding="utf-8") as fh:
                txt = fh.read()
                m = re.findall(r"extractor_args[^}]*\}", txt, flags=re.DOTALL)
                extractor_snapshot = "\n".join(m[:3])[:1200]
        except Exception:
            pass

        return json.dumps({
            "status": "success",
            "ytdlp_version": str(ytdlp_version),
            "pinned_versions": PINNED_VERSIONS,
            "hits": hits,
            "inventory": inventory,
            "extractor_snapshot": extractor_snapshot,
            "registry_size": len(PATCH_REGISTRY),
            "hint": "If hits empty and ytdlp outdated, run Scorched Earth. If hits non-empty, apply first hotfix manually or trigger updater hot-patch."
        })
    except Exception as e:
        return json.dumps({"status": "error", "message": str(e)})


def get_registry():
    try:
        slim = {k: {"file": v["file"], "field": v["field"], "hotfix": v["hotfix"]} for k, v in PATCH_REGISTRY.items()}
        return json.dumps({"status": "success", "registry": slim})
    except Exception as e:
        return json.dumps({"status": "error", "message": str(e)})
