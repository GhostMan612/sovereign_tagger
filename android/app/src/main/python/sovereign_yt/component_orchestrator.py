# ============================================================
# As Above, So Below. As Within, So Without.
# The Future Dictates the Past and the Past is Always Present.
# ============================================================

"""Versioned component orchestrator with SHA-256 verified downloads.

Component model modelled on the YTDLnis behavioral spec; fresh
implementation, no YTDLnis source used. (YTDLnis: deniscerri/ytdlnis,
GPL-3.0; Tagger is GPLv3. The spec was read as behaviour only — package
registry, bundled-vs-downloaded resolution, explicit user pin, clean
rollback by removing the downloaded copy, one env builder, one process
registry — and re-implemented here from scratch for Tagger's
Chaquopy/Python stack.)

What this module is: the seam future work uses to stop pinning yt-dlp
(and, later, Python/FFmpeg) at build time. It does NOT change the current
pinned path: the build-time pin (yt-dlp 2026.10.26 via Chaquopy pip,
FFmpeg via the FFmpegKit native lib) keeps working by default, and the
orchestrator only manages components explicitly installed through it.

What this module deliberately does NOT do (YTDLnis gaps / Tagger policy):
- No APK-as-package delivery (no Flutter equivalent).
- No ``--no-check-certificates`` anywhere: downloads use the default
  verified TLS context and fail closed on certificate errors.
- No hash-less install: every component download is SHA-256 verified
  before it is installed. A mismatch fails closed and never installs.
- No secrets in logs: use :func:`redact_for_log` before logging anything
  that may carry a token, password, or config-file content.
- No command templates: unvalidated templates are out of scope. If
  templates are ever added they need a dry-run/validate step first.
- No ``--parse-metadata`` rewriting of Sentinel fields, no PO-token
  minting (Glenn-gated), no sync-delete (opt-in only). None of those are
  built here.
- Never self-update a component while a download is running: callers
  must serialize installs against the download queue (the YTDLnis
  update-latch lesson).

Layout under the components root::

    <root>/components.json          registry state (pins, versions, hashes)
    <root>/<name>/                  downloaded copy of one component
    <root>/bin/                     symlinks to resolved component executables
    <root>/tmp/                     scratch (temp downloads, staging)

State is a plain JSON file, written atomically (temp file + os.replace).
"""

import hashlib
import json
import os
import re
import shutil
import signal
import ssl
import subprocess
import tempfile
import threading
import urllib.error
import urllib.request
import zipfile

SCHEMA_VERSION = 1

_STATE_FILENAME = "components.json"
_BIN_DIRNAME = "bin"
_TMP_DIRNAME = "tmp"

# Tagger's current build-time pins, as the bundled defaults. These mirror
# android/app/build.gradle (yt-dlp pin) and the Chaquopy python version
# there; they are the known-good floor a fresh build starts from, not a
# ceiling. FFmpeg has no filesystem path on the bundled side — it is the
# FFmpegKit native lib, detected at runtime — so its bundled version is
# empty until a caller reports it.
KNOWN_COMPONENTS = ("python", "ffmpeg", "yt-dlp")

DEFAULT_BUNDLED_VERSIONS = {
    "python": "3.14",
    "ffmpeg": "",
    "yt-dlp": "2026.10.26",
}

_HEX_SHA256_RE = re.compile(r"^[0-9a-fA-F]{64}$")
_VERSION_GROUP_RE = re.compile(r"\d+")

# Keys whose ``key=value`` (or ``key: value``) form must never reach a log.
_SECRET_KEYS = (
    "po_token",
    "po-token",
    "password",
    "passwd",
    "pwd",
    "token",
    "api_key",
    "apikey",
    "api-key",
    "secret",
    "cookie",
    "cookies",
    "authorization",
    "auth",
)

_SECRET_VALUE_RE = re.compile(
    r"(?i)(%s)\s*([=:])\s*"
    r"(?:\"[^\"]*\"|'[^']*'|\[[^\]]*\]|[^\s,;\"']+)"
    % "|".join(re.escape(k) for k in _SECRET_KEYS)
)
_BEARER_RE = re.compile(r"(?i)(bearer|basic)\s+[A-Za-z0-9._\-+/=]+")


class ComponentError(Exception):
    """Base error for orchestrator failures (fail closed, never partial)."""


class VerificationError(ComponentError):
    """A downloaded component failed SHA-256 verification; not installed."""


class ResolutionError(ComponentError):
    """No usable copy of a component could be resolved."""


def compare_versions(a, b):
    """Digit-group version comparison.

    Splits each version into its digit groups and compares them
    numerically, so ``1.10.0 > 1.9.9`` and calver ``2026.10.26`` sorts
    correctly. A leading ``v`` and any non-digit separators are ignored;
    missing trailing groups count as 0. Returns -1, 0, or 1.
    """
    def _groups(version):
        return [int(g) for g in _VERSION_GROUP_RE.findall(str(version or ""))]

    ga, gb = _groups(a), _groups(b)
    for x, y in zip(ga, gb):
        if x != y:
            return -1 if x < y else 1
    if len(ga) == len(gb):
        return 0
    longer, sign = (ga, 1) if len(ga) > len(gb) else (gb, -1)
    return sign if any(g != 0 for g in longer[min(len(ga), len(gb)):]) else 0


def redact_for_log(text):
    """Redact secret values from text before it is logged.

    Masks ``key=value`` / ``key: value`` pairs for token/password/secret
    style keys and ``Bearer``/``Basic`` auth headers. Config-file contents
    must be passed through this before logging — never log a config file
    verbatim (YTDLnis pitfall: template content containing tokens landed
    in download logs).
    """
    if not text:
        return ""
    text = str(text)
    # Bearer/Basic first: the key=value pass below would otherwise consume
    # the scheme word ("Authorization: Bearer") and leave the token behind.
    redacted = _BEARER_RE.sub(lambda m: "%s [REDACTED]" % m.group(1), text)
    return _SECRET_VALUE_RE.sub(lambda m: "%s%s[REDACTED]" % (m.group(1), m.group(2)), redacted)


class Component(object):
    """One versioned component: bundled copy, downloaded copy, pin."""

    def __init__(self, name, bundled_version="", bundled_path="",
                 downloaded_version=None, downloaded_sha256=None, pin=None):
        self.name = name
        self.bundled_version = bundled_version or ""
        self.bundled_path = bundled_path or ""
        self.downloaded_version = downloaded_version
        self.downloaded_sha256 = downloaded_sha256
        self.pin = pin  # None (auto) | "bundled" | "downloaded"

    def to_dict(self):
        return {
            "bundled_version": self.bundled_version,
            "bundled_path": self.bundled_path,
            "downloaded_version": self.downloaded_version,
            "downloaded_sha256": self.downloaded_sha256,
            "pin": self.pin,
        }

    @classmethod
    def from_dict(cls, name, raw):
        raw = raw or {}
        return cls(
            name,
            bundled_version=raw.get("bundled_version", ""),
            bundled_path=raw.get("bundled_path", ""),
            downloaded_version=raw.get("downloaded_version"),
            downloaded_sha256=raw.get("downloaded_sha256"),
            pin=raw.get("pin"),
        )

    def has_bundled(self):
        return bool(self.bundled_version or self.bundled_path)

    def has_downloaded(self):
        return bool(self.downloaded_version)


class ComponentRegistry(object):
    """The package registry: one orchestrator for Python/FFmpeg/yt-dlp.

    Resolution policy (YTDLnis shape, fresh implementation):
    - Explicit pin ``bundled`` always wins.
    - Explicit pin ``downloaded`` wins when a downloaded copy exists;
      when it does not, the stale choice is dropped and bundled wins.
    - Auto (no pin): the newer of bundled/downloaded wins; a tie goes
      to the downloaded copy.
    """

    def __init__(self, root):
        self.root = os.path.abspath(root)
        self.state_path = os.path.join(self.root, _STATE_FILENAME)
        self._components = {}
        self._load()

    # -- state ---------------------------------------------------------

    def _default_state(self):
        return {
            "schema_version": SCHEMA_VERSION,
            "components": {
                name: Component(
                    name, bundled_version=DEFAULT_BUNDLED_VERSIONS.get(name, "")
                ).to_dict()
                for name in KNOWN_COMPONENTS
            },
        }

    def _load(self):
        try:
            with open(self.state_path, "r", encoding="utf-8") as fh:
                raw = json.load(fh)
        except (OSError, ValueError):
            raw = self._default_state()
        if not isinstance(raw, dict) or raw.get("schema_version") != SCHEMA_VERSION:
            raw = self._default_state()
        entries = raw.get("components") or {}
        if not isinstance(entries, dict):
            entries = {}
        for name in KNOWN_COMPONENTS:
            self._components[name] = Component.from_dict(name, entries.get(name))
        for name, entry in entries.items():
            if name not in self._components and isinstance(entry, dict):
                self._components[name] = Component.from_dict(name, entry)

    def _save(self):
        os.makedirs(self.root, exist_ok=True)
        payload = {
            "schema_version": SCHEMA_VERSION,
            "components": {n: c.to_dict() for n, c in sorted(self._components.items())},
        }
        fd, tmp_path = tempfile.mkstemp(dir=self.root, prefix=".components-", suffix=".tmp")
        try:
            with os.fdopen(fd, "w", encoding="utf-8") as fh:
                json.dump(payload, fh, indent=2, sort_keys=True)
                fh.write("\n")
            os.replace(tmp_path, self.state_path)
        except BaseException:
            try:
                os.remove(tmp_path)
            except OSError:
                pass
            raise

    # -- registry ------------------------------------------------------

    def register(self, name, bundled_version="", bundled_path=""):
        """Register (or update the bundled side of) a component."""
        comp = self._components.get(name)
        if comp is None:
            comp = Component(name)
            self._components[name] = comp
        if bundled_version:
            comp.bundled_version = bundled_version
        if bundled_path:
            comp.bundled_path = bundled_path
        self._save()
        return comp

    def get(self, name):
        comp = self._components.get(name)
        if comp is None:
            raise ResolutionError("unknown component: %s" % name)
        return comp

    def component_names(self):
        return sorted(self._components)

    def downloaded_dir(self, name):
        return os.path.join(self.root, name)

    def set_pin(self, name, source):
        """Set the explicit user pin: None (auto), "bundled", "downloaded"."""
        if source not in (None, "bundled", "downloaded"):
            raise ValueError("pin must be None, 'bundled' or 'downloaded'")
        comp = self.get(name)
        comp.pin = source
        self._save()
        return comp

    # -- resolution ----------------------------------------------------

    def resolve(self, name):
        """Resolve one component -> (source, version, path).

        source is "bundled" or "downloaded". Raises ResolutionError when
        neither copy exists.
        """
        comp = self.get(name)
        downloaded_path = self.downloaded_dir(name)
        has_downloaded = comp.has_downloaded() and os.path.isdir(downloaded_path)
        has_bundled = comp.has_bundled()
        if comp.pin == "bundled":
            if not has_bundled:
                raise ResolutionError(
                    "component %s pinned to bundled but no bundled copy is registered" % name
                )
            return ("bundled", comp.bundled_version, comp.bundled_path)
        if comp.pin == "downloaded":
            if has_downloaded:
                return ("downloaded", comp.downloaded_version, downloaded_path)
            # Stale choice: the downloaded copy is gone, drop the pin.
            comp.pin = None
            self._save()
            if not has_bundled:
                raise ResolutionError(
                    "component %s pinned to downloaded but no copy exists" % name
                )
            return ("bundled", comp.bundled_version, comp.bundled_path)
        # Auto: newer wins, tie goes to downloaded.
        if has_downloaded and (not has_bundled or compare_versions(comp.downloaded_version, comp.bundled_version) >= 0):
            return ("downloaded", comp.downloaded_version, downloaded_path)
        if has_bundled:
            return ("bundled", comp.bundled_version, comp.bundled_path)
        if has_downloaded:
            return ("downloaded", comp.downloaded_version, downloaded_path)
        raise ResolutionError("no bundled or downloaded copy of %s" % name)

    def resolve_all(self):
        """Resolve every registered component; skips unresolvable ones."""
        resolved = {}
        for name in self.component_names():
            try:
                resolved[name] = self.resolve(name)
            except ResolutionError:
                continue
        return resolved

    # -- download + verify + install -----------------------------------

    def install_downloaded(self, name, url, expected_sha256, version, timeout=60):
        """Download, SHA-256 verify, then install a component copy.

        Fail closed: the expected hash must be a 64-hex SHA-256; the
        download runs over the default verified TLS context (certificate
        errors abort, never bypassed); the bytes are hashed while
        streaming to a temp file and only installed when the digest
        matches. On mismatch the temp file is deleted, the previous
        installed copy (if any) is untouched, and VerificationError is
        raised. Nothing unverified is ever installed.
        """
        comp = self.get(name)
        if not expected_sha256 or not _HEX_SHA256_RE.match(str(expected_sha256)):
            raise VerificationError(
                "component %s: expected SHA-256 must be 64 hex chars" % name
            )
        expected = str(expected_sha256).lower()
        tmp_dir = os.path.join(self.root, _TMP_DIRNAME)
        os.makedirs(tmp_dir, exist_ok=True)
        fd, tmp_path = tempfile.mkstemp(dir=tmp_dir, prefix="%s-" % name, suffix=".download")
        try:
            digest = hashlib.sha256()
            try:
                # Default SSL context: certificates verified, fail closed.
                context = ssl.create_default_context()
                request = urllib.request.Request(url, headers={"User-Agent": "sovereign-tagger-component-orchestrator"})
                with urllib.request.urlopen(request, timeout=timeout, context=context) as resp:
                    while True:
                        chunk = resp.read(1024 * 1024)
                        if not chunk:
                            break
                        digest.update(chunk)
                        os.write(fd, chunk)
            except (urllib.error.URLError, ssl.SSLError, OSError) as exc:
                raise ComponentError(
                    "component %s: download failed (%s)" % (name, exc)
                )
            finally:
                os.close(fd)
            if digest.hexdigest() != expected:
                raise VerificationError(
                    "component %s: SHA-256 mismatch for %s "
                    "(expected %s, got %s); refusing install"
                    % (name, url, expected, digest.hexdigest())
                )
            self._install_verified_file(name, tmp_path, version, expected)
            tmp_path = None
        finally:
            if tmp_path is not None:
                try:
                    os.remove(tmp_path)
                except OSError:
                    pass
        comp.downloaded_version = version
        comp.downloaded_sha256 = expected
        self._save()
        return self.resolve(name)

    def _install_verified_file(self, name, tmp_path, version, sha256_hex):
        """Move an already-verified download into place, atomically."""
        target_dir = self.downloaded_dir(name)
        staging_dir = os.path.join(self.root, _TMP_DIRNAME, "%s-staging" % name)
        if os.path.isdir(staging_dir):
            shutil.rmtree(staging_dir)
        os.makedirs(staging_dir)
        filename = os.path.basename(tmp_path)
        is_zip = filename.lower().endswith(".zip") or zipfile.is_zipfile(tmp_path)
        if is_zip:
            self._extract_zip_safely(tmp_path, staging_dir)
        else:
            shutil.copyfile(tmp_path, os.path.join(staging_dir, name))
        with open(os.path.join(staging_dir, "component.json"), "w", encoding="utf-8") as fh:
            json.dump(
                {"name": name, "version": version, "sha256": sha256_hex},
                fh, indent=2, sort_keys=True,
            )
        backup_dir = None
        if os.path.isdir(target_dir):
            backup_dir = os.path.join(self.root, _TMP_DIRNAME, "%s-backup" % name)
            if os.path.isdir(backup_dir):
                shutil.rmtree(backup_dir)
            os.rename(target_dir, backup_dir)
        try:
            os.rename(staging_dir, target_dir)
        except BaseException:
            if backup_dir is not None and os.path.isdir(backup_dir):
                os.rename(backup_dir, target_dir)
            raise
        if backup_dir is not None and os.path.isdir(backup_dir):
            shutil.rmtree(backup_dir)

    @staticmethod
    def _extract_zip_safely(zip_path, dest_dir):
        """Extract a zip with containment: no absolute paths, no '..'."""
        dest_abs = os.path.abspath(dest_dir)
        with zipfile.ZipFile(zip_path) as zf:
            for member in zf.infolist():
                target = os.path.abspath(os.path.join(dest_abs, member.filename))
                if not (target == dest_abs or target.startswith(dest_abs + os.sep)):
                    raise VerificationError(
                        "zip entry escapes component dir: %s" % member.filename
                    )
                if member.is_dir():
                    os.makedirs(target, exist_ok=True)
                else:
                    os.makedirs(os.path.dirname(target), exist_ok=True)
                    with zf.open(member) as src, open(target, "wb") as dst:
                        shutil.copyfileobj(src, dst)

    # -- rollback --------------------------------------------------------

    def rollback(self, name):
        """Clean rollback: remove the downloaded copy; bundled wins again.

        Returns True when a downloaded copy was removed, False when there
        was nothing to roll back. A stale "downloaded" pin is dropped.
        """
        comp = self.get(name)
        removed = False
        target_dir = self.downloaded_dir(name)
        if os.path.isdir(target_dir):
            shutil.rmtree(target_dir)
            removed = True
        if comp.downloaded_version is not None or comp.downloaded_sha256 is not None:
            removed = True
        comp.downloaded_version = None
        comp.downloaded_sha256 = None
        if comp.pin == "downloaded":
            comp.pin = None
        self._save()
        return removed

    # -- env builder -----------------------------------------------------

    def build_environment(self, base_env=None, tmp_dir=None):
        """Build the one synthetic environment for the resolved set.

        Mirrors the YTDLnis shape: a ``bin/`` dir first on PATH, an
        ``LD_LIBRARY_PATH`` assembled from each resolved component's lib
        dir, ``PYTHONHOME`` from the resolved Python component, ``TMPDIR``
        and ``SSL_CERT_FILE`` passed through (never pointed at a bypass).
        Returns a new dict; the caller's environment is not mutated.
        """
        env = dict(base_env if base_env is not None else os.environ)
        resolved = self.resolve_all()
        bin_dir = os.path.join(self.root, _BIN_DIRNAME)
        os.makedirs(bin_dir, exist_ok=True)
        path_entries = [bin_dir]
        if env.get("PATH"):
            path_entries.append(env["PATH"])
        env["PATH"] = os.pathsep.join(path_entries)
        lib_dirs = []
        for _name, (_source, _version, path) in resolved.items():
            if path and os.path.isdir(path):
                lib_dirs.append(path)
                lib_sub = os.path.join(path, "lib")
                if os.path.isdir(lib_sub):
                    lib_dirs.append(lib_sub)
        if lib_dirs:
            existing = env.get("LD_LIBRARY_PATH", "")
            env["LD_LIBRARY_PATH"] = os.pathsep.join(
                lib_dirs + ([existing] if existing else [])
            )
        python = resolved.get("python")
        if python is not None and python[2]:
            env["PYTHONHOME"] = python[2]
        env["TMPDIR"] = tmp_dir or os.path.join(self.root, _TMP_DIRNAME)
        os.makedirs(env["TMPDIR"], exist_ok=True)
        # SSL_CERT_FILE is passed through untouched when the caller set it;
        # it is never set here, and never pointed at a bypass.
        return env

    def refresh_bin_links(self):
        """Best-effort symlinks for resolved component executables in bin/.

        Each downloaded component dir may hold an executable named after
        the component; link it into ``bin/`` so the env PATH finds it by
        name. Failures (read-only fs, no symlink support) are swallowed:
        the env builder still works, only the convenience links are missing.
        """
        bin_dir = os.path.join(self.root, _BIN_DIRNAME)
        os.makedirs(bin_dir, exist_ok=True)
        for name in self.component_names():
            try:
                source, _version, path = self.resolve(name)
            except ResolutionError:
                continue
            if source != "downloaded" or not path:
                continue
            candidate = os.path.join(path, name)
            if not os.path.isfile(candidate):
                continue
            link = os.path.join(bin_dir, name)
            try:
                if os.path.islink(link) or os.path.exists(link):
                    os.remove(link)
                os.symlink(candidate, link)
            except OSError:
                continue

    # -- status (thin seam for the future Dart surface) ------------------

    def status(self):
        """JSON-able summary of every component: source, versions, pin."""
        out = {}
        for name in self.component_names():
            comp = self.get(name)
            try:
                source, version, _path = self.resolve(name)
            except ResolutionError:
                source, version = "unresolved", ""
            out[name] = {
                "source": source,
                "version": version,
                "bundled_version": comp.bundled_version,
                "downloaded_version": comp.downloaded_version,
                "downloaded_sha256": comp.downloaded_sha256,
                "pin": comp.pin,
            }
        return out


class ProcessRegistry(object):
    """One registry for spawned component processes, keyed by id.

    Kill semantics follow the YTDLnis shape: the id is removed from the
    registry *first*, so the running work treats the exit as a
    cancellation, and then the whole process tree is destroyed (process
    group kill when the child was started in its own session).
    """

    def __init__(self):
        self._lock = threading.Lock()
        self._procs = {}

    def spawn(self, process_id, argv, env=None, cwd=None):
        """Start a process in its own session and register it by id."""
        proc = subprocess.Popen(
            argv, env=env, cwd=cwd,
            start_new_session=True,
            stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
        )
        with self._lock:
            self._procs[process_id] = proc
        return proc

    def register(self, process_id, proc):
        with self._lock:
            self._procs[process_id] = proc

    def get(self, process_id):
        with self._lock:
            return self._procs.get(process_id)

    def ids(self):
        with self._lock:
            return sorted(self._procs)

    def kill(self, process_id, grace_seconds=2.0):
        """Remove-then-destroy: unregister first, then kill the tree.

        Returns True when a live process was killed, False when the id
        was unknown or the process had already exited.
        """
        with self._lock:
            proc = self._procs.pop(process_id, None)
        if proc is None:
            return False
        if proc.poll() is not None:
            return False
        killed = False
        try:
            if os.name == "posix":
                try:
                    os.killpg(proc.pid, signal.SIGTERM)
                    killed = True
                except (OSError, ProcessLookupError):
                    proc.terminate()
                    killed = True
            else:
                proc.terminate()
                killed = True
        except (OSError, ProcessLookupError):
            killed = False
        try:
            proc.wait(timeout=grace_seconds)
        except subprocess.TimeoutExpired:
            try:
                if os.name == "posix":
                    os.killpg(proc.pid, signal.SIGKILL)
                else:
                    proc.kill()
            except (OSError, ProcessLookupError):
                pass
            try:
                proc.wait(timeout=grace_seconds)
            except subprocess.TimeoutExpired:
                pass
        for stream in (getattr(proc, "stdout", None), getattr(proc, "stderr", None)):
            try:
                if stream is not None:
                    stream.close()
            except Exception:
                pass
        return killed

    def kill_all(self):
        """Kill every registered process; returns the ids that were live."""
        with self._lock:
            ids = sorted(self._procs)
        return [pid for pid in ids if self.kill(pid)]
