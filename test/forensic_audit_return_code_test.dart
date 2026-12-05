// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/media_forensics.dart';

const String _mainOutput = '''
[Parsed_astats_0 @ 0x7f0000000000] RMS level dB: -14.20
[Parsed_astats_0 @ 0x7f0000000000] Peak level dB: -1.00
[Parsed_astats_0 @ 0x7f0000000000] DC offset: 0.000100
[Parsed_astats_0 @ 0x7f0000000000] Flat factor: 0.500000
[Parsed_astats_0 @ 0x7f0000000000] Bit depth: 16/16
[Parsed_astats_0 @ 0x7f0000000000] Number of NaNs: 0
[Parsed_astats_0 @ 0x7f0000000000] Number of Infs: 0
[Parsed_ebur128_0 @ 0x7f0000000000] Summary:
  Integrated loudness:
    I:         -14.0 LUFS
    Threshold: -34.0 LUFS
  Loudness range:
    LRA:         8.0 LU
  True peak:
    Peak:       -1.0 dBFS
''';

const String _hf16Output =
    '[Parsed_astats_0 @ 0x7f0000000000] RMS level dB: -90.00';
const String _hf19Output =
    '[Parsed_astats_0 @ 0x7f0000000000] RMS level dB: -95.00';

MediaInspectionReport _flacReport() {
  return MediaInspectionReport(
    filePath: '/tmp/audit3_probe.flac',
    fileName: 'audit3_probe.flac',
    extension: 'flac',
    fileSizeBytes: 1024,
    containerFormat: 'flac',
    containerLongFormat: 'raw FLAC',
    durationSeconds: 30.0,
    startTimeSeconds: 0.0,
    overallBitrateBps: 900000,
    bitrateMode: 'VBR (LOSSLESS)',
    writingApp: '',
    isFastStart: null,
    streams: const [
      StreamEntry(
        index: 0,
        type: 'audio',
        codec: 'flac',
        codecLong: 'FLAC',
        profile: '',
        codecTag: '',
        bitrateBps: 900000,
        sampleRateHz: 44100,
        channels: 2,
        channelLayout: 'stereo',
        sampleFormat: 's16',
        bitsPerSample: 16,
        width: null,
        height: null,
        sar: '',
        dar: '',
        avgFrameRate: '',
        realFrameRate: '',
        isVariableFrameRate: false,
        pixelFormat: '',
        colorSpace: '',
        colorTransfer: '',
        colorPrimaries: '',
        language: '',
        title: '',
        isAttachedPic: false,
        isDefault: true,
        nbFrames: null,
        tags: {},
      ),
    ],
    chapters: const [],
    containerTags: const {},
    id3Tags: const {},
    coverInfo: null,
    rawProbeMap: const {},
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    MediaForensics.auditSessionRunner = null;
  });

  test('main audit pass failure returns unknown with no defaulted measurements', () async {
    MediaForensics.auditSessionRunner = (command, {description}) async {
      return const AuditSessionOutcome(returnCode: 1, output: '');
    };
    final audit = await MediaForensics.runDeepAudioAudit(_flacReport());
    expect(audit.verdict, ForensicVerdict.unknown);
    expect(audit.verdictLabel, 'AUDIT FAILED');
    expect(audit.decodeErrors, contains('FFmpeg audit pass failed, rc=1'));
    expect(audit.integratedLufs, isNull);
    expect(audit.rmsLevelDb, isNull);
    expect(audit.band16kRmsDb, isNull);
    expect(audit.band19k5RmsDb, isNull);
  });

  test('16k shelf pass failure returns unknown instead of defaulted bands', () async {
    MediaForensics.auditSessionRunner = (command, {description}) async {
      if (description == 'forensics_hf16') {
        return const AuditSessionOutcome(returnCode: 1, output: '');
      }
      return const AuditSessionOutcome(returnCode: 0, output: _mainOutput);
    };
    final audit = await MediaForensics.runDeepAudioAudit(_flacReport());
    expect(audit.verdict, ForensicVerdict.unknown);
    expect(audit.decodeErrors, contains('FFmpeg audit pass failed, rc=1'));
    expect(audit.integratedLufs, isNull);
    expect(audit.band16kRmsDb, isNull);
  });

  test('19.5k shelf pass failure returns unknown instead of defaulted bands', () async {
    MediaForensics.auditSessionRunner = (command, {description}) async {
      if (description == 'forensics_hf19') {
        return const AuditSessionOutcome(returnCode: 1, output: '');
      }
      if (description == 'forensics_hf16') {
        return const AuditSessionOutcome(returnCode: 0, output: _hf16Output);
      }
      return const AuditSessionOutcome(returnCode: 0, output: _mainOutput);
    };
    final audit = await MediaForensics.runDeepAudioAudit(_flacReport());
    expect(audit.verdict, ForensicVerdict.unknown);
    expect(audit.decodeErrors, contains('FFmpeg audit pass failed, rc=1'));
    expect(audit.band16kRmsDb, isNull);
    expect(audit.band19k5RmsDb, isNull);
  });

  test('all passes succeeding classifies from real measurements', () async {
    MediaForensics.auditSessionRunner = (command, {description}) async {
      if (description == 'forensics_hf16') {
        return const AuditSessionOutcome(returnCode: 0, output: _hf16Output);
      }
      if (description == 'forensics_hf19') {
        return const AuditSessionOutcome(returnCode: 0, output: _hf19Output);
      }
      return const AuditSessionOutcome(returnCode: 0, output: _mainOutput);
    };
    final audit = await MediaForensics.runDeepAudioAudit(_flacReport());
    expect(audit.verdict, ForensicVerdict.fakeLosslessBrickwall);
    expect(audit.integratedLufs, -14.0);
    expect(audit.rmsLevelDb, -14.2);
    expect(audit.band16kRmsDb, -90.0);
    expect(audit.band19k5RmsDb, -95.0);
    expect(audit.decodeErrors, isEmpty);
  });
}
