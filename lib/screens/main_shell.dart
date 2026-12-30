// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:convert';
import 'dart:io';
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:just_audio/just_audio.dart';
import 'package:audio_service/audio_service.dart' as audioservice;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import '../core/audio_handler.dart';
import '../core/cloud_cache.dart';
import '../core/cloud_download.dart';
import '../core/cloud_pcloud.dart';
import '../core/cloud_source.dart';
import '../core/ffmpeg_executor.dart';
import '../core/frame_telemetry.dart';
import '../core/forge_request.dart';
import '../core/memory_pressure.dart';
import '../core/model_lifecycle.dart';
import '../core/playback_fx.dart';
import '../core/playlists.dart';
import '../core/storage_client.dart';
import '../core/tag_io.dart';
import '../services/sentinel_store.dart';
import '../tabs/tab_grabber.dart';
import '../tabs/tab_forge.dart';
import '../tabs/tab_pipeline.dart';
import '../tabs/tab_workbench.dart';
import '../tabs/tab_player.dart';
import '../tabs/tab_library.dart';
import '../widgets/animated_tab_stack.dart';
import '../widgets/cyber_backdrop.dart';
import '../widgets/cyber_nav_bar.dart';
import '../widgets/machine_rain.dart';
import '../widgets/ghost_avatar.dart';
import '../widgets/ghost_chat_overlay.dart';
import '../core/sfx.dart';
import '../core/ghost_settings.dart';
import '../core/ghost_memory.dart';
import '../core/qualified_play_counter.dart';
import 'settings_screen.dart';

class SovereignState {
  static final ValueNotifier<ForgeRequest?> pendingForge = ValueNotifier<ForgeRequest?>(null);
  static final ValueNotifier<String?> pendingGrabberUrl = ValueNotifier<String?>(null);
  static final ValueNotifier<int> currentTab = ValueNotifier<int>(0);
  static final ValueNotifier<int> cloudViewRequest = ValueNotifier<int>(0);
  static final ValueNotifier<Color> accentColor = ValueNotifier<Color>(const Color(0xFFFF003C));
  static final ValueNotifier<int> pendingRecoveriesCount = ValueNotifier<int>(0);

  static void sendToForge(ForgeRequest request) {
    pendingForge.value = request;
    currentTab.value = 1;
  }

  static final List<ForgeRequest> forgeQueue = <ForgeRequest>[];

  static void queueToForge(List<ForgeRequest> requests) {
    if (requests.isEmpty) return;
    forgeQueue.addAll(requests);
    if (pendingForge.value == null) {
      pendingForge.value = forgeQueue.removeAt(0);
    }
  }
}

bool heavyOperationActive() =>
    TabWorkbench.processingNotifier.value ||
    FFmpegExecutor.isBusy ||
    ModelLifecycle.instance.state.value.isBusy;

enum PlaybackRepeat { off, all, one }

class TrackInfo {
  final String title;
  final String artist;
  final String album;
  final String? uri;
  final int durationMs;
  const TrackInfo({required this.title, this.artist = '', this.album = '', this.uri, this.durationMs = 0});
}

class AudioService {
  static final AudioPlayer player = _createPlayer();

  static AudioPlayer _createPlayer() {
    try {
      return AudioPlayer(audioPipeline: PlaybackFx.createPipeline(), handleInterruptions: false);
    } catch (e) {
      debugPrint('SOVEREIGN PLAYBACK: effects pipeline rejected ($e) - falling back to default sink');
      return AudioPlayer(handleInterruptions: false);
    }
  }

  static void dbg(String msg) => debugPrint('SOVEREIGN PLAYBACK: $msg');

  static final ValueNotifier<VideoPlayerController?> videoController = ValueNotifier<VideoPlayerController?>(null);

  static final ValueNotifier<String> currentTitle = ValueNotifier<String>("NO AUDIO LOADED");
  static final ValueNotifier<String> currentArtist = ValueNotifier<String>("[ System Idle. Tap To Mount Media. ]");
  static final ValueNotifier<String> currentLyrics = ValueNotifier<String>("");
  static final ValueNotifier<bool> hasMedia = ValueNotifier<bool>(false);
  static final ValueNotifier<bool> isVideo = ValueNotifier<bool>(false);
  static final ValueNotifier<Image?> coverArtImage = ValueNotifier<Image?>(null);

  static final ValueNotifier<List<File>> playlist = ValueNotifier<List<File>>([]);
  static final ValueNotifier<int> currentIndex = ValueNotifier<int>(-1);

  static final ValueNotifier<PlaybackRepeat> repeatMode = ValueNotifier<PlaybackRepeat>(PlaybackRepeat.off);
  static final ValueNotifier<bool> isShuffle = ValueNotifier<bool>(false);

  static final ValueNotifier<int> sleepTimerMinutes = ValueNotifier<int>(0);
  static final ValueNotifier<bool> sleepAtEndOfTrack = ValueNotifier<bool>(false);
  // Opt-in, default OFF: resume when a headset/Bluetooth route reconnects,
  // only if the disconnect itself paused playback (spec §4.4).
  static final ValueNotifier<bool> autoResumeOnReconnect = ValueNotifier<bool>(false);

  static void setAutoResumeOnReconnect(bool enabled) {
    autoResumeOnReconnect.value = enabled;
    SharedPreferences.getInstance().then((prefs) {
      prefs.setBool('auto_resume_reconnect', enabled);
    });
  }
  // Glenn's headset mapping, default ON: 1 press play/pause, 2 previous,
  // 3 next, counted in SovereignAudioHandler.click (audio_service never
  // surfaces decoded multi-clicks). OFF restores immediate play/pause.
  static final ValueNotifier<bool> multiPressMapping = ValueNotifier<bool>(true);

  static void setMultiPressMapping(bool enabled) {
    multiPressMapping.value = enabled;
    SharedPreferences.getInstance().then((prefs) {
      prefs.setBool('headset_multi_press_mapping', enabled);
    });
  }
  static final ValueNotifier<double> speedFactor = ValueNotifier<double>(1.0);
  static final ValueNotifier<int> infoRevision = ValueNotifier<int>(0);
  static final Map<String, TrackInfo> _info = {};
  static final ValueNotifier<String> cloudStatus = ValueNotifier<String>('');
  static final Map<String, CloudEntry> _cloudByPath = <String, CloudEntry>{};
  static String _cloudRefetchPath = '';
  static final Map<String, Future<TrackInfo>> _infoInFlight = {};

  static Timer? sleepTimer;
  static DateTime? _sleepDeadline;
  static bool _wantPlaying = false;
  static bool get wantPlaying => _wantPlaying;
  static int _loadToken = 0;
  static String _loadedKey = "";
  static DateTime _lastPersist = DateTime.fromMillisecondsSinceEpoch(0);
  static final QualifiedPlayCounter _playCounter = QualifiedPlayCounter();
  static String _artCacheKey = "";
  static SovereignAudioHandler? _audioHandler;
  static SovereignAudioHandler? get audioHandler => _audioHandler;
  static bool _globalListenerInitialized = false;

  @visibleForTesting
  static bool get globalListenerInitialized => _globalListenerInitialized;

  @visibleForTesting
  static void resetGlobalListenerForTest() {
    _globalListenerInitialized = false;
  }
  static const MethodChannel _widgetChannel = MethodChannel('com.sovereign.tagger/widget');
  static const EventChannel _headsetRouteChannel = EventChannel('com.sovereign.tagger/headset_route');
  static const EventChannel _shortcutChannel = EventChannel('com.sovereign.tagger/shortcut');
  static const Set<String> videoExtensions = {'mp4', 'mkv', 'webm', 'mov'};
  static const Set<String> mediaExtensions = {'mp3', 'flac', 'm4a', 'aac', 'wav', 'ogg', 'opus', 'mp4', 'mkv', 'webm', 'mov'};

  static bool _isVideoPath(String path) => videoExtensions.contains(path.split('.').last.toLowerCase());

  static bool get isPlaying => isVideo.value ? (videoController.value?.value.isPlaying ?? false) : player.playing;

  static TrackInfo? infoFor(String path) => _info[path];

  static void registerInfo(String path, TrackInfo info) {
    _info[path] = info;
  }

  static Future<TrackInfo> ensureInfo(String path) {
    final existing = _info[path];
    if (existing != null) return Future.value(existing);
    return _infoInFlight.putIfAbsent(path, () => _loadInfo(path).whenComplete(() => _infoInFlight.remove(path)));
  }

  static Future<TrackInfo> _loadInfo(String path) async {
    final name = path.split('/').last;
    if (_isVideoPath(path)) {
      final info = TrackInfo(title: name.contains('.') ? name.substring(0, name.lastIndexOf('.')) : name);
      _info[path] = info;
      return info;
    }
    final tags = await TagIO.read(path, withArtwork: false);
    final info = TrackInfo(
      title: (tags['TITLE'] ?? '').isNotEmpty ? tags['TITLE']! : (name.contains('.') ? name.substring(0, name.lastIndexOf('.')) : name),
      artist: tags['ARTIST'] ?? '',
      album: tags['ALBUM'] ?? '',
      durationMs: int.tryParse(tags['DURATION_MS'] ?? '') ?? 0,
    );
    _info[path] = info;
    infoRevision.value++;
    return info;
  }

  static Future<void> _queueLock = Future.value();
  static Future<T> _withQueueLock<T>(Future<T> Function() action) async {
    final prev = _queueLock;
    final completer = Completer<void>();
    _queueLock = completer.future;
    await prev;
    try {
      return await action();
    } finally {
      completer.complete();
    }
  }

  static void setSleepTimer(int minutes) {
    sleepTimer?.cancel();
    sleepTimer = null;
    _sleepDeadline = null;
    sleepAtEndOfTrack.value = false;
    PlaybackFx.setSleepFactor(1.0);
    sleepTimerMinutes.value = minutes;
    if (minutes <= 0) return;
    _sleepDeadline = DateTime.now().add(Duration(minutes: minutes));
    sleepTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      final deadline = _sleepDeadline;
      if (deadline == null) return;
      final remaining = deadline.difference(DateTime.now());
      sleepTimerMinutes.value = remaining.inSeconds <= 0 ? 0 : (remaining.inSeconds / 60).ceil();
      if (remaining.inSeconds <= 20) PlaybackFx.setSleepFactor(remaining.inMilliseconds / 20000);
      if (remaining <= Duration.zero) {
        sleepTimer?.cancel();
        sleepTimer = null;
        _sleepDeadline = null;
        pause().then((_) => PlaybackFx.setSleepFactor(1.0));
      }
    });
  }

  static void setSleepAtEndOfTrack(bool enabled) {
    setSleepTimer(0);
    sleepAtEndOfTrack.value = enabled;
  }

  static void cycleSleepTimer() {
    if (sleepAtEndOfTrack.value) {
      setSleepTimer(0);
      return;
    }
    const steps = [15, 30, 45, 60];
    for (final step in steps) {
      if (sleepTimerMinutes.value < step) {
        setSleepTimer(step);
        return;
      }
    }
    setSleepAtEndOfTrack(true);
  }

  static String? get _currentPath {
    final idx = currentIndex.value;
    if (idx < 0 || idx >= playlist.value.length) return null;
    return playlist.value[idx].path;
  }

  static Future<void> initializeGlobalListener() async {
    if (_globalListenerInitialized) return;
    await PlaybackFx.init(player);

    player.errorStream.listen(_onPlayerError);

    player.processingStateStream.listen((s) {
      dbg('processingState -> $s (idx=${player.currentIndex} playing=${player.playing} volume=${player.volume})');
    });

    player.sequenceStateStream.listen((sequenceState) {
      final seqEmpty = sequenceState.sequence.isEmpty;
      if (seqEmpty && playlist.value.isEmpty) {
        hasMedia.value = false;
      } else if (!seqEmpty && currentIndex.value >= 0) {
        hasMedia.value = true;
      }
    });

    player.currentIndexStream.listen((index) {
      if (index != null && index >= 0 && index < playlist.value.length) {
        _ensureLoaded(index);
      }
    });

    player.positionDiscontinuityStream.listen((d) {
      if (d.reason == PositionDiscontinuityReason.autoAdvance && sleepAtEndOfTrack.value) {
        sleepAtEndOfTrack.value = false;
        pause();
      }
    });

    player.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed && !isVideo.value) {
        if (player.hasNext) return;
        _wantPlaying = false;
        player.pause();
        final idx = currentIndex.value;
        if (idx >= 0 && idx < playlist.value.length) {
          player.seek(Duration.zero, index: idx);
        }
        if (sleepAtEndOfTrack.value) sleepAtEndOfTrack.value = false;
      }
      if (!state.playing) _persistPosition();
      _audioHandler?.refreshState();
      _pushWidget();
    });

    repeatMode.addListener(() {
      _audioHandler?.refreshState();
      if (isVideo.value && videoController.value != null) {
        videoController.value!.setLooping(repeatMode.value == PlaybackRepeat.one);
      }
      switch (repeatMode.value) {
        case PlaybackRepeat.off:
          player.setLoopMode(LoopMode.off);
          break;
        case PlaybackRepeat.all:
          player.setLoopMode(LoopMode.all);
          break;
        case PlaybackRepeat.one:
          player.setLoopMode(LoopMode.one);
          break;
      }
    });

    isShuffle.addListener(() async {
      _audioHandler?.refreshState();
      if (isShuffle.value) await player.shuffle();
      await player.setShuffleModeEnabled(isShuffle.value);
    });

    PlaylistStore.favorites.addListener(() {
      _audioHandler?.refreshState();
    });

    player.positionStream.listen((pos) {
      if (!player.playing) return;
      final now = DateTime.now();
      if (now.difference(_lastPersist) > const Duration(seconds: 5)) _persistPosition();
      final idx = currentIndex.value;
      if (pos > const Duration(seconds: 30) && idx >= 0 && idx < playlist.value.length) {
        final path = playlist.value[idx].path;
        if (_playCounter.record(path: path, position: pos, playing: player.playing)) {
          PlaylistStore.recordPlay(path);
          final info = _info[path];
          final fileName = path.split('/').last;
          unawaited(GhostMemory.recordPlay(
            path: path,
            title: info?.title ?? (fileName.contains('.') ? fileName.substring(0, fileName.lastIndexOf('.')) : fileName),
            artist: info?.artist ?? '',
          ));
        }
      }
    });

    speedFactor.addListener(() {
      player.setSpeed(speedFactor.value);
    });
    _globalListenerInitialized = true;

    SharedPreferences.getInstance().then((prefs) {
      final saved = prefs.getDouble('playback_speed');
      if (saved != null && saved > 0) speedFactor.value = saved;
      autoResumeOnReconnect.value = prefs.getBool('auto_resume_reconnect') ?? false;
      multiPressMapping.value = prefs.getBool('headset_multi_press_mapping') ?? true;
    });

    _headsetRouteChannel.receiveBroadcastStream().listen((event) {
      if (event == 'added') _audioHandler?.handleRouteDeviceAdded();
    }, onError: (Object e) => dbg('headset route stream error: $e'));

    _shortcutChannel.receiveBroadcastStream().listen((event) {
      handleShortcut(event.toString());
    }, onError: (Object e) => dbg('shortcut stream error: $e'));

    await restorePersistedQueue();
  }

  static Future<void> _ensureLoaded(int index) async {
    if (index < 0 || index >= playlist.value.length) return;
    final key = playlist.value[index].path;
    if (key == _loadedKey) {
      currentIndex.value = index;
      return;
    }
    await _onIndexChanged(index);
  }

  static Future<void> _onIndexChanged(int index) async {
    final token = ++_loadToken;
    _loadedKey = playlist.value[index].path;
    currentIndex.value = index;
    final path = playlist.value[index].path;
    final info = _info[path];
    currentTitle.value = info?.title ?? path.split('/').last;
    currentArtist.value = info?.artist.isNotEmpty == true ? info!.artist : "MOUNTING PAYLOAD...";
    currentLyrics.value = "";
    coverArtImage.value = null;
    hasMedia.value = true;
    _playCounter.loaded(path);
    if (_cloudRefetchPath.isNotEmpty && _cloudRefetchPath != path) _cloudRefetchPath = "";

    if (_isVideoPath(path)) {
      isVideo.value = true;
      currentArtist.value = "[ VIDEO STREAM ]";
      if (player.playing) await player.pause();
      WakelockPlus.enable();
      final old = videoController.value;
      videoController.value = null;
      await old?.dispose();
      final vc = VideoPlayerController.file(File(path));
      try {
        await vc.initialize();
      } catch (_) {
        await vc.dispose();
        return;
      }
      if (token != _loadToken) {
        await vc.dispose();
        return;
      }
      await vc.setLooping(repeatMode.value == PlaybackRepeat.one);
      await vc.setPlaybackSpeed(speedFactor.value);
      var finished = false;
      vc.addListener(() {
        if (!vc.value.isInitialized || finished) return;
        if (repeatMode.value == PlaybackRepeat.one) return;
        if (vc.value.duration > Duration.zero && vc.value.position >= vc.value.duration) {
          finished = true;
          nextTrack();
        }
      });
      videoController.value = vc;
      if (_wantPlaying) await vc.play();
      _updateHandlerItem(path, currentTitle.value, "", null);
    } else {
      isVideo.value = false;
      WakelockPlus.disable();
      final old = videoController.value;
      videoController.value = null;
      await old?.dispose();
      if (_wantPlaying && !player.playing) _firePlay();
      if (!isCloudPath(path)) await _readTags(path, token);
    }
    _persistPosition();
    _pushWidget();
  }

  static Future<void> initAudioHandler() async {
    if (_audioHandler != null) return;
    try {
      _audioHandler = await audioservice.AudioService.init(
        builder: () => SovereignAudioHandler(
          player,
          TransportCallbacks(
            play: resume,
            pause: pause,
            stop: stopPlayer,
            next: () async => nextTrack(),
            previous: () async => prevTrack(),
            seek: seek,
            skipToIndex: playIndex,
            isPlaying: () => isPlaying,
            wantPlaying: () => wantPlaying,
            repeatMode: () => repeatMode.value.name,
            setRepeatMode: (mode) async {
              for (final value in PlaybackRepeat.values) {
                if (value.name == mode) repeatMode.value = value;
              }
            },
            isShuffle: () => isShuffle.value,
            setShuffle: (enabled) async => isShuffle.value = enabled,
            isFavorite: () {
              final path = _currentPath;
              return path != null && PlaylistStore.isFavorite(path);
            },
            toggleFavorite: () async {
              final path = _currentPath;
              if (path != null) PlaylistStore.toggleFavorite(path);
            },
            cycleSleep: () async => cycleSleepTimer(),
            autoResumeEnabled: () => autoResumeOnReconnect.value,
            multiPressMappingEnabled: () => multiPressMapping.value,
          ),
        ),
        config: const audioservice.AudioServiceConfig(
          androidNotificationChannelId: 'com.sovereign.tagger.audio',
          androidNotificationChannelName: 'Sovereign Tagger',
          androidNotificationOngoing: true,
          androidStopForegroundOnPause: true,
          androidNotificationIcon: 'mipmap/ic_launcher',
        ),
      );
      await _syncHandlerQueue();
      dbg('audio handler ready');
    } catch (e) {
      dbg('audio handler INIT FAILED (lockscreen/widget control will be dead): $e');
    }
  }

  static Future<void> _syncHandlerQueue() async {
    final h = _audioHandler;
    if (h == null) return;
    try {
      final items = playlist.value.map((f) {
        final info = _info[f.path];
        return SovereignAudioHandler.buildItem(
          f.path,
          title: info?.title,
          artist: info?.artist,
          album: info?.album,
          duration: (info?.durationMs ?? 0) > 0 ? Duration(milliseconds: info!.durationMs) : null,
        );
      }).toList();
      await h.syncQueue(items);
    } catch (_) {}
  }

  static void _updateHandlerItem(String path, String title, String artist, Uri? artUri, {String? album}) {
    final h = _audioHandler;
    if (h == null) return;
    try {
      h.updateNowPlaying(SovereignAudioHandler.buildItem(path, title: title, artist: artist, album: album, artUri: artUri, duration: player.duration));
    } catch (_) {}
  }

  static void _pushWidget() {
    try {
      _widgetChannel.invokeMethod('update', {
        'title': hasMedia.value ? currentTitle.value : '',
        'artist': hasMedia.value ? currentArtist.value : '',
        'playing': isPlaying,
      });
    } catch (_) {}
  }

  static bool isCloudPath(String path) => path.startsWith('pcloud://');

  static String cloudPathFor(String fileId) => 'pcloud://$fileId';

  static CloudEntry? cloudEntryFor(String path) => _cloudByPath[path];

  static void registerCloudEntries(List<CloudEntry> entries) {
    for (final entry in entries) {
      final path = cloudPathFor(entry.id);
      _cloudByPath[path] = entry;
      _info[path] = TrackInfo(title: CloudDownload.displayName(entry.name), artist: 'pCloud', album: '');
    }
  }

  static Future<Set<String>> _queuedCloudCachePaths() async {
    final paths = <String>{};
    for (final file in playlist.value) {
      if (!isCloudPath(file.path)) continue;
      final entry = _cloudByPath[file.path];
      if (entry == null) continue;
      paths.add(await CloudCache.pathFor(entry.id, entry.name));
    }
    return paths;
  }

  static Future<AudioSource?> _sourceFor(File f) async {
    if (!isCloudPath(f.path)) return _taggedSource(f);
    final entry = _cloudByPath[f.path];
    if (entry == null) {
      cloudStatus.value = 'UNKNOWN CLOUD TRACK — SKIPPED.';
      return null;
    }
    if (CloudDownload.downloadByDefault) {
      final cached = await CloudCache.get(entry.id, entry.name);
      if (cached != null) return AudioSource.uri(Uri.file(cached.path), tag: f.path);
      try {
        final protected = await _queuedCloudCachePaths();
        final saved = await CloudDownload.downloadForOffline(entry, protectedCachePaths: protected);
        return AudioSource.uri(Uri.file(saved.path), tag: f.path);
      } catch (_) {
        cloudStatus.value = "COULDN'T FETCH ${entry.name} FROM PCLOUD — SKIPPED.";
        return null;
      }
    }
    final uri = await PCloudProvider.instance.resolveStreamUri(entry.id);
    if (uri == null) {
      cloudStatus.value = "COULDN'T REACH PCLOUD — SKIPPED ${entry.name}.";
      return null;
    }
    return AudioSource.uri(uri, tag: f.path);
  }

  static Future<({List<AudioSource> sources, List<File> files})> _resolveSources(List<File> files) async {
    final sources = <AudioSource>[];
    final kept = <File>[];
    for (final file in files) {
      final source = await _sourceFor(file);
      if (source == null) continue;
      sources.add(source);
      kept.add(file);
    }
    return (sources: sources, files: kept);
  }

  static Future<bool> playCloudEntries(List<CloudEntry> entries, {int startIndex = 0, bool shuffle = false}) async {
    if (entries.isEmpty) return false;
    final ordered = List<CloudEntry>.from(entries);
    if (shuffle) ordered.shuffle();
    registerCloudEntries(ordered);
    final files = ordered.map((e) => File(cloudPathFor(e.id))).toList();
    return replacePlaylist(files, startIndex: shuffle ? 0 : startIndex, autoplay: true);
  }

  static Future<void> addCloudEntriesToQueue(List<CloudEntry> entries, {bool next = false}) async {
    if (entries.isEmpty) return;
    registerCloudEntries(entries);
    final files = entries.map((e) => File(cloudPathFor(e.id))).toList();
    if (next) {
      for (final file in files.reversed) {
        await playNext(file);
      }
    } else {
      await addAllToQueue(files);
    }
  }

  static Future<void> _onPlayerError(Object e) async {
    dbg('PLAYER ERROR STREAM: $e');
    final idx = player.currentIndex ?? currentIndex.value;
    if (idx < 0 || idx >= playlist.value.length) return;
    final path = playlist.value[idx].path;
    if (!isCloudPath(path)) return;
    final entry = _cloudByPath[path];
    if (entry == null) return;
    if (_cloudRefetchPath == path) {
      _cloudRefetchPath = '';
      cloudStatus.value = "COULDN'T REACH PCLOUD — SKIPPED ${entry.name}.";
      nextTrack();
      return;
    }
    _cloudRefetchPath = path;
    final uri = await PCloudProvider.instance.resolveStreamUri(entry.id);
    if (uri == null) {
      _cloudRefetchPath = '';
      cloudStatus.value = "COULDN'T REACH PCLOUD — SKIPPED ${entry.name}.";
      nextTrack();
      return;
    }
    await _withQueueLock(() async {
      try {
        await player.removeAudioSourceAt(idx);
        await player.insertAudioSource(idx, AudioSource.uri(uri, tag: path));
        await player.seek(Duration.zero, index: idx);
        if (_wantPlaying) _firePlay();
      } catch (_) {
        cloudStatus.value = "COULDN'T REACH PCLOUD — SKIPPED ${entry.name}.";
        nextTrack();
      }
    });
  }

  static AudioSource _taggedSource(File f) => AudioSource.uri(Uri.file(f.path), tag: f.path);

  static Future<bool> _loadSources(List<AudioSource> sources, int index, Duration position) async {
    try {
      await player.setAudioSources(sources, initialIndex: index, initialPosition: position);
      dbg('setAudioSources OK: ${sources.length} source(s), start=$index pos=${position.inMilliseconds}ms state=${player.processingState}');
      return true;
    } catch (e) {
      dbg('setAudioSources FAILED: $e');
      return false;
    }
  }

  static Future<bool> replacePlaylist(List<File> files, {int startIndex = 0, Duration startPosition = Duration.zero, bool autoplay = false}) async {
    return _withQueueLock(() async {
      _wantPlaying = autoplay;
      final resolved = await _resolveSources(files);
      playlist.value = resolved.files;
      final sources = resolved.sources;
      var loaded = true;
      if (resolved.files.isNotEmpty) {
        final idx = startIndex.clamp(0, resolved.files.length - 1);
        _loadedKey = "";
        loaded = await _loadSources(sources, idx, startPosition);
        if (loaded) await _ensureLoaded(idx);
        if (loaded && autoplay && !_isVideoPath(resolved.files[idx].path)) _firePlay();
      } else {
        await player.clearAudioSources();
        currentIndex.value = -1;
      }
      if (loaded) _persistQueue();
      await _syncHandlerQueue();
      return loaded;
    });
  }

  static Future<bool> playFiles(List<File> files, {int startIndex = 0}) => replacePlaylist(files, startIndex: startIndex, autoplay: true);

  static Future<void> playNext(File file) async {
    return _withQueueLock(() async {
      final source = await _sourceFor(file);
      if (source == null) return;
      final currentList = List<File>.from(playlist.value);
      if (currentList.isEmpty) {
        playlist.value = [file];
        _loadedKey = "";
        await _loadSources([source], 0, Duration.zero);
        await _ensureLoaded(0);
        _persistQueue();
        await _syncHandlerQueue();
        return;
      }
      final insertIdx = (currentIndex.value + 1).clamp(0, currentList.length);
      currentList.insert(insertIdx, file);
      playlist.value = currentList;
      await player.insertAudioSource(insertIdx, source);
      _persistQueue();
      await _syncHandlerQueue();
    });
  }

  static Future<void> addToQueue(File file) => addAllToQueue([file]);

  static Future<void> addAllToQueue(List<File> files) async {
    if (files.isEmpty) return;
    return _withQueueLock(() async {
      final resolved = await _resolveSources(files);
      if (resolved.files.isEmpty) return;
      final wasEmpty = playlist.value.isEmpty;
      playlist.value = [...playlist.value, ...resolved.files];
      if (wasEmpty) {
        _loadedKey = "";
        await _loadSources(resolved.sources, 0, Duration.zero);
        await _ensureLoaded(0);
      } else {
        await player.addAudioSources(resolved.sources);
      }
      _persistQueue();
      await _syncHandlerQueue();
    });
  }

  static Future<void> playNow(File file) async {
    final idx = playlist.value.indexWhere((f) => f.path == file.path);
    if (idx >= 0) {
      await playIndex(idx);
      return;
    }
    await playNext(file);
    final newIdx = playlist.value.indexWhere((f) => f.path == file.path);
    if (newIdx >= 0) await playIndex(newIdx);
  }

  static Future<void> replacePathInQueue(String oldPath, String newPath) async {
    if (oldPath.isEmpty || oldPath == newPath) return;
    PlaylistStore.replacePath(oldPath, newPath);
    final moved = _info.remove(oldPath);
    if (moved != null) _info[newPath] = moved;
    if (!playlist.value.any((f) => f.path == oldPath)) return;
    return _withQueueLock(() async {
      final list = List<File>.from(playlist.value);
      final cur = currentIndex.value;
      final wasPlaying = player.playing;
      final pos = player.position;
      for (var i = 0; i < list.length; i++) {
        if (list[i].path != oldPath) continue;
        list[i] = File(newPath);
        await player.removeAudioSourceAt(i);
        await player.insertAudioSource(i, _taggedSource(list[i]));
        if (i == cur) {
          playlist.value = List<File>.from(list);
          await player.seek(pos, index: i);
          _loadedKey = newPath;
          if (wasPlaying) player.play();
        }
      }
      playlist.value = list;
      _persistQueue();
      await _syncHandlerQueue();
    });
  }

  static Future<void> refreshNowPlaying() async {
    final idx = currentIndex.value;
    if (idx < 0 || idx >= playlist.value.length) return;
    final path = playlist.value[idx].path;
    if (isCloudPath(path)) {
      final entry = _cloudByPath[path];
      if (entry != null) {
        _info[path] = TrackInfo(title: CloudDownload.displayName(entry.name), artist: 'pCloud', album: '');
      }
      infoRevision.value++;
      return;
    }
    _info.remove(path);
    _artCacheKey = "";
    if (!_isVideoPath(path)) await _readTags(path, _loadToken);
    infoRevision.value++;
  }

  static Future<void> pickAndEnqueue() async {
    try {
      final pickedFiles = await FilePicker.pickFiles(type: FileType.any);
      if (pickedFiles.isEmpty) return;
      final files = pickedFiles.where((f) => f.path != null).map((f) => File(f.path!)).where((file) => mediaExtensions.contains(file.path.split('.').last.toLowerCase())).toList();
      await addAllToQueue(files);
    } catch (_) {}
  }

  static Future<void> moveAfterCurrent(int index) async {
    return _withQueueLock(() async {
      final cur = currentIndex.value;
      final n = playlist.value.length;
      if (index < 0 || index >= n || index == cur || index == cur + 1) return;

      final list = List<File>.from(playlist.value);
      final item = list.removeAt(index);
      final newCur = (index < cur) ? cur - 1 : cur;
      int insertAt = newCur + 1;
      if (insertAt > list.length) insertAt = list.length;
      list.insert(insertAt, item);
      playlist.value = list;
      currentIndex.value = newCur;

      await player.moveAudioSource(index, insertAt);
      _persistQueue();
      await _syncHandlerQueue();
    });
  }

  static Future<void> persistNow() => _persistPosition();

  static int _positionMs() => isVideo.value ? (videoController.value?.value.position.inMilliseconds ?? 0) : player.position.inMilliseconds;

  static Future<void> _persistQueue() async {
    _lastPersist = DateTime.now();
    try {
      final prefs = await SharedPreferences.getInstance();
      final paths = playlist.value.map((f) => f.path).where((p) => !isCloudPath(p)).toList();
      if (paths.isEmpty) {
        await prefs.remove('persist_queue');
        await prefs.remove('persist_queue_pos');
        return;
      }
      await prefs.setString('persist_queue', jsonEncode({'paths': paths}));
      await _persistPosition();
    } catch (_) {}
  }

  static Future<void> _persistPosition() async {
    _lastPersist = DateTime.now();
    try {
      if (playlist.value.isEmpty) return;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('persist_queue_pos', jsonEncode({'index': currentIndex.value, 'positionMs': _positionMs()}));
    } catch (_) {}
  }

  static Future<bool> restorePersistedQueue() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('persist_queue');
      if (raw == null || raw.isEmpty) return false;
      final data = jsonDecode(raw);
      final paths = (data['paths'] as List<dynamic>? ?? []).cast<String>();
      if (paths.isEmpty) return false;
      final posRaw = prefs.getString('persist_queue_pos');
      final pos = posRaw == null ? data : jsonDecode(posRaw);
      final files = <File>[];
      var idx = (pos['index'] as int?) ?? 0;
      for (var i = 0; i < paths.length; i++) {
        final f = File(paths[i]);
        if (f.existsSync()) {
          files.add(f);
        } else if (i < idx) {
          idx--;
        }
      }
      if (files.isEmpty) return false;
      if (idx < 0 || idx >= files.length) idx = 0;
      final posMs = (pos['positionMs'] as int?) ?? 0;
      await replacePlaylist(files, startIndex: idx, startPosition: Duration(milliseconds: posMs));
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> reorderPlaylist(int oldIndex, int newIndex) async {
    return _withQueueLock(() async {
      int adjustedNewIndex = newIndex;
      if (oldIndex < adjustedNewIndex) {
        adjustedNewIndex -= 1;
      }
      if (oldIndex == adjustedNewIndex) return;
      final currentList = List<File>.from(playlist.value);
      final item = currentList.removeAt(oldIndex);
      currentList.insert(adjustedNewIndex, item);
      final cur = currentIndex.value;
      int newCur = cur;
      if (oldIndex == cur) {
        newCur = adjustedNewIndex;
      } else if (oldIndex < cur && adjustedNewIndex >= cur) {
        newCur = cur - 1;
      } else if (oldIndex > cur && adjustedNewIndex <= cur) {
        newCur = cur + 1;
      }
      playlist.value = currentList;
      currentIndex.value = newCur;

      await player.moveAudioSource(oldIndex, adjustedNewIndex);
      _persistQueue();
      await _syncHandlerQueue();
    });
  }

  static Future<void> removeFromPlaylist(int index) async {
    return _withQueueLock(() async {
      if (index < 0 || index >= playlist.value.length) return;
      final currentList = List<File>.from(playlist.value);
      currentList.removeAt(index);
      final wasCurrent = currentIndex.value == index;
      playlist.value = currentList;
      await player.removeAudioSourceAt(index);

      if (currentList.isEmpty) {
        await _resetToIdle();
      } else if (wasCurrent) {
        final next = index < currentList.length ? index : index - 1;
        await player.seek(Duration.zero, index: next);
        if (_wantPlaying && !_isVideoPath(currentList[next].path)) _firePlay();
      } else if (currentIndex.value > index) {
        currentIndex.value -= 1;
      }
      _persistQueue();
      await _syncHandlerQueue();
    });
  }

  static Future<void> removePathsFromQueue(Set<String> paths) async {
    for (var i = playlist.value.length - 1; i >= 0; i--) {
      if (paths.contains(playlist.value[i].path)) await removeFromPlaylist(i);
    }
  }

  static Future<void> pickMultipleFiles() async {
    try {
      final pickedFiles = await FilePicker.pickFiles(type: FileType.any);
      if (pickedFiles.isNotEmpty) {
        final files = pickedFiles.where((f) => f.path != null).map((f) => File(f.path!)).where((file) => mediaExtensions.contains(file.path.split('.').last.toLowerCase())).toList();
        if (files.isNotEmpty) await playFiles(files);
      }
    } catch (_) {}
  }

  static Future<void> playIndex(int index) async {
    if (index < 0 || index >= playlist.value.length) return;
    _wantPlaying = true;
    final targetIsVideo = _isVideoPath(playlist.value[index].path);
    if (isVideo.value) await videoController.value?.pause();
    if (targetIsVideo && player.playing) await player.pause();
    hasMedia.value = true;
    try {
      if (index == currentIndex.value && player.currentIndex == index) {
        if (isVideo.value) {
          await videoController.value?.seekTo(Duration.zero);
          await videoController.value?.play();
        } else {
          await player.seek(Duration.zero, index: index);
          player.play();
        }
        return;
      }
      await player.seek(Duration.zero, index: index);
      if (!targetIsVideo) _firePlay();
      dbg('playIndex ok: idx=$index video=$targetIsVideo processing=${player.processingState} volume=${player.volume}');
    } catch (e) {
      dbg('playIndex FAILED: $e');
    }
  }

  static bool _notificationPermissionAsked = false;

  static Future<void> _ensureNotificationPermission() async {
    if (_notificationPermissionAsked) return;
    _notificationPermissionAsked = true;
    try {
      final status = await Permission.notification.status;
      if (status.isDenied) {
        await Permission.notification.request();
      }
    } catch (_) {}
  }

  static void _firePlay() {
    unawaited(_ensureNotificationPermission());
    unawaited(player.play().then((_) {
      dbg('play() future completed (track ended or stopped), playing=${player.playing}');
    }).catchError((Object e) {
      dbg('play() REJECTED: $e');
    }));
  }

  static Future<void> resume() async {
    _wantPlaying = true;
    if (isVideo.value && videoController.value != null) {
      await videoController.value!.play();
      _audioHandler?.refreshState();
      _pushWidget();
      return;
    }
    if (player.processingState == ProcessingState.completed) {
      final idx = currentIndex.value;
      if (idx >= 0 && idx < playlist.value.length) {
        await playIndex(idx);
        return;
      }
    }
    dbg('resume(): firing play, processing=${player.processingState} volume=${player.volume}');
    _firePlay();
  }

  static Future<void> pause() async {
    _wantPlaying = false;
    if (isVideo.value && videoController.value != null) {
      await videoController.value!.pause();
      _audioHandler?.refreshState();
      _pushWidget();
    }
    await player.pause();
    _persistPosition();
  }

  static Future<void> seek(Duration position) async {
    if (isVideo.value && videoController.value != null) {
      await videoController.value!.seekTo(position);
    } else {
      await player.seek(position);
    }
  }

  static void togglePlayPause() {
    isPlaying ? pause() : resume();
  }

  /// Launcher app shortcuts (res/xml/shortcuts.xml) via MainActivity.
  static void handleShortcut(String action) {
    dbg('shortcut: $action');
    switch (action) {
      case 'resume':
        if (playlist.value.isNotEmpty) resume();
        break;
      case 'shuffle_all':
        isShuffle.value = true;
        if (playlist.value.isNotEmpty) {
          playIndex(math.Random().nextInt(playlist.value.length));
        }
        break;
      case 'favorites':
        final files = PlaylistStore.favorites.value
            .where((path) => isCloudPath(path) || File(path).existsSync())
            .map((path) => File(path))
            .toList();
        if (files.isNotEmpty) playFiles(files);
        break;
      case 'sleep_30':
        setSleepTimer(30);
        break;
    }
  }

  static void nextTrack() {
    if (playlist.value.isEmpty) return;
    _wantPlaying = true;
    if (player.hasNext) {
      player.seekToNext().then((_) {
        final idx = player.currentIndex ?? 0;
        if (idx < playlist.value.length && !_isVideoPath(playlist.value[idx].path)) player.play();
      });
    } else {
      final first = player.effectiveIndices.firstOrNull ?? 0;
      _wantPlaying = false;
      player.pause();
      videoController.value?.pause();
      player.seek(Duration.zero, index: first);
    }
  }

  static void prevTrack() {
    if (playlist.value.isEmpty) return;
    if (isVideo.value && videoController.value != null) {
      if (videoController.value!.value.position > const Duration(seconds: 3)) {
        videoController.value!.seekTo(Duration.zero);
        return;
      }
    } else if (player.position > const Duration(seconds: 3)) {
      player.seek(Duration.zero);
      return;
    }
    if (player.hasPrevious) {
      _wantPlaying = true;
      player.seekToPrevious().then((_) {
        final idx = player.currentIndex ?? 0;
        if (idx < playlist.value.length && !_isVideoPath(playlist.value[idx].path)) player.play();
      });
    } else {
      seek(Duration.zero);
    }
  }

  static Future<void> stopPlayer() async {
    _wantPlaying = false;
    try {
      await player.pause();
      await player.seek(Duration.zero);
    } catch (_) {}
    await videoController.value?.pause();
    await videoController.value?.seekTo(Duration.zero);
    WakelockPlus.disable();
    _persistPosition();
    _pushWidget();
  }

  static Future<void> _resetToIdle() async {
    _wantPlaying = false;
    try {
      await player.stop();
    } catch (_) {}
    final old = videoController.value;
    videoController.value = null;
    await old?.dispose();
    WakelockPlus.disable();
    isVideo.value = false;
    currentTitle.value = "NO AUDIO LOADED";
    currentArtist.value = "[ System Idle. Tap To Mount Media. ]";
    currentLyrics.value = "";
    coverArtImage.value = null;
    hasMedia.value = false;
    currentIndex.value = -1;
    _loadedKey = "";
    _pushWidget();
  }

  static Future<void> clearPlaylist() async {
    await _withQueueLock(() async {
      playlist.value = [];
      await player.clearAudioSources();
      await _resetToIdle();
    });
    _persistQueue();
    await _syncHandlerQueue();
  }

  static Future<void> setPlaybackSpeed(double s) async {
    speedFactor.value = s;
    await videoController.value?.setPlaybackSpeed(s);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('playback_speed', s);
    } catch (_) {}
  }

  static const List<String> _folderArtNames = ['cover', 'folder', 'front', 'album', 'albumart'];
  static const List<String> _folderArtExts = ['jpg', 'jpeg', 'png'];

  static Future<Uint8List?> _resolveArtwork(String path, String embeddedBase64) async {
    if (embeddedBase64.isNotEmpty) {
      try {
        final bytes = base64Decode(embeddedBase64);
        if (await _isDecodable(bytes)) return bytes;
      } catch (_) {}
    }
    final extracted = await StorageClient.loadArtwork(Uri.file(path).toString(), size: 1024);
    if (extracted != null && extracted.isNotEmpty) return extracted;
    return _folderArt(path);
  }

  static Future<bool> _isDecodable(Uint8List bytes) async {
    try {
      final codec = await ui.instantiateImageCodec(bytes, targetWidth: 16);
      codec.dispose();
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<Uint8List?> _folderArt(String path) async {
    final slash = path.lastIndexOf('/');
    if (slash <= 0) return null;
    final dir = path.substring(0, slash);
    for (final name in _folderArtNames) {
      for (final ext in _folderArtExts) {
        final file = File('$dir/$name.$ext');
        try {
          if (await file.exists()) {
            final bytes = await file.readAsBytes();
            if (bytes.isNotEmpty && await _isDecodable(bytes)) return bytes;
          }
        } catch (_) {}
      }
    }
    return null;
  }

  static Future<Uri?> _artUriFor(String path, List<int> bytes) async {
    try {
      final key = "${path.hashCode}_${bytes.length}";
      final temp = await StorageClient.tempDir();
      final dir = Directory('$temp/art_cache');
      if (!dir.existsSync()) dir.createSync(recursive: true);
      final file = File('${dir.path}/$key.jpg');
      if (_artCacheKey != key) {
        for (final f in dir.listSync()) {
          if (f is File && f.path != file.path) {
            try {
              f.deleteSync();
            } catch (_) {}
          }
        }
        if (!file.existsSync()) await file.writeAsBytes(bytes, flush: true);
        _artCacheKey = key;
      }
      return Uri.file(file.path);
    } catch (_) {
      return null;
    }
  }

  static Future<void> _readTags(String path, int token) async {
    try {
      final tags = await TagIO.read(path);
      if (token != _loadToken) return;
      final name = path.split('/').last;
      final title = (tags["TITLE"]?.isNotEmpty ?? false) ? tags["TITLE"]! : (name.contains('.') ? name.substring(0, name.lastIndexOf('.')) : name);
      final artist = tags["ARTIST"] ?? "";
      currentTitle.value = title;
      currentArtist.value = artist.isNotEmpty ? artist : "[ UNKNOWN ARTIST ]";
      currentLyrics.value = tags["LYRICS"] ?? "";
      _info[path] = TrackInfo(title: title, artist: artist, album: tags['ALBUM'] ?? '', uri: _info[path]?.uri, durationMs: int.tryParse(tags['DURATION_MS'] ?? '') ?? 0);
      infoRevision.value++;
      PlaybackFx.applyTrackGain(tags);
      final bytes = await _resolveArtwork(path, tags["ARTWORK_BASE64"] ?? "");
      if (token != _loadToken) return;
      Uri? artUri;
      if (bytes != null) {
        coverArtImage.value = Image.memory(bytes, fit: BoxFit.contain, gaplessPlayback: true);
        artUri = await _artUriFor(path, bytes);
      }
      if (token != _loadToken) return;
      _updateHandlerItem(path, title, artist, artUri, album: tags['ALBUM']);
      _pushWidget();
    } catch (e) {
      if (token == _loadToken) currentArtist.value = "[ UNKNOWN AUDIO ]";
    }
  }

}

Future<void> flushForLifecycle(AppLifecycleState state) async {
  if (state == AppLifecycleState.paused ||
      state == AppLifecycleState.inactive ||
      state == AppLifecycleState.detached) {
    await AudioService.persistNow();
    await PlaylistStore.flushNow();
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  double? _miniDragPercent;
  StreamSubscription<String>? _shareSub;
  late final GlobalKey<GhostAvatarState> _ghostKey = GlobalKey<GhostAvatarState>();
  late final GhostAvatarController _ghostController = GhostAvatarController(_ghostKey);

  final List<Widget> _tabs = [
    const TabGrabber(),
    const TabForge(),
    const TabPipeline(),
    const TabWorkbench(),
    const TabLibrary(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    PlaylistStore.load();
    AudioService.initializeGlobalListener();
    AudioService.initAudioHandler();
    SentinelStore.isHeavyOperationActive = heavyOperationActive;
    SovereignState.currentTab.addListener(_onTabChanged);
    FrameTelemetry.instance.setSurfaceForTab(SovereignState.currentTab.value);
    _shareSub = StorageClient.sharedUrls.listen((url) {
      SovereignState.pendingGrabberUrl.value = url;
      SovereignState.currentTab.value = 0;
    }, onError: (Object error, StackTrace stackTrace) {
      debugPrint("MAIN_SHELL: share stream error: $error");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("ERR: Share link stream failed: $error", style: const TextStyle(fontFamily: 'ShareTechMono'))));
    });
    SharedPreferences.getInstance().then((prefs) async {
      await GhostSettings.load(prefs);
      if (!mounted) return;
      if (!GhostSettings.firstLaunchComplete.value && GhostSettings.visible.value) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _ghostController.materialize();
        });
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _shareSub?.cancel();
    SovereignState.currentTab.removeListener(_onTabChanged);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    unawaited(flushForLifecycle(state));
  }

  @override
  void didHaveMemoryPressure() {
    MemoryPressure.releaseCaches();
  }

  void _onTabChanged() {
    if (!mounted) return;
    FrameTelemetry.instance.setSurfaceForTab(SovereignState.currentTab.value);
    setState(() {});
  }

  void _openTheater() {
    Navigator.of(context).push(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (context) => const TheaterScreen(),
    ));
  }

  Widget _miniArt(Color themeColor) {
    return ValueListenableBuilder<Image?>(
      valueListenable: AudioService.coverArtImage,
      builder: (context, image, _) {
        return Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: Colors.black, border: Border.all(color: themeColor.withValues(alpha: 0.4)), borderRadius: BorderRadius.circular(4)),
          clipBehavior: Clip.antiAlias,
          child: image != null
              ? Hero(tag: 'now-playing-art', child: Image(image: image.image, fit: BoxFit.cover, gaplessPlayback: true))
              : Icon(Icons.keyboard_arrow_up, color: themeColor),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Color>(
      valueListenable: SovereignState.accentColor,
      builder: (context, themeColor, child) {
        return Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            title: Text(
              'SOVEREIGN TAGGER',
              style: TextStyle(fontFamily: 'ShareTechMono', color: themeColor, fontWeight: FontWeight.bold, letterSpacing: 1.5)
            ),
            backgroundColor: Colors.black,
            elevation: 0,
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1.0),
              child: Container(color: themeColor.withValues(alpha: 0.3), height: 1.0),
            ),
            actions: [
              ValueListenableBuilder<bool>(
                valueListenable: GhostSettings.visible,
                builder: (context, ghostVisible, _) {
                  return IconButton(
                    icon: Icon(ghostVisible ? Icons.auto_awesome : Icons.auto_awesome_outlined, color: ghostVisible ? themeColor : Colors.white24),
                    tooltip: ghostVisible ? "HIDE GHOST" : "SUMMON GHOST",
                    onPressed: () => GhostSettings.setVisible(!ghostVisible),
                  );
                },
              ),
              ValueListenableBuilder<int>(
                valueListenable: SovereignState.pendingRecoveriesCount,
                builder: (context, count, child) {
                  final btn = IconButton(
                    icon: Icon(Icons.settings, color: themeColor),
                    onPressed: () {
                      Navigator.push(context, MaterialPageRoute(builder: (context) => const SettingsScreen()));
                    },
                  );
                  if (count == 0) return btn;
                  return Badge(
                    label: Text(count < 0 ? '!' : count.toString(), style: const TextStyle(fontFamily: 'ShareTechMono', fontSize: 10, fontWeight: FontWeight.bold)),
                    backgroundColor: Colors.amberAccent,
                    textColor: Colors.black,
                    child: btn,
                  );
                },
              ),
            ],
          ),
          body: Stack(
            children: [
              Positioned.fill(
                child: ValueListenableBuilder<int>(
                  valueListenable: SovereignState.currentTab,
                  builder: (context, tab, _) {
                    final variant = switch (tab) {
                      0 => BackdropVariant.grabber,
                      1 => BackdropVariant.forge,
                      2 => BackdropVariant.pipeline,
                      3 => BackdropVariant.workbench,
                      4 => BackdropVariant.library,
                      _ => BackdropVariant.generic,
                    };
                    return CyberBackdrop(accentColor: themeColor, variant: variant);
                  },
                ),
              ),
              Column(
                children: [
                  ValueListenableBuilder<int>(
                    valueListenable: SovereignState.pendingRecoveriesCount,
                    builder: (context, count, _) {
                      if (count == 0) return const SizedBox.shrink();
                      return Material(
                        color: Colors.amberAccent.withValues(alpha: 0.15),
                        child: InkWell(
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const SettingsScreen())),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: const BoxDecoration(
                              border: Border(bottom: BorderSide(color: Colors.amberAccent, width: 1)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.warning_amber_rounded, color: Colors.amberAccent, size: 16),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    count < 0
                                        ? 'RECOVERY VAULT SCAN FAILED — STATUS UNKNOWN. TAP SETTINGS TO RETRY.'
                                        : 'CRASH RECOVERY: $count UNCOMMITTED MEDIA BACKUP(S) IN VAULT. TAP TO RESTORE.',
                                    style: const TextStyle(fontFamily: 'ShareTechMono', fontSize: 10, fontWeight: FontWeight.bold, color: Colors.amberAccent),
                                  ),
                                ),
                                const Icon(Icons.chevron_right, color: Colors.amberAccent, size: 16),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  Expanded(
                    child: AnimatedTabStack(
                      index: SovereignState.currentTab.value,
                      children: _tabs,
                    ),
                  ),
                  ValueListenableBuilder<bool>(
                    valueListenable: AudioService.hasMedia,
                    builder: (context, hasMedia, child) {
                      return GestureDetector(
                        onTap: _openTheater,
                        behavior: HitTestBehavior.opaque,
                        onHorizontalDragEnd: (details) {
                          if (details.primaryVelocity == null) return;
                          if (details.primaryVelocity! > 300) {
                            AudioService.prevTrack();
                          } else if (details.primaryVelocity! < -300) {
                            AudioService.nextTrack();
                          }
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.black,
                            border: Border(top: BorderSide(color: themeColor.withValues(alpha: 0.5))),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (hasMedia)
                                ValueListenableBuilder<bool>(
                                  valueListenable: AudioService.isVideo,
                                  builder: (context, isVideo, child) {
                                    if (isVideo) {
                                      return ValueListenableBuilder<VideoPlayerController?>(
                                        valueListenable: AudioService.videoController,
                                        builder: (context, controller, child) {
                                          if (controller == null) return const SizedBox(height: 16);
                                          return ValueListenableBuilder<VideoPlayerValue>(
                                            valueListenable: controller,
                                            builder: (context, value, child) {
                                              final position = value.position;
                                              final duration = value.duration;
                                              double progress = 0.0;
                                              if (duration.inMilliseconds > 0) {
                                                progress = (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);
                                              }
                                              return _buildMiniProgressBar(progress, duration, themeColor, (ms) => controller.seekTo(Duration(milliseconds: ms)));
                                            },
                                          );
                                        }
                                      );
                                    }
                                    return StreamBuilder<Duration>(
                                      stream: AudioService.player.positionStream,
                                      builder: (context, snapshot) {
                                        final position = snapshot.data ?? Duration.zero;
                                        final duration = AudioService.player.duration ?? Duration.zero;
                                        double progress = 0.0;
                                        if (duration.inMilliseconds > 0) {
                                          progress = (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);
                                        }
                                        return _buildMiniProgressBar(progress, duration, themeColor, (ms) => AudioService.player.seek(Duration(milliseconds: ms)));
                                      },
                                    );
                                  },
                                ),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                child: Row(
                                  children: [
                                    _miniArt(themeColor),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          ValueListenableBuilder<String>(
                                            valueListenable: AudioService.currentTitle,
                                            builder: (context, title, child) {
                                              return AutoScrollText(
                                                text: title,
                                                style: const TextStyle(fontFamily: 'ShareTechMono', fontWeight: FontWeight.bold, color: Colors.white),
                                                textAlign: TextAlign.left,
                                              );
                                            }
                                          ),
                                          ValueListenableBuilder<String>(
                                            valueListenable: AudioService.currentArtist,
                                            builder: (context, artist, child) {
                                              if (artist.isEmpty) return const SizedBox.shrink();
                                              return AutoScrollText(
                                                text: artist,
                                                style: TextStyle(fontFamily: 'ShareTechMono', fontSize: 12, color: themeColor),
                                                textAlign: TextAlign.left,
                                              );
                                            }
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (hasMedia) ...[
                                      const IconButton(
                                        icon: Icon(Icons.skip_previous, color: Colors.white70, size: 26),
                                        onPressed: AudioService.prevTrack,
                                      ),
                                      _MiniPlayButton(themeColor: themeColor),
                                      const IconButton(
                                        icon: Icon(Icons.skip_next, color: Colors.white70, size: 26),
                                        onPressed: AudioService.nextTrack,
                                      ),
                                    ] else ...[
                                      IconButton(
                                        icon: Icon(Icons.library_music, color: themeColor, size: 28),
                                        tooltip: "OPEN LIBRARY",
                                        onPressed: () => SovereignState.currentTab.value = 4,
                                      ),
                                      IconButton(
                                        icon: Icon(Icons.file_open, color: themeColor, size: 26),
                                        tooltip: "Load Files",
                                        onPressed: AudioService.pickMultipleFiles,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }
                  ),
                ],
              ),
              ValueListenableBuilder<bool>(
                valueListenable: GhostSettings.visible,
                builder: (context, visible, _) {
                  if (!visible) return const SizedBox.shrink();
                  return Positioned(
                    right: 16,
                    bottom: 100,
                    child: GhostChatOverlay(
                      accentColor: SovereignState.accentColor,
                      ghostController: _ghostController,
                      ghostKey: _ghostKey,
                    ),
                  );
                },
              ),
            ],
          ),
          bottomNavigationBar: CyberNavBar(
            index: SovereignState.currentTab.value,
            accent: themeColor,
            onTap: (index) {
              if (index != SovereignState.currentTab.value) Sfx.play(SfxId.whoosh);
              SovereignState.currentTab.value = index;
            },
            items: const [
              CyberNavItem(Icons.download, 'GRABBER'),
              CyberNavItem(Icons.edit_note, 'FORGE'),
              CyberNavItem(Icons.auto_awesome_motion, 'BATCH'),
              CyberNavItem(Icons.build, 'WORKBENCH'),
              CyberNavItem(Icons.library_music, 'LIBRARY'),
            ],
          ),
        );
      }
    );
  }

  Widget _buildMiniProgressBar(double progress, Duration duration, Color themeColor, Function(int) onSeek) {
    return LayoutBuilder(
      builder: (context, constraints) {
        void seekTo(Offset local) {
          final percent = (local.dx / constraints.maxWidth).clamp(0.0, 1.0);
          if (duration.inMilliseconds > 0) onSeek((duration.inMilliseconds * percent).round());
        }
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (details) => seekTo(details.localPosition),
          onHorizontalDragEnd: (details) {
            if (duration.inMilliseconds <= 0) return;
            final override = _miniDragPercent;
            if (override != null) {
              onSeek((duration.inMilliseconds * override).round());
              _miniDragPercent = null;
            }
          },
          onHorizontalDragUpdate: (details) {
            _miniDragPercent = (details.localPosition.dx / constraints.maxWidth).clamp(0.0, 1.0);
          },
          child: Container(
            height: 16,
            alignment: Alignment.bottomCenter,
            child: Container(
              height: 3,
              width: double.infinity,
              color: Colors.white12,
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: progress,
                child: Container(
                  decoration: BoxDecoration(
                    color: themeColor,
                    boxShadow: [
                      BoxShadow(color: themeColor, blurRadius: 4.0, spreadRadius: 1.0),
                    ]
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MiniPlayButton extends StatelessWidget {
  final Color themeColor;
  const _MiniPlayButton({required this.themeColor});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AudioService.isVideo,
      builder: (context, isVideo, _) {
        if (isVideo) {
          return ValueListenableBuilder<VideoPlayerController?>(
            valueListenable: AudioService.videoController,
            builder: (context, controller, _) {
              if (controller == null) return SizedBox(width: 48, height: 48, child: Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: themeColor))));
              return ValueListenableBuilder<VideoPlayerValue>(
                valueListenable: controller,
                builder: (context, value, _) => IconButton(
                  icon: Icon(value.isPlaying ? Icons.pause : Icons.play_arrow, color: themeColor, size: 32),
                  onPressed: AudioService.togglePlayPause,
                ),
              );
            },
          );
        }
        return StreamBuilder<PlayerState>(
          stream: AudioService.player.playerStateStream,
          builder: (context, snapshot) {
            final playing = snapshot.data?.playing ?? false;
            return IconButton(
              icon: Icon(playing ? Icons.pause : Icons.play_arrow, color: themeColor, size: 32),
              onPressed: AudioService.togglePlayPause,
            );
          },
        );
      },
    );
  }
}

class AutoScrollText extends StatefulWidget {
  final String text;
  final TextStyle style;
  final TextAlign textAlign;

  const AutoScrollText({
    super.key,
    required this.text,
    required this.style,
    this.textAlign = TextAlign.center,
  });

  @override
  State<AutoScrollText> createState() => _AutoScrollTextState();
}

class _AutoScrollTextState extends State<AutoScrollText> {
  late ScrollController _scrollController;
  bool _isScrolling = false;
  int _scrollId = 0;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _startScrollCycle();
  }

  @override
  void didUpdateWidget(AutoScrollText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _scrollId++;
      _isScrolling = false;
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
      _startScrollCycle();
    }
  }

  void _startScrollCycle() {
    final currentId = _scrollId;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || currentId != _scrollId) return;
      try {
        if (_scrollController.hasClients) {
          _scrollController.jumpTo(0);
        }
      } catch (_) {}

      _isScrolling = true;
      await Future.delayed(const Duration(seconds: 2));
      if (!mounted || currentId != _scrollId) return;

      while (mounted && _isScrolling && _scrollId == currentId) {
        if (!_scrollController.hasClients) {
          await Future.delayed(const Duration(milliseconds: 100));
          continue;
        }

        try {
          final maxScroll = _scrollController.position.maxScrollExtent;
          if (maxScroll > 0) {
            final durationMs = (maxScroll * 30).toInt();
            await _scrollController.animateTo(
              maxScroll,
              duration: Duration(milliseconds: durationMs),
              curve: Curves.linear,
            );

            if (!mounted || !_scrollController.hasClients || !_isScrolling || _scrollId != currentId) break;

            _scrollController.jumpTo(0);
            await Future.delayed(const Duration(seconds: 2));
          } else {
            break;
          }
        } catch (_) {
          break;
        }
      }
    });
  }

  @override
  void dispose() {
    _isScrolling = false;
    _scrollId++;
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cleanText = widget.text.replaceAll('\n', ' ').replaceAll('\r', '');

    return LayoutBuilder(
      builder: (context, constraints) {
        final TextPainter textPainter = TextPainter(
          text: TextSpan(text: cleanText, style: widget.style),
          maxLines: 1,
          textDirection: TextDirection.ltr,
        )..layout(minWidth: 0, maxWidth: double.infinity);

        final bool overflows = textPainter.size.width > constraints.maxWidth;
        textPainter.dispose();

        if (!overflows) {
          return SizedBox(
            width: constraints.maxWidth,
            child: Text(
              cleanText,
              style: widget.style,
              textAlign: widget.textAlign,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.clip,
            ),
          );
        }

        return SingleChildScrollView(
          controller: _scrollController,
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          child: Row(
            children: [
              Text(cleanText, style: widget.style, maxLines: 1, softWrap: false),
              const SizedBox(width: 60.0),
              Text(cleanText, style: widget.style, maxLines: 1, softWrap: false),
              const SizedBox(width: 60.0),
            ],
          ),
        );
      }
    );
  }
}
