// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:async';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:audio_session/audio_session.dart';
import 'playback_fx.dart';

class TransportCallbacks {
  final Future<void> Function() play;
  final Future<void> Function() pause;
  final Future<void> Function() stop;
  final Future<void> Function() next;
  final Future<void> Function() previous;
  final Future<void> Function(Duration position) seek;
  final Future<void> Function(int index) skipToIndex;
  final bool Function() isPlaying;
  final bool Function() wantPlaying;
  final String Function() repeatMode;
  final Future<void> Function(String mode) setRepeatMode;
  final bool Function() isShuffle;
  final Future<void> Function(bool enabled) setShuffle;
  final bool Function() isFavorite;
  final Future<void> Function() toggleFavorite;
  final Future<void> Function() cycleSleep;
  final bool Function() autoResumeEnabled;
  final bool Function() multiPressMappingEnabled;

  TransportCallbacks({
    required this.play,
    required this.pause,
    required this.stop,
    required this.next,
    required this.previous,
    required this.seek,
    required this.skipToIndex,
    required this.isPlaying,
    required this.wantPlaying,
    String Function()? repeatMode,
    Future<void> Function(String mode)? setRepeatMode,
    bool Function()? isShuffle,
    Future<void> Function(bool enabled)? setShuffle,
    bool Function()? isFavorite,
    Future<void> Function()? toggleFavorite,
    Future<void> Function()? cycleSleep,
    bool Function()? autoResumeEnabled,
    bool Function()? multiPressMappingEnabled,
  })  : repeatMode = repeatMode ?? (() => 'off'),
        setRepeatMode = setRepeatMode ?? ((_) async {}),
        isShuffle = isShuffle ?? (() => false),
        setShuffle = setShuffle ?? ((_) async {}),
        isFavorite = isFavorite ?? (() => false),
        toggleFavorite = toggleFavorite ?? (() async {}),
        cycleSleep = cycleSleep ?? (() async {}),
        autoResumeEnabled = autoResumeEnabled ?? (() => false),
        multiPressMappingEnabled = multiPressMappingEnabled ?? (() => true);
}

class SovereignAudioHandler extends BaseAudioHandler with QueueHandler, SeekHandler {
  final AudioPlayer player;
  final TransportCallbacks transport;
  final Duration mediaPressWindow;
  MediaItem? _current;
  bool _wasInterrupted = false;
  bool _pausedByDisconnect = false;
  int _mediaPressCount = 0;
  Timer? _mediaPressTimer;
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  bool _disposed = false;

  @visibleForTesting
  int get subscriptionCount => _subscriptions.length;

  @visibleForTesting
  bool get isDisposed => _disposed;

  @visibleForTesting
  bool get pausedByDisconnect => _pausedByDisconnect;

  @visibleForTesting
  int get pendingMediaPressCount => _mediaPressCount;

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _cancelPendingMediaPresses();
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _subscriptions.clear();
  }

  SovereignAudioHandler(this.player, this.transport, {this.mediaPressWindow = const Duration(milliseconds: 350)}) {
    _init();
  }

  Future<void> _init() async {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());

    if (_disposed) return;

    _subscriptions.add(session.interruptionEventStream.listen((event) {
      debugPrint('SOVEREIGN AUDIO FOCUS: interruption begin=${event.begin} type=${event.type}');
      if (event.begin) {
        switch (event.type) {
          case AudioInterruptionType.duck:
            PlaybackFx.setDuckFactor(0.25);
            break;
          case AudioInterruptionType.pause:
          case AudioInterruptionType.unknown:
            if (transport.isPlaying()) {
              _wasInterrupted = true;
              transport.pause();
            }
            break;
        }
      } else {
        switch (event.type) {
          case AudioInterruptionType.duck:
            PlaybackFx.setDuckFactor(1.0);
            break;
          case AudioInterruptionType.pause:
            if (_wasInterrupted && transport.wantPlaying()) {
              _wasInterrupted = false;
              transport.play();
            }
            break;
          case AudioInterruptionType.unknown:
            _wasInterrupted = false;
            break;
        }
      }
    }));

    _subscriptions.add(session.becomingNoisyEventStream.listen((_) => handleBecomingNoisy()));

    _subscriptions.add(player.playbackEventStream.listen((event) => playbackState.add(_transformEvent(event))));
    _subscriptions.add(player.playingStream.listen((playing) {
      if (playing) _pausedByDisconnect = false;
      playbackState.add(_transformEvent(player.playbackEvent));
    }));

    _subscriptions.add(player.durationStream.listen((d) {
      final item = _current;
      if (item == null || d == null || item.duration == d) return;
      _current = item.copyWith(duration: d);
      mediaItem.add(_current);
    }));
  }

  void refreshState() => playbackState.add(_transformEvent(player.playbackEvent));

  /// Headphones unplugged / Bluetooth disconnected. Pauses only when
  /// actually playing, so unplug-while-interrupted keeps the pending
  /// interruption auto-resume (round-1 noisy guard).
  void handleBecomingNoisy() {
    debugPrint('SOVEREIGN AUDIO FOCUS: becoming noisy (headphones disconnected)');
    if (transport.isPlaying()) {
      _pausedByDisconnect = true;
      transport.pause();
    }
  }

  /// A headset/Bluetooth output route came back (plug-in or reconnect).
  /// Resumes ONLY when the disconnect itself paused playback and the user
  /// opted in — never overrides a user pause, never cold-starts.
  void handleRouteDeviceAdded() {
    if (!_pausedByDisconnect) return;
    if (!transport.autoResumeEnabled()) return;
    if (transport.isPlaying()) {
      _pausedByDisconnect = false;
      return;
    }
    _pausedByDisconnect = false;
    debugPrint('SOVEREIGN AUDIO FOCUS: route reconnected, auto-resuming');
    transport.play();
  }

  @visibleForTesting
  static String repeatModeName(AudioServiceRepeatMode mode) {
    switch (mode) {
      case AudioServiceRepeatMode.one:
        return 'one';
      case AudioServiceRepeatMode.all:
      case AudioServiceRepeatMode.group:
        return 'all';
      case AudioServiceRepeatMode.none:
        return 'off';
    }
  }

  @visibleForTesting
  static AudioServiceRepeatMode repeatModeFromName(String name) {
    switch (name) {
      case 'one':
        return AudioServiceRepeatMode.one;
      case 'all':
        return AudioServiceRepeatMode.all;
      default:
        return AudioServiceRepeatMode.none;
    }
  }

  PlaybackState _transformEvent(PlaybackEvent event) {
    final playing = transport.isPlaying();
    return PlaybackState(
      controls: [
        MediaControl.custom(
          androidIcon: transport.isFavorite() ? 'drawable/ic_favorite' : 'drawable/ic_favorite_border',
          label: 'Favorite',
          name: 'favorite',
        ),
        MediaControl.skipToPrevious,
        if (playing) MediaControl.pause else MediaControl.play,
        MediaControl.skipToNext,
        MediaControl.custom(
          androidIcon: 'drawable/ic_sleep',
          label: 'Sleep timer',
          name: 'sleep',
        ),
      ],
      systemActions: const {
        MediaAction.seek,
        MediaAction.seekForward,
        MediaAction.seekBackward,
        MediaAction.skipToQueueItem,
        MediaAction.setRepeatMode,
        MediaAction.setShuffleMode,
        MediaAction.stop,
      },
      androidCompactActionIndices: const [1, 2, 3],
      processingState: const {
        ProcessingState.idle: AudioProcessingState.idle,
        ProcessingState.loading: AudioProcessingState.loading,
        ProcessingState.buffering: AudioProcessingState.buffering,
        ProcessingState.ready: AudioProcessingState.ready,
        ProcessingState.completed: AudioProcessingState.completed,
      }[player.processingState]!,
      playing: playing,
      updatePosition: player.position,
      bufferedPosition: player.bufferedPosition,
      speed: player.speed,
      queueIndex: event.currentIndex,
      repeatMode: repeatModeFromName(transport.repeatMode()),
      shuffleMode: transport.isShuffle() ? AudioServiceShuffleMode.all : AudioServiceShuffleMode.none,
    );
  }

  static MediaItem buildItem(String path, {String? title, String? artist, String? album, Uri? artUri, Duration? duration}) {
    final fileName = path.split('/').last;
    final name = fileName.contains('.') ? fileName.substring(0, fileName.lastIndexOf('.')) : fileName;
    return MediaItem(
      id: path,
      title: (title?.isNotEmpty ?? false) ? title! : name,
      artist: (artist?.isNotEmpty ?? false) ? artist! : null,
      album: (album?.isNotEmpty ?? false) ? album! : null,
      artUri: artUri,
      duration: duration,
    );
  }

  Future<void> syncQueue(List<MediaItem> items) async {
    queue.add(items);
  }

  Future<void> updateNowPlaying(MediaItem item) async {
    _current = item.duration == null && player.duration != null ? item.copyWith(duration: player.duration) : item;
    mediaItem.add(_current);
  }

  void _cancelPendingMediaPresses() {
    _mediaPressTimer?.cancel();
    _mediaPressTimer = null;
    _mediaPressCount = 0;
  }

  Future<void> _togglePlayPause() => transport.isPlaying() ? pause() : play();

  /// Headset media-button presses. audio_service collapses every raw
  /// HEADSETHOOK / PLAY_PAUSE press to click(media) and returns handled,
  /// so the platform double-tap decoder never runs — multi-click song
  /// change must be counted here. Glenn's mapping (default ON):
  /// 1 press play/pause, 2 presses previous, 3 presses next. The single
  /// press waits one window to disambiguate; dedicated next/previous
  /// buttons (Bluetooth AVRCP, widget) stay standard and immediate.
  @override
  Future<void> click([MediaButton button = MediaButton.media]) async {
    debugPrint('SOVEREIGN HEADSET: click($button) mapping=${transport.multiPressMappingEnabled()}');
    switch (button) {
      case MediaButton.next:
        _cancelPendingMediaPresses();
        await transport.next();
        break;
      case MediaButton.previous:
        _cancelPendingMediaPresses();
        await transport.previous();
        break;
      case MediaButton.media:
        if (!transport.multiPressMappingEnabled()) {
          _cancelPendingMediaPresses();
          await _togglePlayPause();
          break;
        }
        _mediaPressCount++;
        _mediaPressTimer?.cancel();
        if (_mediaPressCount >= 3) {
          _cancelPendingMediaPresses();
          debugPrint('SOVEREIGN HEADSET: triple press -> next');
          await transport.next();
          break;
        }
        _mediaPressTimer = Timer(mediaPressWindow, () {
          final count = _mediaPressCount;
          _mediaPressCount = 0;
          _mediaPressTimer = null;
          if (count == 2) {
            debugPrint('SOVEREIGN HEADSET: double press -> previous');
            unawaited(transport.previous());
          } else if (count == 1) {
            debugPrint('SOVEREIGN HEADSET: single press -> play/pause');
            unawaited(_togglePlayPause());
          }
        });
        break;
    }
  }

  @override
  Future<void> play() {
    _cancelPendingMediaPresses();
    _pausedByDisconnect = false;
    return transport.play();
  }

  @override
  Future<void> pause() {
    _cancelPendingMediaPresses();
    _pausedByDisconnect = false;
    return transport.pause();
  }

  @override
  Future<void> stop() {
    _cancelPendingMediaPresses();
    _pausedByDisconnect = false;
    return transport.stop();
  }

  @override
  Future<void> seek(Duration position) => transport.seek(position);

  @override
  Future<void> skipToNext() {
    debugPrint('SOVEREIGN HEADSET: skipToNext (transport)');
    _cancelPendingMediaPresses();
    return transport.next();
  }

  @override
  Future<void> skipToPrevious() {
    debugPrint('SOVEREIGN HEADSET: skipToPrevious (transport)');
    _cancelPendingMediaPresses();
    return transport.previous();
  }

  @override
  Future<void> skipToQueueItem(int index) => transport.skipToIndex(index);

  @override
  Future<void> setSpeed(double speed) => player.setSpeed(speed);

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    await transport.setRepeatMode(repeatModeName(repeatMode));
    refreshState();
  }

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    await transport.setShuffle(shuffleMode != AudioServiceShuffleMode.none);
    refreshState();
  }

  @override
  Future<dynamic> customAction(String name, [Map<String, dynamic>? extras]) async {
    switch (name) {
      case 'favorite':
        await transport.toggleFavorite();
        refreshState();
        break;
      case 'sleep':
        await transport.cycleSleep();
        refreshState();
        break;
    }
    return null;
  }
}
