// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:async';

import 'package:flutter/foundation.dart';

import 'pcm_recorder.dart';

double micPeakToAmp(int peak, {int fullScale = 32767}) {
  if (fullScale <= 0) return 0.0;
  return (peak.abs() / fullScale).clamp(0.0, 1.0);
}

List<double> pushAmpBar(List<double> bars, double level, {int maxBars = 48}) {
  final next = List<double>.of(bars)..add(level.clamp(0.0, 1.0));
  if (next.length > maxBars) next.removeAt(0);
  return next;
}

class MicLevelBus {
  MicLevelBus._();

  static final MicLevelBus instance = MicLevelBus._();

  final ValueNotifier<double> amp = ValueNotifier<double>(0.0);

  final StreamController<double> _levelsController = StreamController<double>.broadcast();

  Stream<double> get levels => _levelsController.stream;

  StreamSubscription<int>? _sub;
  int _owners = 0;

  void start() {
    _owners++;
    if (_owners != 1) return;
    _sub = PcmRecorder.amplitudes().listen((peak) {
      final level = micPeakToAmp(peak);
      amp.value = level;
      _levelsController.add(level);
    }, onError: (Object error, StackTrace stackTrace) {
      amp.value = 0.0;
      _levelsController.addError(error, stackTrace);
    });
  }

  void stop() {
    if (_owners <= 0) return;
    _owners--;
    if (_owners == 0) {
      _sub?.cancel();
      _sub = null;
      amp.value = 0.0;
    }
  }

  void dispose() {
    _sub?.cancel();
    _sub = null;
    _owners = 0;
    amp.dispose();
    _levelsController.close();
  }
}
