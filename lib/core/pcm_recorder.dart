// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class PcmRecorder {
  static const MethodChannel _channel = MethodChannel('com.sovereign.tagger/pcm_recorder');
  static const EventChannel _eventChannel = EventChannel('com.sovereign.tagger/pcm_events');

  static Stream<int> amplitudes() {
    return _eventChannel.receiveBroadcastStream().transform<int>(
      StreamTransformer<dynamic, int>.fromHandlers(
        handleData: (dynamic data, EventSink<int> sink) => sink.add((data as num).toInt()),
        handleError: (Object error, StackTrace stackTrace, EventSink<int> sink) {
          debugPrint('PCM: amplitude stream error: $error');
          sink.addError(error, stackTrace);
        },
      ),
    );
  }

  static Future<bool> hasPermission() async {
    try {
      return await _channel.invokeMethod<bool>('hasPermission') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> isRecording() async {
    try {
      return await _channel.invokeMethod<bool>('isRecording') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> start({required String path, int sampleRate = 48000, int channels = 1}) async {
    try {
      final ok = await _channel.invokeMethod<bool>('startRecording', {
        'path': path,
        'sampleRate': sampleRate,
        'channels': channels,
      });
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<String?> stop() async {
    try {
      return await _channel.invokeMethod<String>('stopRecording');
    } catch (_) {
      return null;
    }
  }
}
