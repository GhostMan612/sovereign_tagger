// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:convert';

import 'package:ffmpeg_kit_extended_flutter/ffmpeg_kit_extended_flutter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/media_probe.dart';

MediaInformation _info(List<StreamInformation> streams) {
  return MediaInformation(streams: streams);
}

StreamInformation _video({
  String codec = 'h264',
  String pixFmt = 'yuv420p',
}) {
  return StreamInformation(
    index: 0,
    type: 'video',
    codec: codec,
    width: 1920,
    height: 1080,
    allPropertiesJson: jsonEncode({'pix_fmt': pixFmt, 'width': '1920', 'height': '1080'}),
  );
}

StreamInformation _audio({String codec = 'aac', String sampleRate = '48000'}) {
  return StreamInformation(
    index: 1,
    type: 'audio',
    codec: codec,
    sampleRate: sampleRate,
    allPropertiesJson: jsonEncode({'sample_rate': sampleRate}),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('h264 yuv420p + aac maps to the remux decision', () {
    final summary = ProbeSummary.fromMediaInformation(_info([_video(), _audio()]));
    expect(summary.videoCodec, 'h264');
    expect(summary.pixelFormat, 'yuv420p');
    expect(summary.audioCodec, 'aac');
    expect(summary.sampleRateHz, 48000);
    expect(summary.width, 1920);
    expect(summary.height, 1080);
    expect(summary.isH264Yuv420pAac, isTrue);
  });

  test('h264 yuv420p + opus is not the remux decision', () {
    final summary = ProbeSummary.fromMediaInformation(
      _info([_video(), _audio(codec: 'opus', sampleRate: '48000')]),
    );
    expect(summary.videoCodec, 'h264');
    expect(summary.pixelFormat, 'yuv420p');
    expect(summary.audioCodec, 'opus');
    expect(summary.isH264Yuv420pAac, isFalse);
  });

  test('vp9 + aac is not the remux decision', () {
    final summary = ProbeSummary.fromMediaInformation(
      _info([_video(codec: 'vp9', pixFmt: 'yuv420p'), _audio()]),
    );
    expect(summary.videoCodec, 'vp9');
    expect(summary.audioCodec, 'aac');
    expect(summary.isH264Yuv420pAac, isFalse);
  });

  test('h264 with a non-420 pixel format is not the remux decision', () {
    final summary = ProbeSummary.fromMediaInformation(
      _info([_video(pixFmt: 'yuv420p10le'), _audio()]),
    );
    expect(summary.pixelFormat, 'yuv420p10le');
    expect(summary.isH264Yuv420pAac, isFalse);
  });

  test('pixel format is lowercased before comparison', () {
    final summary = ProbeSummary.fromMediaInformation(
      _info([_video(pixFmt: 'YUV420P'), _audio()]),
    );
    expect(summary.pixelFormat, 'yuv420p');
    expect(summary.isH264Yuv420pAac, isTrue);
  });

  test('audio-only media has no video fields', () {
    final summary = ProbeSummary.fromMediaInformation(_info([_audio()]));
    expect(summary.videoCodec, isNull);
    expect(summary.pixelFormat, isNull);
    expect(summary.audioCodec, 'aac');
    expect(summary.sampleRateHz, 48000);
    expect(summary.isH264Yuv420pAac, isFalse);
  });

  test('null media information maps to an empty summary', () {
    final summary = ProbeSummary.fromMediaInformation(null);
    expect(summary.videoCodec, isNull);
    expect(summary.pixelFormat, isNull);
    expect(summary.audioCodec, isNull);
    expect(summary.sampleRateHz, isNull);
    expect(summary.isH264Yuv420pAac, isFalse);
  });

  test('probe helpers return null when no probe result is available', () async {
    const missing = '/definitely/not/a/file.mkv';
    expect(await probeSummary(missing), isNull);
    expect(await probeVideoCodec(missing), isNull);
    expect(await probePixelFormat(missing), isNull);
    expect(await probeSampleRateHz(missing), isNull);
  });
}
