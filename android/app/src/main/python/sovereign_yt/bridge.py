# ============================================================
# As Above, So Below. As Within, So Without.
# The Future Dictates the Past and the Past is Always Present.
# ============================================================

import yt_dlp
import ctypes
import json
import os
import re
import shlex
import shutil
import threading
import urllib.request
import uuid

active_jobs = {}

USER_AGENT = "Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0 Mobile Safari/537.36"


def _best_thumbnail(info):
    thumbs = info.get("thumbnails") or []
    if not isinstance(thumbs, list):
        thumbs = []
    ranked = sorted(
        [t for t in thumbs if isinstance(t, dict) and t.get("url")],
        key=lambda t: (t.get("preference") or 0, (t.get("width") or 0) * (t.get("height") or 0)),
        reverse=True,
    )
    if ranked:
        return ranked[0]["url"]
    return info.get("thumbnail") or ""


def _info_block(info):
    if not info:
        return {}
    artists = info.get("artists") or []
    artist = info.get("artist") or (", ".join(artists) if artists else "") or info.get("creator") or ""
    upload = info.get("upload_date") or ""
    genres = info.get("genres")
    if isinstance(genres, str):
        genre = genres
    elif isinstance(genres, (list, tuple)) and genres:
        genre = genres[0]
    else:
        genre = info.get("genre") or ""
    return {
        "id": info.get("id", ""),
        "title": info.get("title", ""),
        "track": info.get("track") or "",
        "artist": artist,
        "album": info.get("album") or "",
        "album_artist": info.get("album_artist") or "",
        "track_number": str(info.get("track_number") or ""),
        "release_year": str(info.get("release_year") or (upload[:4] if upload else "")),
        "genre": genre,
        "uploader": info.get("uploader") or "",
        "channel": info.get("channel") or info.get("uploader") or "",
        "duration": info.get("duration") or 0,
        "thumbnail": _best_thumbnail(info),
        "webpage_url": info.get("webpage_url") or info.get("original_url") or "",
        "extractor": info.get("extractor_key") or info.get("extractor") or "",
    }


def _base_opts(cookiefile=None):
    opts = {
        "quiet": True,
        "no_warnings": True,
        "noprogress": True,
        "extractor_retries": 3,
        "fragment_retries": 3,
        "concurrent_fragments": 4,
    }
    if cookiefile:
        opts["cookiefile"] = cookiefile
    return opts


_FFMPEGKIT = {"lib": None, "version": "", "error": "", "patched": False, "argvApi": None}

_FFMPEGKIT_SESSION_TIMEOUT = 300

_FFMPEGKIT_LIB_NAMES = ("libffmpegkit.so", "ffmpegkit.so")


def _ffmpegkit_args(argv, *, is_ffprobe=False):
    args = [str(part) for part in argv[1:]]
    if is_ffprobe and "-print_format" in args and "json" in args:
        args = ["-v", "quiet"] + args
    if not is_ffprobe:
        args = ["-nostdin", "-hide_banner"] + args
    return args


def _load_ffmpegkit_library():
    """Load libffmpegkit.so and bind the FFmpegKit C API.

    `ffmpeg_kit_extended_flutter` is an FFI package: it ships the native
    library only and exposes no Java FFmpegKit classes, so Chaquopy reaches it
    through ctypes rather than the JVM. The Dart side loads the same library
    with dart:ffi and owns `ffmpeg_kit_initialize()`.
    """
    if _FFMPEGKIT["lib"] is not None:
        return _FFMPEGKIT["lib"]
    lib = None
    last_error = ""
    for name in _FFMPEGKIT_LIB_NAMES:
        try:
            lib = ctypes.CDLL(name)
            break
        except OSError as exc:
            last_error = str(exc)
    if lib is None:
        _FFMPEGKIT["error"] = "library not found: %s" % (last_error or "unknown")
        return None
    try:
        lib.ffmpeg_kit_execute.argtypes = [ctypes.c_char_p]
        lib.ffmpeg_kit_execute.restype = ctypes.c_void_p
        lib.ffprobe_kit_execute.argtypes = [ctypes.c_char_p]
        lib.ffprobe_kit_execute.restype = ctypes.c_void_p
        lib.ffmpeg_kit_session_get_return_code.argtypes = [ctypes.c_void_p]
        lib.ffmpeg_kit_session_get_return_code.restype = ctypes.c_int64
        lib.ffmpeg_kit_session_get_output.argtypes = [ctypes.c_void_p]
        lib.ffmpeg_kit_session_get_output.restype = ctypes.c_char_p
        lib.ffmpeg_kit_session_get_logs_as_string.argtypes = [ctypes.c_void_p]
        lib.ffmpeg_kit_session_get_logs_as_string.restype = ctypes.c_char_p
        lib.ffmpeg_kit_config_get_ffmpeg_version.argtypes = []
        lib.ffmpeg_kit_config_get_ffmpeg_version.restype = ctypes.c_char_p
        for name in ("ffmpeg_kit_close_session", "ffprobe_kit_close_session"):
            closer = getattr(lib, name, None)
            if closer is not None:
                closer.argtypes = [ctypes.c_void_p]
                closer.restype = None
    except AttributeError as exc:
        _FFMPEGKIT["error"] = "symbol missing: %s" % exc
        return None
    try:
        _FFMPEGKIT["argvApi"] = {
            "ffmpeg": (
                lib.ffmpeg_kit_create_session_from_argv,
                lib.ffmpeg_kit_session_execute,
            ),
            "ffprobe": (
                lib.ffprobe_kit_create_session_from_argv,
                lib.ffprobe_kit_session_execute,
            ),
        }
        for create, _ in _FFMPEGKIT["argvApi"].values():
            create.argtypes = [ctypes.c_int, ctypes.POINTER(ctypes.c_char_p)]
            create.restype = ctypes.c_void_p
        for _, execute in _FFMPEGKIT["argvApi"].values():
            execute.argtypes = [ctypes.c_void_p]
            execute.restype = None
    except AttributeError:
        _FFMPEGKIT["argvApi"] = None
    _FFMPEGKIT["lib"] = lib
    try:
        version_ptr = lib.ffmpeg_kit_config_get_ffmpeg_version()
        if version_ptr:
            _FFMPEGKIT["version"] = version_ptr.decode("utf-8", "replace")
    except Exception:
        pass
    return lib


def _ffmpegkit_command(argv):
    return " ".join(shlex.quote(str(a)) for a in argv)


def _ffmpegkit_exec_once(argv):
    lib = _load_ffmpegkit_library()
    if lib is None:
        raise OSError(
            "FFmpegKit native library unavailable: %s" % _FFMPEGKIT["error"]
        )
    prog = os.path.basename(str(argv[0]))
    args = _ffmpegkit_args(argv, is_ffprobe=prog == "ffprobe")
    api = (_FFMPEGKIT.get("argvApi") or {}).get(prog)
    handle = None
    try:
        if api:
            encoded_args = [arg.encode("utf-8") for arg in args]
            native_argv = (ctypes.c_char_p * len(encoded_args))(*encoded_args)
            create, execute = api
            handle = create(len(encoded_args), native_argv)
            if handle:
                execute(handle)
        else:
            encoded = _ffmpegkit_command(args).encode("utf-8")
            handle = (
                lib.ffprobe_kit_execute(encoded)
                if prog == "ffprobe"
                else lib.ffmpeg_kit_execute(encoded)
            )
        if not handle:
            raise OSError("FFmpegKit returned no session handle")
        rc = int(lib.ffmpeg_kit_session_get_return_code(handle))
        output_ptr = lib.ffmpeg_kit_session_get_output(handle)
        output = output_ptr.decode("utf-8", "replace") if output_ptr else ""
        return output, (0 if rc == 0 else 1), rc
    finally:
        try:
            name = "ffprobe_kit_close_session" if prog == "ffprobe" else "ffmpeg_kit_close_session"
            closer = getattr(lib, name, None)
            if handle and closer is not None:
                closer(handle)
        except Exception:
            pass


def _ffmpegkit_exec_full(argv, timeout=None):
    if timeout is None:
        return _ffmpegkit_exec_once(argv)
    result = {}

    def _run():
        try:
            result["value"] = _ffmpegkit_exec_once(argv)
        except BaseException as exc:
            result["error"] = exc

    worker = threading.Thread(target=_run, daemon=True)
    worker.start()
    worker.join(timeout)
    if worker.is_alive():
        raise TimeoutError(
            "FFmpegKit session timed out after %s seconds; session abandoned "
            "(FFmpegKit has no async-cancel from the ctypes side, so the "
            "in-process session cannot be killed)" % timeout
        )
    if "error" in result:
        raise result["error"]
    return result["value"]


def _ffmpegkit_exec(argv, timeout=None):
    output, status, _rc = _ffmpegkit_exec_full(argv, timeout=timeout)
    return output, status


def _install_ffmpegkit_backend():
    if _FFMPEGKIT["patched"]:
        return True
    lib = _load_ffmpegkit_library()
    if lib is None:
        return False
    out, rc = _ffmpegkit_exec(["ffmpeg", "-version"])
    if rc != 0 or "version" not in (out or "").lower():
        _FFMPEGKIT["error"] = "ffmpeg -version failed (rc=%d): %s" % (
            rc,
            (out or "")[:200],
        )
        return False
    orig_run = yt_dlp.utils.Popen.run

    @classmethod
    def _patched_run(cls, *args, **kwargs):
        cmd = args[0] if args else None
        if isinstance(cmd, (list, tuple)) and cmd:
            prog = os.path.basename(str(cmd[0]))
            if prog in ("ffmpeg", "ffprobe"):
                text_mode = bool(
                    kwargs.get("text")
                    or kwargs.get("encoding")
                    or kwargs.get("errors")
                    or kwargs.get("universal_newlines")
                )
                out, _status, rc = _ffmpegkit_exec_full(
                    [str(c) for c in cmd], timeout=_FFMPEGKIT_SESSION_TIMEOUT
                )
                if text_mode:
                    return out, out, rc
                encoded = out.encode("utf-8", "replace")
                return encoded, encoded, rc
        return orig_run(*args, **kwargs)

    yt_dlp.utils.Popen.run = _patched_run
    _FFMPEGKIT["patched"] = True
    return True


def _ffmpeg_available():
    if shutil.which("ffmpeg") is not None:
        return True
    return _install_ffmpegkit_backend()


def capabilities():
    try:
        version = getattr(yt_dlp.version, "__version__", "")
    except Exception:
        version = ""
    backend = _install_ffmpegkit_backend()
    overlay_state = {}
    try:
        from sovereign_yt import overlay_bootstrap
        overlay_state = overlay_bootstrap.get_runtime_status()
    except Exception:
        overlay_state = {}
    report = {
        "status": "success",
        "ffmpeg": _ffmpeg_available(),
        "ffmpegkit": backend,
        "ffmpegkit_version": _FFMPEGKIT["version"] if backend else "",
        "ytdlp": version,
        "ytdlp_source": overlay_state.get("active_source", "bundled"),
        "ytdlp_bundled": overlay_state.get("bundled_version", version),
        "ytdlp_pending": overlay_state.get("pending_version") or "",
        "ytdlp_restart_required": bool(overlay_state.get("restart_required", False)),
    }
    if not backend and _FFMPEGKIT["error"]:
        report["ffmpegkit_error"] = _FFMPEGKIT["error"]
    return json.dumps(report)


_EXTRACTOR_CACHE = None

_SITE_FAMILY = {
    "Youtube": "YOUTUBE",
    "Soundcloud": "SOUNDCLOUD",
    "Bandcamp": "BANDCAMP",
    "Vimeo": "VIMEO",
    "Twitter": "X",
    "Reddit": "REDDIT",
    "Facebook": "FACEBOOK",
    "Generic": "DIRECT LINK",
}


def _site_label(key):
    if not key:
        return "UNKNOWN"
    if key in _SITE_FAMILY:
        return _SITE_FAMILY[key]
    for prefix, label in _SITE_FAMILY.items():
        if key.startswith(prefix):
            return label
    return key.upper()


def _extractor_list():
    global _EXTRACTOR_CACHE
    if _EXTRACTOR_CACHE is None:
        from yt_dlp.extractor import gen_extractors
        _EXTRACTOR_CACHE = list(gen_extractors())
    return _EXTRACTOR_CACHE


def identify_url(url):
    try:
        target = (url or "").strip()
        if not target.startswith("http"):
            return json.dumps({"status": "success", "site": "UNKNOWN", "extractor": "", "is_url": False})
        for ie in _extractor_list():
            try:
                if ie.suitable(target):
                    key = ie.ie_key()
                    return json.dumps({"status": "success", "site": _site_label(key), "extractor": key, "is_url": True})
            except Exception:
                continue
        return json.dumps({"status": "success", "site": "UNKNOWN", "extractor": "", "is_url": True})
    except Exception as e:
        return json.dumps({"status": "error", "message": str(e)})


def _run_cancellable(job_id, work):
    outcome = {}

    def target():
        try:
            outcome["value"] = work()
        except BaseException as exc:
            outcome["error"] = exc

    worker = threading.Thread(target=target, daemon=True)
    worker.start()
    while worker.is_alive():
        worker.join(timeout=0.2)
        if not active_jobs.get(job_id, False):
            return None
    if not active_jobs.get(job_id, False):
        return None
    if "error" in outcome:
        raise outcome["error"]
    if "value" not in outcome:
        raise RuntimeError("cancellable worker exited without a result")
    return outcome["value"]


def _clamp_search_limit(limit):
    try:
        value = int(limit)
    except (TypeError, ValueError):
        return 15
    return max(1, min(50, value))


def search_media(query, source, limit=15, cookiefile=None, job_id=None):
    job_id = job_id or uuid.uuid4().hex
    active_jobs[job_id] = True
    try:
        result = _run_cancellable(job_id, lambda: _search_media_impl(query, source, _clamp_search_limit(limit), cookiefile))
        if result is None:
            return json.dumps({"status": "canceled", "jobId": job_id})
        return result
    finally:
        active_jobs.pop(job_id, None)


def _search_media_impl(query, source, limit=15, cookiefile=None):
    try:
        opts = _base_opts(cookiefile)
        opts["extract_flat"] = True
        if source == "soundcloud":
            target = f"scsearch{limit}:{query}"
        else:
            target = f"ytsearch{limit}:{query}"
        with yt_dlp.YoutubeDL(opts) as ydl:
            info = ydl.extract_info(target, download=False)
            results = []
            for e in (info.get("entries") or [])[:limit]:
                if not isinstance(e, dict):
                    continue
                url = e.get("url") or e.get("webpage_url") or ""
                if url and not url.startswith("http") and e.get("id") and source != "soundcloud":
                    url = f"https://www.youtube.com/watch?v={e['id']}"
                try:
                    duration = int(e.get("duration") or 0)
                except (TypeError, ValueError):
                    try:
                        duration = int(float(e.get("duration")))
                    except (TypeError, ValueError):
                        continue
                results.append({
                    "title": e.get("title") or "Unknown",
                    "uploader": e.get("uploader") or e.get("channel") or ", ".join(e.get("artists") or []) or "Unknown",
                    "duration": duration,
                    "url": url,
                    "thumbnail": _best_thumbnail(e),
                })
            return json.dumps({"status": "success", "results": results})
    except Exception as e:
        return json.dumps({"status": "error", "message": str(e)})


def get_available_formats(url, cookiefile=None, job_id=None):
    job_id = job_id or uuid.uuid4().hex
    active_jobs[job_id] = True
    try:
        result = _run_cancellable(job_id, lambda: _get_available_formats_impl(url, cookiefile))
        if result is None:
            return json.dumps({"status": "canceled", "jobId": job_id})
        return result
    finally:
        active_jobs.pop(job_id, None)


def _get_available_formats_impl(url, cookiefile=None):
    try:
        opts = _base_opts(cookiefile)
        opts["extract_flat"] = "in_playlist"
        opts["noplaylist"] = True
        with yt_dlp.YoutubeDL(opts) as ydl:
            info = ydl.extract_info(url, download=False)

            if info.get("_type") == "playlist" or "entries" in info:
                entries = [e for e in (info.get("entries") or []) if e]
                return json.dumps({
                    "status": "success",
                    "is_playlist": True,
                    "title": info.get("title", "Unknown Playlist"),
                    "track_count": len(entries),
                    "formats": [],
                })

            formats = info.get("formats") or []
            if not isinstance(formats, list):
                formats = []
            parsed_formats = []
            for f in formats:
                if not isinstance(f, dict):
                    continue
                if f.get("ext") == "mhtml":
                    continue
                if f.get("vcodec") == "none" and f.get("acodec") == "none":
                    continue
                parsed_formats.append({
                    "format_id": f.get("format_id"),
                    "ext": f.get("ext"),
                    "resolution": f.get("resolution") or ("audio only" if f.get("vcodec") == "none" else "unknown"),
                    "filesize": f.get("filesize") or f.get("filesize_approx"),
                    "vcodec": f.get("vcodec"),
                    "acodec": f.get("acodec"),
                    "abr": f.get("abr"),
                    "vbr": f.get("vbr"),
                    "format_note": f.get("format_note", ""),
                })

            return json.dumps({
                "status": "success",
                "is_playlist": False,
                "title": info.get("title", "Unknown Title"),
                "info": _info_block(info),
                "formats": parsed_formats,
            })
    except Exception as e:
        return json.dumps({"status": "error", "message": str(e)})


def cancel(job_id):
    if job_id in active_jobs:
        active_jobs[job_id] = False
        return json.dumps({"status": "success", "jobId": job_id})
    return json.dumps({"status": "error", "message": "No active job", "jobId": job_id})


def fetch_thumbnail(url, out_path):
    try:
        req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
        with urllib.request.urlopen(req, timeout=15) as resp:
            data = resp.read(10 * 1024 * 1024)
        if len(data) < 256:
            raise ValueError("Thumbnail payload too small")
        with open(out_path, "wb") as fh:
            fh.write(data)
        return json.dumps({"status": "success", "path": out_path})
    except Exception as e:
        return json.dumps({"status": "error", "message": str(e)})


def _requested_path(ydl, info):
    req = info.get("requested_downloads") or []
    if req and req[0].get("filepath"):
        return req[0]["filepath"]
    return ydl.prepare_filename(info)


def download(url, options_json, job_id, out_dir, progress_callback):
    try:
        active_jobs[job_id] = True
        options = json.loads(options_json)
        format_id = options.get("formatId", "best")
        allow_playlist = bool(options.get("playlist", False))
        notes = []
        ffmpeg_ok = _ffmpeg_available()

        def create_hook(label):
            def hook(d):
                if not active_jobs.get(job_id, False):
                    raise Exception("CANCELED_BY_USER")
                if d["status"] == "downloading":
                    total = d.get("total_bytes") or d.get("total_bytes_estimate") or 0
                    downloaded = d.get("downloaded_bytes", 0)
                    percent = (downloaded / total) if total > 0 else 0
                    filename = d.get("filename", "")
                    info = d.get("info_dict") or {}
                    payload = {
                        "jobId": job_id,
                        "status": "downloading",
                        "stage": label,
                        "percent": percent,
                        "speed": d.get("speed") or 0,
                        "eta": d.get("eta") or 0,
                        "current_file": info.get("title") or (os.path.basename(filename) if filename else ""),
                        "playlist_index": info.get("playlist_index") or 0,
                        "playlist_count": info.get("n_entries") or info.get("playlist_count") or 0,
                    }
                    progress_callback.invoke(json.dumps(payload))
            return hook

        def _note_postprocess_cancel():
            if active_jobs.get(job_id) is False:
                notes.append(
                    "cancel requested during postprocessing — finishing current file op."
                )

        def opts(fmt, template, label):
            o = _base_opts()
            o.update({
                "format": fmt,
                "outtmpl": os.path.join(out_dir, template),
                "progress_hooks": [create_hook(label)],
                "noplaylist": not allow_playlist,
            })
            o["extractor_args"] = {"youtube": {"player_skip": ["configs"]}}
            if options.get("playlistItems"):
                o["playlist_items"] = str(options["playlistItems"])
            if options.get("playlistReverse"):
                o["playlistreverse"] = True
            if options.get("cookiefile"):
                o["cookiefile"] = str(options["cookiefile"])
            if options.get("embedSubs"):
                o["writesubtitles"] = True
                o["writeautomaticsub"] = False
                o["subtitleslangs"] = [str(options.get("subLang") or "en")]
                if ffmpeg_ok:
                    o["embedsubtitles"] = True
                else:
                    notes.append("Subtitles saved as sidecar file (no ffmpeg to embed).")
            if options.get("embedChapters"):
                if ffmpeg_ok:
                    o["embedchapters"] = True
                else:
                    notes.append("Chapters not embedded (no ffmpeg on device).")
            if options.get("embedMetadata"):
                if ffmpeg_ok:
                    o["embedmetadata"] = True
                else:
                    notes.append("Metadata not embedded (no ffmpeg on device).")
            if options.get("embedThumbnail"):
                if ffmpeg_ok:
                    o["embedthumbnail"] = True
                else:
                    notes.append("Thumbnail not embedded (no ffmpeg on device).")
            sb = str(options.get("sponsorblock") or "off")
            if sb in ("mark", "remove"):
                if ffmpeg_ok:
                    o["sponsorblock_mark" if sb == "mark" else "sponsorblock_remove"] = ["sponsor", "intro", "outro"]
                else:
                    notes.append("SponsorBlock skipped (no ffmpeg on device).")
            return o

        if "+" in format_id:
            vid_fmt, aud_fmt = format_id.split("+", 1)
            with yt_dlp.YoutubeDL(opts(vid_fmt, f"{job_id}_v.%(ext)s", "video")) as ydl:
                info_v = ydl.extract_info(url, download=True)
                _note_postprocess_cancel()
                video_file = _requested_path(ydl, info_v)
            try:
                with yt_dlp.YoutubeDL(opts(aud_fmt, f"{job_id}_a.%(ext)s", "audio")) as ydl:
                    info_a = ydl.extract_info(url, download=True)
                    _note_postprocess_cancel()
                    audio_file = _requested_path(ydl, info_a)
            except Exception:
                if video_file and os.path.exists(video_file):
                    try:
                        os.remove(video_file)
                    except Exception:
                        pass
                raise
            progress_callback.invoke(json.dumps({
                "jobId": job_id,
                "status": "finished",
                "filePath": video_file,
                "audioPath": audio_file,
                "isSplit": True,
                "isPlaylist": False,
                "notes": notes,
                "info": _info_block(info_v),
            }))
        else:
            template = f"{job_id}_%(playlist_index|0)s_%(id)s.%(ext)s"
            with yt_dlp.YoutubeDL(opts(format_id, template, "single")) as ydl:
                info = ydl.extract_info(url, download=True)
                _note_postprocess_cancel()
                entries = [e for e in (info.get("entries") or []) if e] if (info.get("_type") == "playlist" or "entries" in info) else None
                if entries is not None:
                    items = []
                    errors = []
                    for e in entries:
                        entry = e if isinstance(e, dict) else {}
                        failure = {"title": entry.get("title") or ""}
                        if entry.get("playlist_index") is not None:
                            failure["playlist_index"] = entry.get("playlist_index")
                        try:
                            path = _requested_path(ydl, e)
                        except Exception as exc:
                            failure["error"] = str(exc)
                            errors.append(failure)
                            continue
                        if path and os.path.exists(path):
                            items.append({"filePath": path, "info": _info_block(e)})
                        else:
                            failure["error"] = "downloaded file not found: %s" % (path or "")
                            errors.append(failure)
                    progress_callback.invoke(json.dumps({
                        "jobId": job_id,
                        "status": "finished",
                        "filePath": out_dir,
                        "items": items,
                        "errors": errors,
                        "isSplit": False,
                        "isPlaylist": True,
                        "notes": notes,
                        "info": {"title": info.get("title", "")},
                    }))
                else:
                    progress_callback.invoke(json.dumps({
                        "jobId": job_id,
                        "status": "finished",
                        "filePath": _requested_path(ydl, info),
                        "isSplit": False,
                        "isPlaylist": False,
                        "notes": notes,
                        "info": _info_block(info),
                    }))

        active_jobs.pop(job_id, None)
        return json.dumps({"status": "success", "jobId": job_id})

    except Exception as e:
        canceled = active_jobs.get(job_id) is False or "CANCELED_BY_USER" in str(e)
        active_jobs.pop(job_id, None)
        if canceled:
            for name in os.listdir(out_dir):
                if name.startswith(job_id):
                    try:
                        os.remove(os.path.join(out_dir, name))
                    except Exception:
                        pass
            return json.dumps({"status": "canceled", "jobId": job_id})
        return json.dumps({"status": "error", "message": str(e), "jobId": job_id})
