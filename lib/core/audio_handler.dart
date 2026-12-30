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
  })  : repeatMode = repeatMode ?? (() => 'off'),
        setRepeatMode = setRepeatMode ?? ((_) async {}),
        isShuffle = isShuffle ?? (() => false),
        setShuffle = setShuffle ?? ((_) async {}),
        isFavorite = isFavorite ?? (() => false),
        toggleFavorite = toggleFavorite ?? (() async {}),
        cycleSleep = cycleSleep ?? (() async {});
}

class SovereignAudioHandler extends BaseAudioHandler with QueueHandler, SeekHandler {
  final AudioPlayer player;
  final TransportCallbacks transport;
  MediaItem? _current;
  bool _wasInterrupted = false;
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  bool _disposed = false;

  @visibleForTesting
  int get subscriptionCount => _subscriptions.length;

  @visibleForTesting
  bool get isDisposed => _disposed;

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _subscriptions.clear();
  }

  SovereignAudioHandler(this.player, this.transport) {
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

    _subscriptions.add(session.becomingNoisyEventStream.listen((_) {
      debugPrint('SOVEREIGN AUDIO FOCUS: becoming noisy (headphones disconnected)');
      if (transport.isPlaying()) transport.pause();
    }));

    _subscriptions.add(player.playbackEventStream.listen((event) => playbackState.add(_transformEvent(event))));
    _subscriptions.add(player.playingStream.listen((_) => playbackState.add(_transformEvent(player.playbackEvent))));

    _subscriptions.add(player.durationStream.listen((d) {
      final item = _current;
      if (item == null || d == null || item.duration == d) return;
      _current = item.copyWith(duration: d);
      mediaItem.add(_current);
    }));
  }

  void refreshState() => playbackState.add(_transformEvent(player.playbackEvent));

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

  @override
  Future<void> play() => transport.play();

  @override
  Future<void> pause() => transport.pause();

  @override
  Future<void> stop() => transport.stop();

  @override
  Future<void> seek(Duration position) => transport.seek(position);

  @override
  Future<void> skipToNext() => transport.next();

  @override
  Future<void> skipToPrevious() => transport.previous();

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
