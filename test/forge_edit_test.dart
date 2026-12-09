// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/forge_edit.dart';

const _id3 = MethodChannel('com.sovereign.tagger/id3');

const _jpegBase64 = '/9j/4AAQSkZJRg==';
const _pngBase64 = 'iVBORw0KGgo=';
final _textBase64 = base64Encode(utf8.encode('hello, not an image'));

/// In-memory stand-in for the native id3 channel: applies a delta map the
/// way Id3Tagger.writeTags does (empty value deletes the field, artwork
/// goes through ARTWORK_BASE64), and can be told to fail or to drop a key.
class _FakeTagStore {
  final store = <String, Map<String, String>>{};
  final writes = <String, List<Map<String, String>>>{};
  bool failWrites = false;
  final dropKeys = <String, Set<String>>{};

  void drop(String path, String key) =>
      dropKeys.putIfAbsent(path, () => {}).add(key);

  Future<Map<String, String>> read(String path) async =>
      Map<String, String>.of(store[path] ?? {});

  Future<bool> write(String path, Map<String, String> delta) async {
    writes.putIfAbsent(path, () => []).add(Map<String, String>.of(delta));
    if (failWrites) return false;
    final tags = store.putIfAbsent(path, () => {});
    for (final entry in delta.entries) {
      if (dropKeys[path]?.contains(entry.key) == true) continue;
      if (entry.value.isEmpty) {
        tags.remove(entry.key);
      } else {
        tags[entry.key] = entry.value;
      }
    }
    return true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('ForgeEditAction.merge', () {
    test('later action wins per key and image actions collapse under ARTWORK', () {
      final merged = ForgeEditAction.merge([
        const ForgeUpdate('TITLE', 'First'),
        const ForgeUpdate('ARTIST', 'A'),
        const ForgeUpdate('TITLE', 'Second'),
        const ForgeImageDelete(),
        ForgeImageReplace(_jpegBase64),
      ]);
      expect(merged, [
        const ForgeUpdate('ARTIST', 'A'),
        ForgeImageReplace(_jpegBase64),
        const ForgeUpdate('TITLE', 'Second'),
      ]);
    });

    test('empty list merges to empty', () {
      expect(ForgeEditAction.merge([]), isEmpty);
    });
  });

  group('ForgeStagedEdits.buildActions', () {
    test('update on change, delete on clear of an existing key, nothing on unchanged', () {
      final original = {'TITLE': 'Old', 'ARTIST': 'A', 'GENRE': 'Rock', 'YEAR': '1999'};
      final form = {'TITLE': 'New', 'ARTIST': 'A', 'GENRE': '', 'YEAR': '1999'};
      expect(
        ForgeStagedEdits.buildActions(original: original, form: form),
        [const ForgeDelete('GENRE'), const ForgeUpdate('TITLE', 'New')],
      );
    });

    test('clearing a key that was never present is not a delete', () {
      final actions = ForgeStagedEdits.buildActions(
        original: {'TITLE': 'T'},
        form: {'TITLE': 'T', 'GENRE': ''},
      );
      expect(actions, isEmpty);
    });

    test('filling an empty field is an upsert update, not a refused NoSuchKey', () {
      final actions = ForgeStagedEdits.buildActions(
        original: {'TITLE': 'T', 'GENRE': ''},
        form: {'TITLE': 'T', 'GENRE': 'Rock'},
      );
      expect(actions, [const ForgeUpdate('GENRE', 'Rock')]);
    });

    test('numeric normalisation makes 03 and 3 the same value', () {
      final actions = ForgeStagedEdits.buildActions(
        original: {'TRACK': '3'},
        form: {'TRACK': '03'},
      );
      expect(actions, isEmpty);
    });

    test('two-digit years compare through the Poweramp rule: 99 is 1999', () {
      expect(
        ForgeStagedEdits.buildActions(
          original: {'YEAR': '99'},
          form: {'YEAR': '1999'},
        ),
        isEmpty,
      );
      expect(
        ForgeStagedEdits.buildActions(
          original: {'YEAR': '05'},
          form: {'YEAR': '2005'},
        ),
        isEmpty,
      );
    });

    test('distinct two-digit years still stage an update', () {
      expect(
        ForgeStagedEdits.buildActions(
          original: {'YEAR': '98'},
          form: {'YEAR': '99'},
        ),
        [const ForgeUpdate('YEAR', '99')],
      );
    });

    test('artwork deltas: replace on new art, delete on cleared art, none on identical', () {
      final replace = ForgeStagedEdits.buildActions(
        original: {'ARTWORK_BASE64': _jpegBase64},
        form: {'ARTWORK_BASE64': _pngBase64},
      );
      expect(replace, [ForgeImageReplace(_pngBase64)]);
      final remove = ForgeStagedEdits.buildActions(
        original: {'ARTWORK_BASE64': _jpegBase64},
        form: {'ARTWORK_BASE64': ''},
      );
      expect(remove, [const ForgeImageDelete()]);
      final same = ForgeStagedEdits.buildActions(
        original: {'ARTWORK_BASE64': _jpegBase64},
        form: {'ARTWORK_BASE64': _jpegBase64},
      );
      expect(same, isEmpty);
    });
  });

  group('ForgeStagedEdits.diffPreview', () {
    test('renders old to new lines for every kind', () {
      final original = {'TITLE': 'Old', 'GENRE': 'Rock', 'ARTWORK_BASE64': _jpegBase64};
      final actions = [
        const ForgeUpdate('TITLE', 'New'),
        const ForgeDelete('GENRE'),
        const ForgeImageDelete(),
      ];
      final diff = ForgeStagedEdits.diffPreview(original: original, actions: actions);
      expect(
        ForgeStagedEdits.renderDiff(diff),
        'ARTWORK: [embedded] → [removed]\n'
        'GENRE: "Rock" → [removed]\n'
        'TITLE: "Old" → "New"',
      );
    });
  });

  group('ForgeEditExecutor.validateOne', () {
    test('update to the same value is NoChange, including numeric normalisation', () {
      final check = ForgeEditExecutor.validateOne(
        const ForgeUpdate('TRACK', '03'),
        {'TRACK': '3'},
        writable: true,
      );
      expect(check.validation, ForgeValidation.noChange);
      expect(check.isNoOp, isTrue);
    });

    test('update of YEAR 99 to 1999 is NoChange under the two-digit rule', () {
      final check = ForgeEditExecutor.validateOne(
        const ForgeUpdate('YEAR', '1999'),
        {'YEAR': '99'},
        writable: true,
      );
      expect(check.validation, ForgeValidation.noChange);
      expect(check.isNoOp, isTrue);
    });

    test('unparseable YEAR values still compare on their first four characters', () {
      final same = ForgeEditExecutor.validateOne(
        const ForgeUpdate('YEAR', 'unknown'),
        {'YEAR': 'unknown'},
        writable: true,
      );
      expect(same.validation, ForgeValidation.noChange);
      final different = ForgeEditExecutor.validateOne(
        const ForgeUpdate('YEAR', 'unknown'),
        {'YEAR': ''},
        writable: true,
      );
      expect(different.validation, ForgeValidation.valid);
    });

    test('update of an unknown key is refused loudly, never mis-mapped', () {
      final check = ForgeEditExecutor.validateOne(
        const ForgeUpdate('BOGUS_KEY', 'x'),
        {},
        writable: true,
      );
      expect(check.validation, ForgeValidation.unknownKey);
      expect(check.actionable, isFalse);
    });

    test('delete of an absent key is NoSuchKey', () {
      final check = ForgeEditExecutor.validateOne(
        const ForgeDelete('GENRE'),
        {'TITLE': 'T'},
        writable: true,
      );
      expect(check.validation, ForgeValidation.noSuchKey);
    });

    test('image delete with no artwork is NoSuchKey', () {
      final check = ForgeEditExecutor.validateOne(
        const ForgeImageDelete(),
        {'TITLE': 'T'},
        writable: true,
      );
      expect(check.validation, ForgeValidation.noSuchKey);
    });

    test('image replace validates its bytes: bad base64, empty, non-image', () {
      for (final bad in ['!!!not-base64!!!', '', _textBase64]) {
        final check = ForgeEditExecutor.validateOne(
          ForgeImageReplace(bad),
          {'TITLE': 'T'},
          writable: true,
        );
        expect(check.validation, ForgeValidation.invalidImage,
            reason: 'base64 "$bad" must be invalidImage');
      }
      expect(
        ForgeEditExecutor
            .validateOne(ForgeImageReplace(_jpegBase64), {}, writable: true)
            .validation,
        ForgeValidation.valid,
      );
    });

    test('image replace identical to current artwork is alreadyExisted', () {
      final check = ForgeEditExecutor.validateOne(
        ForgeImageReplace(_jpegBase64),
        {'ARTWORK_BASE64': _jpegBase64},
        writable: true,
      );
      expect(check.validation, ForgeValidation.alreadyExisted);
      expect(check.isNoOp, isTrue);
    });

    test('every action is readOnly when the file cannot be written', () {
      final check = ForgeEditExecutor.validateOne(
        const ForgeUpdate('TITLE', 'New'),
        {'TITLE': 'Old'},
        writable: false,
      );
      expect(check.validation, ForgeValidation.readOnly);
    });
  });

  group('ForgeEditExecutor.normalizedForCompare', () {
    test('YEAR goes through the two-digit rule with a first-four fallback', () {
      expect(
        ForgeEditExecutor.normalizedForCompare('YEAR', '99'),
        ForgeEditExecutor.normalizedForCompare('YEAR', '1999'),
      );
      expect(
        ForgeEditExecutor.normalizedForCompare('YEAR', '05'),
        ForgeEditExecutor.normalizedForCompare('YEAR', '2005'),
      );
      expect(ForgeEditExecutor.normalizedForCompare('YEAR', '21'), '1921');
      expect(ForgeEditExecutor.normalizedForCompare('YEAR', '20'), '2020');
      expect(
        ForgeEditExecutor.normalizedForCompare('YEAR', '0'),
        ForgeEditExecutor.normalizedForCompare('YEAR', '00'),
      );
      expect(
        ForgeEditExecutor.normalizedForCompare('YEAR', 'unknown'),
        'unkn',
      );
      expect(
        ForgeEditExecutor.normalizedForCompare('YEAR', '1998-05-03'),
        '1998',
      );
    });
  });

  group('ForgeEditExecutor.applyToFile', () {
    test('one write with only the delta, then verified', () async {
      final store = _FakeTagStore();
      store.store['/tmp/a.mp3'] = {'TITLE': 'Old', 'ARTIST': 'A', 'GENRE': 'Rock'};
      final result = await ForgeEditExecutor.applyToFile(
        '/tmp/a.mp3',
        [const ForgeUpdate('TITLE', 'New'), const ForgeDelete('GENRE')],
        read: store.read,
        write: store.write,
      );
      expect(result.ok, isTrue);
      expect(result.outcome, ForgeEditOutcome.applied);
      expect(store.writes['/tmp/a.mp3'], hasLength(1));
      expect(store.writes['/tmp/a.mp3']!.single,
          {'TITLE': 'New', 'GENRE': ''});
      expect(store.store['/tmp/a.mp3'], {'TITLE': 'New', 'ARTIST': 'A'});
    });

    test('all NoChange short-circuits: no write at all', () async {
      final store = _FakeTagStore();
      store.store['/tmp/a.mp3'] = {'TITLE': 'Same'};
      final result = await ForgeEditExecutor.applyToFile(
        '/tmp/a.mp3',
        [const ForgeUpdate('TITLE', 'Same')],
        read: store.read,
        write: store.write,
      );
      expect(result.outcome, ForgeEditOutcome.skippedNoChange);
      expect(result.ok, isTrue);
      expect(store.writes['/tmp/a.mp3'], isNull);
    });

    test('native refusal is failed, ok is false, no success reported', () async {
      final store = _FakeTagStore()..failWrites = true;
      store.store['/tmp/a.mp3'] = {'TITLE': 'Old'};
      final result = await ForgeEditExecutor.applyToFile(
        '/tmp/a.mp3',
        [const ForgeUpdate('TITLE', 'New')],
        read: store.read,
        write: store.write,
      );
      expect(result.outcome, ForgeEditOutcome.failed);
      expect(result.ok, isFalse);
      expect(result.committed, isFalse);
    });

    test('a dropped field is caught by the read-back check', () async {
      final store = _FakeTagStore()..drop('/tmp/a.mp3', 'TRACK');
      store.store['/tmp/a.mp3'] = {'TITLE': 'T'};
      final result = await ForgeEditExecutor.applyToFile(
        '/tmp/a.mp3',
        [const ForgeUpdate('TITLE', 'T2'), const ForgeUpdate('TRACK', '4')],
        read: store.read,
        write: store.write,
      );
      expect(result.outcome, ForgeEditOutcome.appliedWithMismatch);
      expect(result.ok, isFalse);
      expect(result.committed, isTrue);
      expect(result.mismatches, contains('TRACK'));
    });

    test('a delete the store kept is caught by the read-back check', () async {
      final store = _FakeTagStore()..drop('/tmp/a.mp3', 'GENRE');
      store.store['/tmp/a.mp3'] = {'TITLE': 'T', 'GENRE': 'Rock'};
      final result = await ForgeEditExecutor.applyToFile(
        '/tmp/a.mp3',
        [const ForgeDelete('GENRE')],
        read: store.read,
        write: store.write,
      );
      expect(result.outcome, ForgeEditOutcome.appliedWithMismatch);
      expect(result.mismatches, contains('GENRE'));
    });

    test('refused-only actions write nothing', () async {
      final store = _FakeTagStore();
      store.store['/tmp/a.mp3'] = {'TITLE': 'T'};
      final result = await ForgeEditExecutor.applyToFile(
        '/tmp/a.mp3',
        [const ForgeDelete('GENRE')],
        read: store.read,
        write: store.write,
      );
      expect(result.outcome, ForgeEditOutcome.refused);
      expect(result.ok, isFalse);
      expect(store.writes['/tmp/a.mp3'], isNull);
    });

    test('unwritable extension refuses before any read or write', () async {
      final store = _FakeTagStore();
      final result = await ForgeEditExecutor.applyToFile(
        '/tmp/a.txt',
        [const ForgeUpdate('TITLE', 'New')],
        read: store.read,
        write: store.write,
      );
      expect(result.outcome, ForgeEditOutcome.refused);
      expect(result.refused.single.validation, ForgeValidation.readOnly);
      expect(store.writes['/tmp/a.txt'], isNull);
    });

    test('ReplayGain keys validate, write, and verify like any other key', () async {
      final store = _FakeTagStore();
      store.store['/tmp/a.mp3'] = {'TITLE': 'T'};
      final result = await ForgeEditExecutor.applyToFile(
        '/tmp/a.mp3',
        [const ForgeUpdate('REPLAYGAIN_TRACK_GAIN', '-6.50 dB')],
        read: store.read,
        write: store.write,
      );
      expect(result.outcome, ForgeEditOutcome.applied);
      expect(store.store['/tmp/a.mp3']!['REPLAYGAIN_TRACK_GAIN'], '-6.50 dB');
    });
  });

  group('ForgeEditExecutor batch', () {
    test('collapseDisplay shows a value only when all files agree', () {
      final collapsed = ForgeEditExecutor.collapseDisplay(
        [
          {'TITLE': 'Same', 'ARTIST': 'A'},
          {'TITLE': 'Same', 'ARTIST': 'B'},
          {'TITLE': 'Same'},
        ],
        ['TITLE', 'ARTIST', 'GENRE'],
      );
      expect(collapsed, {'TITLE': 'Same', 'ARTIST': '', 'GENRE': ''});
    });

    test('an unwritable file refuses the whole batch before any write', () async {
      final store = _FakeTagStore();
      store.store['/tmp/a.mp3'] = {'TITLE': 'Old'};
      final result = await ForgeEditExecutor.applyBatch(
        ['/tmp/a.mp3', '/tmp/b.txt'],
        [const ForgeUpdate('TITLE', 'New')],
        read: store.read,
        write: store.write,
      );
      expect(result.ok, isFalse);
      expect(result.unwritable, ['/tmp/b.txt']);
      expect(result.files, isEmpty);
      expect(store.writes['/tmp/a.mp3'], isNull);
    });

    test('partial failure is explicit per file, no rollback pretence', () async {
      final store = _FakeTagStore()..drop('/tmp/b.mp3', 'TITLE');
      store.store['/tmp/a.mp3'] = {'TITLE': 'Old'};
      store.store['/tmp/b.mp3'] = {'TITLE': 'Old'};
      final result = await ForgeEditExecutor.applyBatch(
        ['/tmp/a.mp3', '/tmp/b.mp3'],
        [const ForgeUpdate('TITLE', 'New')],
        read: store.read,
        write: store.write,
      );
      expect(result.ok, isFalse);
      expect(result.files[0].outcome, ForgeEditOutcome.applied);
      expect(result.files[1].outcome, ForgeEditOutcome.appliedWithMismatch);
      expect(result.failedFiles, [result.files[1]]);
      expect(store.store['/tmp/a.mp3']!['TITLE'], 'New');
      expect(store.store['/tmp/b.mp3']!['TITLE'], 'Old');
    });
  });

  group('ForgeEditExecutor.applyToFile (default writer: C10 status path)', () {
    test('native partial (status 2) proceeds to read-back and reports appliedWithMismatch, never failed', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_id3, (call) async {
        expect(call.method, 'writeTags');
        return 2;
      });
      addTearDown(() => TestDefaultBinaryMessengerBinding.instance
          .defaultBinaryMessenger
          .setMockMethodCallHandler(_id3, null));
      const path = '/tmp/forge-edit-partial.mp3';
      File(path).createSync(recursive: true);
      addTearDown(() {
        try {
          File(path).deleteSync();
        } catch (_) {}
      });
      // The native layer dropped the update: the re-read still shows Old.
      Future<Map<String, String>> read(String p) async =>
          {'TITLE': 'Old'};
      final result = await ForgeEditExecutor.applyToFile(
        path,
        [const ForgeUpdate('TITLE', 'New')],
        read: read,
      );
      expect(result.outcome, ForgeEditOutcome.appliedWithMismatch);
      expect(result.ok, isFalse);
      expect(result.committed, isTrue);
      expect(result.mismatches, contains('TITLE'));
    });

    test('missing file fails via the pre-check without calling the channel', () async {
      var calls = 0;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_id3, (call) async {
        calls++;
        return 0;
      });
      addTearDown(() => TestDefaultBinaryMessengerBinding.instance
          .defaultBinaryMessenger
          .setMockMethodCallHandler(_id3, null));
      final result = await ForgeEditExecutor.applyToFile(
        '/tmp/forge-edit-missing.mp3',
        [const ForgeUpdate('TITLE', 'New')],
        read: (_) async => {'TITLE': 'Old'},
      );
      expect(calls, 0);
      expect(result.outcome, ForgeEditOutcome.failed);
      expect(result.ok, isFalse);
      expect(result.detail, contains('does not exist'));
    });
  });
}
