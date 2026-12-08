// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:async';
import 'dart:math';

String newTranscriptionJobId() =>
    'voice_whisper_${DateTime.now().microsecondsSinceEpoch}_${Random().nextInt(1 << 32)}';

double statisticsProgressMs(int timeMs, int durationMs) {
  if (durationMs <= 0 || timeMs <= 0) return 0.0;
  return (timeMs / durationMs).clamp(0.0, 1.0);
}

class TranscriptionJob {
  TranscriptionJob(this.jobId, {required void Function() onCancel}) : _onCancel = onCancel;

  final String jobId;
  final void Function() _onCancel;
  final Completer<String> _result = Completer<String>();
  final StreamController<double> _progressController = StreamController<double>.broadcast();
  double _progress = 0.0;
  bool _cancelled = false;
  bool _settled = false;

  bool get isCancelled => _cancelled;
  double get progress => _progress;
  Stream<double> get progressStream => _progressController.stream;
  Future<String> get result => _result.future;

  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    _onCancel();
  }

  void emitProgress(double value) {
    if (_cancelled || _settled || value <= _progress) return;
    _progress = value.clamp(0.0, 1.0);
    _progressController.add(_progress);
  }

  void complete(String text) {
    if (_settled || _cancelled) return;
    _settled = true;
    if (_progress < 1.0) {
      _progress = 1.0;
      _progressController.add(1.0);
    }
    _progressController.close();
    _result.complete(text);
  }

  void completeError(Object error, [StackTrace? stackTrace]) {
    if (_settled) return;
    _settled = true;
    _progressController.close();
    _result.completeError(error, stackTrace ?? StackTrace.current);
  }
}
