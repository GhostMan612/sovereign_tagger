// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/speech_to_text.dart';

Uint8List _u16(int value) =>
    (ByteData(2)..setUint16(0, value, Endian.little)).buffer.asUint8List();

Uint8List _u32(int value) =>
    (ByteData(4)..setUint32(0, value, Endian.little)).buffer.asUint8List();

Uint8List buildWav(
  List<int> samples, {
  int sampleRate = 16000,
  int channels = 1,
  int bitsPerSample = 16,
}) {
  final dataBytes = samples.length * 2;
  final out = BytesBuilder();
  out.add('RIFF'.codeUnits);
  out.add(_u32(36 + dataBytes));
  out.add('WAVE'.codeUnits);
  out.add('fmt '.codeUnits);
  out.add(_u32(16));
  out.add(_u16(1));
  out.add(_u16(channels));
  out.add(_u32(sampleRate));
  out.add(_u32(sampleRate * channels * 2));
  out.add(_u16(channels * 2));
  out.add(_u16(bitsPerSample));
  out.add('data'.codeUnits);
  out.add(_u32(dataBytes));
  final pcm = Uint8List(dataBytes);
  final view = ByteData.sublistView(pcm);
  for (var i = 0; i < samples.length; i++) {
    view.setInt16(i * 2, samples[i], Endian.little);
  }
  out.add(pcm);
  return out.takeBytes();
}

List<int> sineSamples(int count, {int amplitude = 2000, double frequency = 440}) {
  return List<int>.generate(
    count,
    (i) => (amplitude * math.sin(2 * math.pi * frequency * i / 16000)).round(),
  );
}

void main() {
  group('pcm16HasSpeech', () {
    test('digital silence has no speech', () {
      expect(pcm16HasSpeech(List<int>.filled(16000, 0)), isFalse);
    });

    test('empty input has no speech', () {
      expect(pcm16HasSpeech(<int>[]), isFalse);
    });

    test('a one-second tone counts as speech', () {
      expect(pcm16HasSpeech(sineSamples(16000)), isTrue);
    });

    test('low-level hum below the floor does not count as speech', () {
      expect(pcm16HasSpeech(List<int>.filled(16000, 50)), isFalse);
    });

    test('a 40 ms burst is too short to count as speech', () {
      final samples = <int>[...sineSamples(640), ...List<int>.filled(16000 - 640, 0)];
      expect(pcm16HasSpeech(samples), isFalse);
    });

    test('a 200 ms burst counts as speech', () {
      final samples = <int>[...sineSamples(3200), ...List<int>.filled(16000 - 3200, 0)];
      expect(pcm16HasSpeech(samples), isTrue);
    });
  });

  group('decodeWavPcm16', () {
    test('round-trips a mono 16-bit WAV', () {
      final samples = sineSamples(1600);
      final decoded = decodeWavPcm16(buildWav(samples));
      expect(decoded, samples);
    });

    test('takes the left channel of a stereo WAV', () {
      final mono = sineSamples(1600);
      final stereo = <int>[];
      for (final sample in mono) {
        stereo.add(sample);
        stereo.add(sample);
      }
      expect(decodeWavPcm16(buildWav(stereo, channels: 2)), mono);
    });

    test('skips an odd-sized chunk before the data chunk', () {
      final samples = sineSamples(1600);
      final plain = buildWav(samples);
      final out = BytesBuilder();
      out.add(plain.sublist(0, 36));
      out.add('JUNK'.codeUnits);
      out.add(_u32(5));
      out.add(<int>[1, 2, 3, 4, 5]);
      out.add(<int>[0]);
      out.add(plain.sublist(36));
      final bytes = out.takeBytes();
      final patched = Uint8List.fromList(bytes);
      ByteData.sublistView(patched).setUint32(4, bytes.length - 8, Endian.little);
      expect(decodeWavPcm16(patched), samples);
    });

    test('rejects non-WAV bytes and truncated headers', () {
      expect(decodeWavPcm16('not a wav file'.codeUnits), isNull);
      expect(decodeWavPcm16(buildWav(sineSamples(100)).sublist(0, 20)), isNull);
    });

    test('rejects a non-PCM or non-16-bit fmt chunk', () {
      expect(decodeWavPcm16(buildWav(sineSamples(100), bitsPerSample: 8)), isNull);
    });
  });

  group('wavFileHasSpeech', () {
    late Directory sandbox;

    setUp(() {
      sandbox = Directory.systemTemp.createTempSync('voice_activity_test_');
    });

    tearDown(() async {
      if (await sandbox.exists()) await sandbox.delete(recursive: true);
    });

    test('silence file has no speech, speech file does', () async {
      final silent = File('${sandbox.path}/silent.wav');
      await silent.writeAsBytes(buildWav(List<int>.filled(16000, 0)));
      expect(await wavFileHasSpeech(silent), isFalse);
      final speech = File('${sandbox.path}/speech.wav');
      await speech.writeAsBytes(buildWav(sineSamples(16000)));
      expect(await wavFileHasSpeech(speech), isTrue);
    });

    test('an unparseable file fails open so the model still runs', () async {
      final garbage = File('${sandbox.path}/garbage.wav');
      await garbage.writeAsBytes('not a wav file'.codeUnits);
      expect(await wavFileHasSpeech(garbage), isTrue);
    });
  });

  group('post-hoc silence filter still runs', () {
    test('known Whisper-on-silence phrases are hallucinations', () {
      expect(isLikelyHallucination('Thanks for watching!'), isTrue);
      expect(isLikelyHallucination('thanks'), isTrue);
      expect(isLikelyHallucination('silence'), isTrue);
    });

    test('real speech is not a hallucination', () {
      expect(isLikelyHallucination('hello forge'), isFalse);
      expect(isLikelyHallucination('play the next track'), isFalse);
    });
  });
}
