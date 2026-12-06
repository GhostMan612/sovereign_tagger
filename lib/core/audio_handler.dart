// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:async';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:audio_session/audio_session.dart';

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

  const TransportCallbacks({
    required this.play,
    required this.pause,
    required this.stop,
    required this.next,
    required this.previous,
    required this.seek,
    required this.skipToIndex,
    required this.isPlaying,
    required this.wantPlaying,
  });
}

class SovereignAudioHandler extends BaseAudioHandler with QueueHandler, SeekHandler {
  final AudioPlayer player;
  final TransportCallbacks transport;
  MediaItem? _current;
  bool _wasInterrupted = false;
  double _preDuckVolume = 1.0;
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
            _preDuckVolume = player.volume;
            player.setVolume((_preDuckVolume * 0.25).clamp(0.0, 1.0));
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
            player.setVolume(_preDuckVolume.clamp(0.0, 1.0));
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
      transport.pause();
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

  PlaybackState _transformEvent(PlaybackEvent event) {
    final playing = transport.isPlaying();
    return PlaybackState(
      controls: [
        MediaControl.skipToPrevious,
        if (playing) MediaControl.pause else MediaControl.play,
        MediaControl.skipToNext,
        MediaControl.stop,
      ],
      systemActions: const {
        MediaAction.seek,
        MediaAction.seekForward,
        MediaAction.seekBackward,
        MediaAction.skipToQueueItem,
      },
      androidCompactActionIndices: const [0, 1, 2],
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
}
