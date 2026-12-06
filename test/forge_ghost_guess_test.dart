// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/feedback_settings.dart';
import 'package:sovereign_tagger/core/forge_request.dart';
import 'package:sovereign_tagger/core/sentinel_scanner.dart';
import 'package:sovereign_tagger/screens/main_shell.dart';
import 'package:sovereign_tagger/services/ghost_brain.dart';
import 'package:sovereign_tagger/tabs/tab_forge.dart';

class _SearchCall {
  final String path;
  final String displayName;
  final String album;
  final bool allowIndexing;
  final completion = Completer<List<GhostProposal>>();

  _SearchCall({required this.path, required this.displayName, required this.album, required this.allowIndexing});
}

class _ForgeHarness {
  final Directory directory;
  final searches = <_SearchCall>[];
  final reads = <String>[];
  final tags = <String, Map<String, String>>{};
  final pendingReads = <String, Completer<Map<String, String>>>{};
  bool warm = false;
  late final String first = _file('ghost-a.mp3');
  late final String second = _file('ghost-b.mp3');
  late final GhostProposal older = _proposal('candidate-a.mp3', 'Test Track 01');
  late final GhostProposal newer = _proposal('candidate-b.mp3', 'Test Track 02');

  _ForgeHarness(this.directory);

  String _file(String name) {
    final file = File('${directory.path}/$name');
    file.writeAsBytesSync(<int>[0x49, 0x44, 0x33]);
    return file.path;
  }

  GhostProposal _proposal(String name, String title) => GhostProposal(
    track: GhostTrack(path: _file(name), title: title, artist: 'SAMPLE ANCESTOR A', album: 'Test Album'),
    score: 0.8,
    snippet: 'Synthetic library candidate',
  );

  Future<List<GhostProposal>> search({
    required String path,
    required String displayName,
    required String album,
    required bool allowIndexing,
  }) {
    final call = _SearchCall(path: path, displayName: displayName, album: album, allowIndexing: allowIndexing);
    searches.add(call);
    return call.completion.future;
  }

  Future<Map<String, String>> readTags(String path) {
    reads.add(path);
    return pendingReads[path]?.future ?? Future.value(tags[path] ?? <String, String>{});
  }

  Future<void> open(WidgetTester tester, {String? path}) async {
    SovereignState.pendingForge.value = ForgeRequest(path: path ?? first, origin: ForgeOrigin.library);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: TabForge(ghostProposalSearch: search, ghostIndexWarm: () => warm, tagReader: readTags)),
    ));
    await _pump(tester);
  }

  Future<void> mount(WidgetTester tester, String path) async {
    SovereignState.pendingForge.value = ForgeRequest(path: path, origin: ForgeOrigin.library);
    await _pump(tester);
  }

  Future<void> showCandidate(WidgetTester tester) async {
    warm = true;
    await open(tester);
    searches.single.completion.complete(<GhostProposal>[older]);
    await _pump(tester);
  }
}

Future<void> _pump(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump();
}

Finder _field(String label) {
  const keys = <String, ValueKey<String>>{
    'TITLE': ValueKey('forge_field_TITLE'),
    'ARTIST': ValueKey('forge_field_ARTIST'),
    'ALBUM': ValueKey('forge_field_ALBUM'),
    'ALBUM ARTIST': ValueKey('forge_field_ALBUM_ARTIST'),
    'GENRE': ValueKey('forge_field_GENRE'),
    'TRACK': ValueKey('forge_field_TRACK'),
    'YEAR': ValueKey('forge_field_YEAR'),
  };
  final key = keys[label];
  if (key == null) throw ArgumentError('No keyed forge field for label $label');
  return find.byKey(key);
}

Finder _button(String label) {
  const keys = <String, ValueKey<String>>{
    'USE THIS': ValueKey('forge_ghost_use_this'),
    'DISMISS': ValueKey('forge_ghost_dismiss'),
    'RETRY GUESS': ValueKey('forge_ghost_retry'),
  };
  final key = keys[label];
  if (key == null) throw ArgumentError('No keyed forge button for label $label');
  return find.byKey(key);
}

String _value(WidgetTester tester, String label) => tester.widget<TextField>(_field(label)).controller!.text;

Future<void> _tap(WidgetTester tester, String label) async {
  await tester.ensureVisible(_button(label));
  await tester.tap(_button(label));
  await _pump(tester);
}

Future<void> _edit(WidgetTester tester, String label, String value) async {
  await tester.ensureVisible(_field(label));
  await tester.enterText(_field(label), value);
  await _pump(tester);
}

Future<void> _eject(WidgetTester tester) async {
  final button = find.byTooltip('EJECT (ORIGINAL UNTOUCHED)');
  await tester.ensureVisible(button);
  await tester.tap(button);
  await _pump(tester);
}

Future<void> _finish(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await _pump(tester);
  expect(tester.takeException(), isNull);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const storage = MethodChannel('com.sovereign.tagger/storage');
  const id3 = MethodChannel('com.sovereign.tagger/id3');
  final nativeTagCalls = <MethodCall>[];
  final root = Directory('${Directory.current.path}/build/forge_ghost_guess_fixtures');
  late _ForgeHarness harness;
  late bool haptics;

  setUp(() {
    root.createSync(recursive: true);
    harness = _ForgeHarness(root.createTempSync('case-'));
    haptics = FeedbackSettings.haptics.value;
    FeedbackSettings.haptics.value = false;
    SovereignState.pendingForge.value = null;
    SovereignState.forgeQueue.clear();
    nativeTagCalls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(storage, (call) async {
      if (call.method == 'getTempDirectory') return root.path;
      throw StateError('Unexpected storage call: ${call.method}');
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(id3, (call) async {
      nativeTagCalls.add(call);
      return null;
    });
  });

  tearDown(() {
    SovereignState.pendingForge.value = null;
    SovereignState.forgeQueue.clear();
    FeedbackSettings.haptics.value = haptics;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(storage, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(id3, null);
    expect(nativeTagCalls, isEmpty);
    harness.directory.deleteSync(recursive: true);
  });

  testWidgets('cold mount never starts a search and explicit retry allows indexing', (tester) async {
    await harness.open(tester);

    expect(harness.searches, isEmpty);
    expect(harness.reads, <String>[harness.first]);
    expect(find.textContaining('INDEX IS COLD'), findsOneWidget);
    expect(_value(tester, 'TITLE'), isEmpty);

    await _tap(tester, 'RETRY GUESS');
    expect(harness.searches.single.allowIndexing, isTrue);
    expect(harness.searches.single.path, harness.first);
    harness.searches.single.completion.complete(<GhostProposal>[harness.older]);
    await _pump(tester);

    expect(find.textContaining('Test Track 01'), findsOneWidget);
    expect(_value(tester, 'TITLE'), isEmpty);
    expect(find.text('UNSAVED'), findsNothing);
    await _finish(tester);
  });

  testWidgets('warm mount searches without indexing and never applies or writes automatically', (tester) async {
    harness.warm = true;
    harness.tags[harness.first] = <String, String>{'ALBUM': 'Mounted Album'};
    await harness.open(tester);

    final call = harness.searches.single;
    expect(call.allowIndexing, isFalse);
    expect(call.path, harness.first);
    expect(call.displayName, 'ghost-a.mp3');
    expect(call.album, 'Mounted Album');
    call.completion.complete(<GhostProposal>[harness.older]);
    await _pump(tester);

    expect(find.byKey(const ValueKey('forge_ghost_use_this')), findsOneWidget);
    expect(_value(tester, 'TITLE'), isEmpty);
    expect(_value(tester, 'ARTIST'), isEmpty);
    expect(_value(tester, 'ALBUM'), 'Mounted Album');
    expect(harness.reads, <String>[harness.first]);
    expect(find.text('UNSAVED'), findsNothing);
    await _finish(tester);
  });

  testWidgets('updating callbacks preserves the mounted element and never retries during build', (tester) async {
    await harness.open(tester);
    final state = tester.state(find.byType(TabForge));
    final replacementCalls = <_SearchCall>[];
    var warmChecks = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: TabForge(
        ghostIndexWarm: () {
          warmChecks++;
          return true;
        },
        ghostProposalSearch: ({
          required String path,
          required String displayName,
          required String album,
          required bool allowIndexing,
        }) {
          final call = _SearchCall(path: path, displayName: displayName, album: album, allowIndexing: allowIndexing);
          replacementCalls.add(call);
          return call.completion.future;
        },
        tagReader: harness.readTags,
      )),
    ));
    await _pump(tester);

    expect(identical(tester.state(find.byType(TabForge)), state), isTrue);
    expect(replacementCalls, isEmpty);
    expect(harness.searches, isEmpty);
    expect(warmChecks, 0);
    expect(find.textContaining('INDEX IS COLD'), findsOneWidget);

    await _tap(tester, 'RETRY GUESS');
    final call = replacementCalls.single;
    expect(call.path, harness.first);
    expect(call.displayName, 'ghost-a.mp3');
    expect(call.album, isEmpty);
    expect(call.allowIndexing, isTrue);
    expect(harness.searches, isEmpty);
    call.completion.complete(<GhostProposal>[harness.newer]);
    await _pump(tester);

    expect(find.textContaining('Test Track 02'), findsOneWidget);
    expect(_value(tester, 'TITLE'), isEmpty);
    await _finish(tester);
  });

  testWidgets('usable title and artist do not request an automatic guess', (tester) async {
    harness.warm = true;
    harness.tags[harness.first] = <String, String>{'TITLE': 'Test Track 01', 'ARTIST': 'SAMPLE ANCESTOR A'};
    await harness.open(tester);

    expect(harness.searches, isEmpty);
    expect(find.textContaining('GHOST GUESS'), findsNothing);
    await _finish(tester);
  });

  testWidgets('automatic completion preserves manual names entered during the search', (tester) async {
    harness.warm = true;
    await harness.open(tester);
    await _edit(tester, 'TITLE', 'Manual Title');
    await _edit(tester, 'ARTIST', 'Manual Artist');
    harness.searches.single.completion.complete(<GhostProposal>[harness.older]);
    await _pump(tester);

    expect(_value(tester, 'TITLE'), 'Manual Title');
    expect(_value(tester, 'ARTIST'), 'Manual Artist');
    expect(find.textContaining('GHOST GUESS'), findsNothing);
    await _finish(tester);
  });

  for (final samePath in <bool>[false, true]) {
    testWidgets('stale automatic result cannot replace ${samePath ? 'same-path remount' : 'another target'} proposals', (tester) async {
      harness.warm = true;
      await harness.open(tester);
      final first = harness.searches.single;

      await harness.mount(tester, samePath ? harness.first : harness.second);
      expect(harness.searches, hasLength(2));
      harness.searches.last.completion.complete(<GhostProposal>[harness.newer]);
      await _pump(tester);
      first.completion.complete(<GhostProposal>[harness.older]);
      await _pump(tester);

      expect(find.textContaining('Test Track 02'), findsOneWidget);
      expect(find.textContaining('Test Track 01'), findsNothing);
      expect(_value(tester, 'TITLE'), isEmpty);
      await _finish(tester);
    });
  }

  testWidgets('stale automatic fault cannot replace a new target loading state', (tester) async {
    harness.warm = true;
    await harness.open(tester);
    final first = harness.searches.single;
    await harness.mount(tester, harness.second);

    first.completion.completeError(StateError('obsolete search'));
    await _pump(tester);
    expect(find.textContaining('SEARCH FAULT'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    harness.searches.last.completion.complete(<GhostProposal>[harness.newer]);
    await _pump(tester);
    expect(find.textContaining('Test Track 02'), findsOneWidget);
    await _finish(tester);
  });

  testWidgets('eject invalidates an automatic search before it completes', (tester) async {
    harness.warm = true;
    await harness.open(tester);
    await _eject(tester);
    harness.searches.single.completion.complete(<GhostProposal>[harness.older]);
    await _pump(tester);

    expect(find.textContaining('Media Ejected'), findsOneWidget);
    expect(find.textContaining('GHOST GUESS'), findsNothing);
    expect(_field('TITLE'), findsNothing);
    await _finish(tester);
  });

  for (final fail in <bool>[false, true]) {
    testWidgets('disposed mount ignores its tag-read ${fail ? 'fault' : 'result'} without starting a search', (tester) async {
      harness.warm = true;
      final read = Completer<Map<String, String>>();
      harness.pendingReads[harness.first] = read;
      await harness.open(tester);
      expect(harness.reads, <String>[harness.first]);
      expect(harness.searches, isEmpty);
      await tester.pumpWidget(const SizedBox.shrink());
      if (fail) {
        read.completeError(StateError('disposed mount'));
      } else {
        read.complete(<String, String>{});
      }
      await _pump(tester);

      expect(harness.searches, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('disposed widget ignores automatic search ${fail ? 'fault' : 'result'}', (tester) async {
      harness.warm = true;
      await harness.open(tester);
      await tester.pumpWidget(const SizedBox.shrink());
      if (fail) {
        harness.searches.single.completion.completeError(StateError('disposed search'));
      } else {
        harness.searches.single.completion.complete(<GhostProposal>[harness.older]);
      }
      await _pump(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('new retry wins over an older retry ${fail ? 'fault' : 'result'}', (tester) async {
      await harness.open(tester);
      final retryButton = find.byKey(const ValueKey('forge_ghost_retry'));
      final retry = tester.widget<OutlinedButton>(retryButton).onPressed!;
      retry();
      retry();
      await _pump(tester);

      expect(harness.searches, hasLength(2));
      expect(harness.searches.every((call) => call.allowIndexing), isTrue);
      harness.searches.last.completion.complete(<GhostProposal>[harness.newer]);
      await _pump(tester);
      if (fail) {
        harness.searches.first.completion.completeError(StateError('obsolete retry'));
      } else {
        harness.searches.first.completion.complete(<GhostProposal>[harness.older]);
      }
      await _pump(tester);

      expect(find.textContaining('Test Track 02'), findsOneWidget);
      expect(find.textContaining('Test Track 01'), findsNothing);
      expect(find.textContaining('SEARCH FAULT'), findsNothing);
      await _finish(tester);
    });
  }

  for (final samePath in <bool>[false, true]) {
    testWidgets('pending USE THIS cannot fill ${samePath ? 'a same-path remount' : 'another target'}', (tester) async {
      await harness.showCandidate(tester);
      final read = Completer<Map<String, String>>();
      harness.pendingReads[harness.older.track.path] = read;
      await _tap(tester, 'USE THIS');

      await harness.mount(tester, samePath ? harness.first : harness.second);
      harness.searches.last.completion.complete(<GhostProposal>[harness.newer]);
      await _pump(tester);
      read.complete(<String, String>{'TITLE': 'Obsolete Title', 'ARTIST': 'Obsolete Artist'});
      await _pump(tester);

      expect(_value(tester, 'TITLE'), isEmpty);
      expect(_value(tester, 'ARTIST'), isEmpty);
      expect(find.text('UNSAVED'), findsNothing);
      expect(find.textContaining('Test Track 02'), findsOneWidget);
      await _finish(tester);
    });
  }

  testWidgets('dismissed choice cannot apply even if retry returns the same proposal object', (tester) async {
    await harness.showCandidate(tester);
    final read = Completer<Map<String, String>>();
    harness.pendingReads[harness.older.track.path] = read;
    await _tap(tester, 'USE THIS');
    await _tap(tester, 'DISMISS');

    expect(find.textContaining('DISMISSED'), findsOneWidget);
    await _tap(tester, 'RETRY GUESS');
    harness.searches.last.completion.complete(<GhostProposal>[harness.older]);
    await _pump(tester);
    read.complete(<String, String>{'TITLE': 'Obsolete Title', 'ARTIST': 'Obsolete Artist'});
    await _pump(tester);

    expect(_value(tester, 'TITLE'), isEmpty);
    expect(_value(tester, 'ARTIST'), isEmpty);
    expect(find.byKey(const ValueKey('forge_ghost_use_this')), findsOneWidget);
    expect(find.text('UNSAVED'), findsNothing);
    await _finish(tester);
  });

  testWidgets('dismiss alone invalidates an asynchronous USE THIS read', (tester) async {
    await harness.showCandidate(tester);
    final read = Completer<Map<String, String>>();
    harness.pendingReads[harness.older.track.path] = read;
    await _tap(tester, 'USE THIS');
    await _tap(tester, 'DISMISS');
    read.complete(<String, String>{'TITLE': 'Obsolete Title', 'ARTIST': 'Obsolete Artist'});
    await _pump(tester);

    expect(_value(tester, 'TITLE'), isEmpty);
    expect(find.textContaining('DISMISSED'), findsOneWidget);
    expect(find.text('UNSAVED'), findsNothing);
    await _finish(tester);
  });

  for (final dispose in <bool>[false, true]) {
    testWidgets('${dispose ? 'dispose' : 'eject'} invalidates an asynchronous USE THIS read', (tester) async {
      await harness.showCandidate(tester);
      final read = Completer<Map<String, String>>();
      harness.pendingReads[harness.older.track.path] = read;
      await _tap(tester, 'USE THIS');
      if (dispose) {
        await tester.pumpWidget(const SizedBox.shrink());
      } else {
        await _eject(tester);
      }
      read.complete(<String, String>{'TITLE': 'Obsolete Title', 'ARTIST': 'Obsolete Artist'});
      await _pump(tester);

      expect(_field('TITLE'), findsNothing);
      expect(find.textContaining('GHOST GUESS'), findsNothing);
      await _finish(tester);
    });
  }

  testWidgets('USE THIS fills only missing untouched fields and preserves edits during its read', (tester) async {
    harness.tags[harness.first] = <String, String>{'ALBUM': 'Mounted Album', 'YEAR': '2001'};
    await harness.showCandidate(tester);
    final read = Completer<Map<String, String>>();
    harness.pendingReads[harness.older.track.path] = read;
    await _tap(tester, 'USE THIS');

    await _edit(tester, 'TITLE', 'Manual Title');
    await _edit(tester, 'ARTIST', 'Unknown Artist');
    await _edit(tester, 'GENRE', 'Manual Genre');
    await _edit(tester, 'GENRE', '');
    read.complete(<String, String>{
      'TITLE': 'Candidate Title',
      'ARTIST': 'Candidate Artist',
      'ALBUM': 'Candidate Album',
      'YEAR': '2026',
      'GENRE': 'Candidate Genre',
      'ALBUM_ARTIST': 'Candidate Album Artist',
      'TRACK': '7',
    });
    await _pump(tester);

    expect(_value(tester, 'TITLE'), 'Manual Title');
    expect(_value(tester, 'ARTIST'), 'Unknown Artist');
    expect(_value(tester, 'GENRE'), isEmpty);
    expect(_value(tester, 'ALBUM'), 'Mounted Album');
    expect(_value(tester, 'YEAR'), '2001');
    expect(_value(tester, 'ALBUM ARTIST'), 'Candidate Album Artist');
    expect(_value(tester, 'TRACK'), '7');
    expect(find.text('UNSAVED'), findsOneWidget);
    expect(find.textContaining('GHOST GUESS APPLIED'), findsOneWidget);
    expect(harness.reads, <String>[harness.first, harness.older.track.path]);
    await _finish(tester);
  });

  testWidgets('USE THIS explicitly fills unknown names but never saves them', (tester) async {
    harness.tags[harness.first] = <String, String>{'TITLE': 'Unknown Title', 'ARTIST': 'Unknown Artist'};
    await harness.showCandidate(tester);
    harness.tags[harness.older.track.path] = <String, String>{'TITLE': 'Test Track 01', 'ARTIST': 'SAMPLE ANCESTOR A'};

    await _tap(tester, 'USE THIS');

    expect(_value(tester, 'TITLE'), 'Test Track 01');
    expect(_value(tester, 'ARTIST'), 'SAMPLE ANCESTOR A');
    expect(find.text('UNSAVED'), findsOneWidget);
    expect(find.textContaining('GHOST GUESS APPLIED'), findsOneWidget);
    await _finish(tester);
  });
}
