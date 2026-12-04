// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'speech_to_text.dart';

class SpeechFallbackCancelled implements Exception {
  const SpeechFallbackCancelled();
}

class SpeechFallbackUnavailable implements Exception {
  final Object primaryError;
  final Object fallbackError;
  const SpeechFallbackUnavailable(this.primaryError, this.fallbackError);

  @override
  String toString() =>
      'Primary speech engine failed and the offline fallback could not be prepared. '
      'Download the Whisper model from Settings (Whisper Offline Fallback) to enable fallback. '
      'Primary error: $primaryError Fallback error: $fallbackError';
}

class SpeechFallback {
  const SpeechFallback._();

  static Future<String> transcribe(
    String wavPath, {
    required SpeechEngine primary,
    SpeechEngine? secondary,
    required bool Function() cancelled,
    void Function(SpeechEngine engine)? onActiveEngine,
    void Function(String status)? onStatus,
  }) async {
    void checkCancelled() {
      if (cancelled()) throw const SpeechFallbackCancelled();
    }

    Future<String> invoke(SpeechEngine engine, {required bool permitPrepare}) async {
      checkCancelled();
      onActiveEngine?.call(engine);
      var ready = await engine.isReady();
      checkCancelled();
      if (!ready) {
        if (!permitPrepare) {
          throw StateError('Fallback speech model is not installed');
        }
        onStatus?.call('LOADING ${engine.label} MODEL...');
        await engine.prepare();
        checkCancelled();
        ready = await engine.isReady();
        checkCancelled();
        if (!ready) throw StateError('${engine.label} is still unavailable after preparing.');
      }
      onStatus?.call('TRANSCRIBING WITH ${engine.label}...');
      final output = await engine.transcribe(wavPath);
      checkCancelled();
      return output;
    }

    try {
      return await invoke(primary, permitPrepare: true);
    } on SpeechFallbackCancelled {
      rethrow;
    } catch (primaryError) {
      checkCancelled();
      if (secondary == null || secondary.id == primary.id) rethrow;
      onStatus?.call('PRIMARY SPEECH ENGINE FAILED; TRYING OFFLINE ${secondary.label}...');
      try {
        return await invoke(secondary, permitPrepare: true);
      } on SpeechFallbackCancelled {
        rethrow;
      } catch (fallbackError) {
        checkCancelled();
        throw SpeechFallbackUnavailable(primaryError, fallbackError);
      }
    }
  }
}
