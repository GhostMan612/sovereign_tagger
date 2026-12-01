// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/services/sentinel_store.dart';

SentinelHit _hit({
  String displayName = '01 - Artist · Title.mp3',
  String expectedName = '01 - Artist · Title.mp3',
  String path = '/music/song.mp3',
  List<String> issues = const ['NAME_MISMATCH'],
  String status = SentinelStatus.open,
  String severity = 'low',
}) {
  return SentinelHit(
    id: 'test-hit',
    uri: 'content://media/test',
    path: path,
    size: 1024,
    dateAdded: 0,
    displayName: displayName,
    expectedName: expectedName,
    issues: issues,
    severity: severity,
    tagSnapshot: const SentinelTagSnapshot(),
    firstSeen: '2026-12-01',
    lastSeen: '2026-12-01',
    scanId: 'test-scan',
  );
}

void main() {
  group('SentinelStore exportHitsCsv formula neutralization', () {
    test('neutralizes formula-leading display names', () {
      final cases = <String, String>{
        '=1+1': "'=1+1",
        '+2+2': "'+2+2",
        '-2+2': "'-2+2",
        '@SUM(1+1)': "'@SUM(1+1)",
        '|calc': "'|calc",
        '%1+1': "'%1+1",
        '\t=1+1': "'\t=1+1",
        ' =1+1': "' =1+1",
      };
      for (final entry in cases.entries) {
        final csv = SentinelStore.instance.exportHitsCsv([_hit(displayName: entry.key)]);
        expect(csv, contains('open,low,NAME_MISMATCH,${entry.value},01 - Artist · Title.mp3,/music/song.mp3'));
      }
    });

    test('neutralizes formula-leading expected names and paths', () {
      final csv = SentinelStore.instance.exportHitsCsv([
        _hit(expectedName: '=cmd', path: '=1+1.mp3'),
      ]);
      expect(csv, contains("open,low,NAME_MISMATCH,01 - Artist · Title.mp3,'=cmd,'=1+1.mp3"));
    });

    test('neutralizes and quotes a formula-leading value containing a comma', () {
      final csv = SentinelStore.instance.exportHitsCsv([_hit(displayName: '=1,1')]);
      expect(csv, contains('open,low,NAME_MISMATCH,"\'=1,1",01 - Artist · Title.mp3,/music/song.mp3'));
    });

    test('leaves plain values unchanged', () {
      final csv = SentinelStore.instance.exportHitsCsv([_hit()]);
      expect(csv, contains('open,low,NAME_MISMATCH,01 - Artist · Title.mp3,01 - Artist · Title.mp3,/music/song.mp3'));
      final plusInside = SentinelStore.instance.exportHitsCsv([_hit(displayName: '2+2=4.mp3')]);
      expect(plusInside, contains('2+2=4.mp3'));
    });

    test('keeps comma, quote, and newline quoting', () {
      final comma = SentinelStore.instance.exportHitsCsv([_hit(displayName: 'Artist, Title.mp3')]);
      expect(comma, contains('"Artist, Title.mp3"'));
      final quote = SentinelStore.instance.exportHitsCsv([_hit(displayName: 'Say "Hi".mp3')]);
      expect(quote, contains('"Say ""Hi"".mp3"'));
      final newline = SentinelStore.instance.exportHitsCsv([_hit(displayName: 'Line1\nLine2.mp3')]);
      expect(newline, contains('"Line1\nLine2.mp3"'));
    });

    test('keeps the header line unchanged', () {
      final csv = SentinelStore.instance.exportHitsCsv([_hit()]);
      expect(csv.split('\n').first, 'status,severity,issues,displayName,expectedName,path');
    });
  });
}
