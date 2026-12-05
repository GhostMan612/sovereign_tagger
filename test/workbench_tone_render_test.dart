// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/workbench/dsp_builders.dart';

void main() {
  group('toneRenderError', () {
    test('failing session return code reports ERR with rc', () {
      expect(toneRenderError(returnCode: 1, fileExists: false), equals('ERR: Tone render failed (rc=1)'));
      expect(toneRenderError(returnCode: 1, fileExists: true), equals('ERR: Tone render failed (rc=1)'));
      expect(toneRenderError(returnCode: 255, fileExists: true), equals('ERR: Tone render failed (rc=255)'));
    });

    test('null return code reports ERR with rc=null', () {
      expect(toneRenderError(returnCode: null, fileExists: true), equals('ERR: Tone render failed (rc=null)'));
    });

    test('success return code with missing file reports missing output', () {
      expect(
        toneRenderError(returnCode: 0, fileExists: false),
        equals('ERR: Tone render failed (rc=0): output file missing.'),
      );
    });

    test('success return code with existing file reports no error', () {
      expect(toneRenderError(returnCode: 0, fileExists: true), isNull);
    });
  });
}
