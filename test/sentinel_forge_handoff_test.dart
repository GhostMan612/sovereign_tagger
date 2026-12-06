// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/forge_request.dart';
import 'package:sovereign_tagger/core/ghost_commands.dart';
import 'package:sovereign_tagger/screens/main_shell.dart';
import 'package:sovereign_tagger/screens/sentinel_screen.dart';
import 'package:sovereign_tagger/services/ghost_world.dart';
import 'package:sovereign_tagger/services/sentinel_store.dart';

const _pathProvider = MethodChannel('plugins.flutter.io/path_provider');
const _embeddings = MethodChannel('com.sovereign.tagger/embeddings');
const _mediaChannels = [
  MethodChannel('com.sovereign.tagger/id3'),
  MethodChannel('com.sovereign.tagger/storage'),
  MethodChannel('com.sovereign.tagger/spider'),
  MethodChannel('com.sovereign.tagger/acrcloud'),
];
const _syntheticMedia = [83, 65, 77, 80, 76, 69, 32, 65];

SentinelHit _hit(Directory sandbox, {
  String id = 'sentinel-forge-a',
  String uri = 'content://media/external/audio/media/101',
  bool hasPath = true,
}) {
  return SentinelHit(
    id: id,
    uri: uri,
    path: hasPath ? '${sandbox.path}/$id.flac' : '',
    size: _syntheticMedia.length,
    dateAdded: 0,
    displayName: '$id.flac',
    expectedName: '01 - SAMPLE ANCESTOR A · Test Track 01.flac',
    issues: const [SentinelIssue.nameMismatch],
    severity: 'low',
    tagSnapshot: const SentinelTagSnapshot(
      title: 'Test Track 01',
      artist: 'SAMPLE ANCESTOR A',
      albumArtist: 'SAMPLE ANCESTOR A',
      album: 'Test Album 01',
      track: '1',
    ),
    evidence: const {'fixture': 'synthetic'},
    firstSeen: '2026-12-01T00:00:00Z',
    lastSeen: '2026-12-01T00:00:00Z',
    scanId: 'synthetic-forge-handoff',
  );
}

Future<void> _openScreen(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(1000, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(MaterialApp(
    home: Builder(builder: (context) => Scaffold(
      body: ElevatedButton(
        key: const ValueKey('test_open_sentinel'),
        onPressed: () => Navigator.of(context).push<void>(
          MaterialPageRoute<void>(builder: (_) => const SentinelScreen()),
        ),
        child: const Text('OPEN_SENTINEL'),
      ),
    )),
  ));
  await tester.tap(find.byKey(const ValueKey('test_open_sentinel')));
  await tester.pumpAndSettle(const Duration(seconds: 10));
  await tester.runAsync(() async {
    await SentinelStore.instance.ensureLoaded();
    await Future<void>.delayed(Duration.zero);
  });
  await tester.pumpAndSettle(const Duration(seconds: 10));
  expect(find.byType(SentinelScreen), findsOneWidget);
}

void _expectRequest(SentinelHit hit, List<ForgeRequest> requests) {
  expect(requests, hasLength(1));
  final request = SovereignState.pendingForge.value;
  expect(request, same(requests.single));
  expect(request!.path, hit.path);
  expect(request.origin, ForgeOrigin.library);
  expect(request.originUri, hit.uri.isEmpty ? null : hit.uri);
  expect(request.suggestedFileName, hit.expectedName);
  expect(request.prefill, isEmpty);
  expect(request.autoTask, ForgeAutoTask.none);
  expect(SovereignState.currentTab.value, 1);
  expect(SovereignState.forgeQueue, isEmpty);
}

void _expectAudit(SentinelHit hit, String source) {
  final audit = (hit.evidence['ghost'] as List).single as Map;
  expect(audit['action'], 'open_in_forge');
  expect(audit['source'], source);
  expect(audit['reason'], 'Operator asked Ghost to open in Forge');
  expect(DateTime.tryParse(audit['at'] as String)?.isUtc, isTrue);
}

void _expectScreenAudit(SentinelHit hit, String action, String reason) {
  final audit = (hit.evidence['ghost'] as List).single as Map;
  expect(audit['action'], action);
  expect(audit['source'], 'sentinel/screen');
  expect(audit['reason'], reason);
  expect(DateTime.tryParse(audit['at'] as String)?.isUtc, isTrue);
}

PopupMenuButton<String> _menuControl(WidgetTester tester, SentinelHit hit) {
  final row = find.byKey(ValueKey('sentinel_hit_${hit.id}'));
  final menu = find.descendant(
    of: row,
    matching: find.byWidgetPredicate((widget) => widget is PopupMenuButton<String>),
  );
  return tester.widget<PopupMenuButton<String>>(menu);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final store = SentinelStore.instance;
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final requests = <ForgeRequest>[];
  final nativeCalls = <String>[];
  late Directory sandbox;
  late SentinelHit hit;
  late SentinelHit missingPath;
  late AppGhostWorld world;
  late Completer<void> requestReceived;

  void recordRequest() {
    final request = SovereignState.pendingForge.value;
    if (request == null) return;
    requests.add(request);
    if (!requestReceived.isCompleted) requestReceived.complete();
  }

  void expectNoMediaMutation() {
    expect(nativeCalls, isEmpty);
    expect(File(hit.path).readAsBytesSync(), _syntheticMedia);
    expect(File('${sandbox.path}/${hit.expectedName}').existsSync(), isFalse);
  }

  Map<String, dynamic> persistedHit(String id) {
    final payload = jsonDecode(
      File('${sandbox.path}/${SentinelStore.fileName}').readAsStringSync(),
    ) as Map<String, dynamic>;
    return (payload['hits'] as List)
        .cast<Map<String, dynamic>>()
        .singleWhere((entry) => entry['id'] == id);
  }

  Future<void> waitForScreenAudit(WidgetTester tester, String id, String action) async {
    await tester.runAsync(() async {
      final deadline = DateTime.now().add(const Duration(seconds: 5));
      while (true) {
        final trail = (persistedHit(id)['evidence'] as Map?)?['ghost'];
        if (trail is List && trail.any((entry) => entry is Map && entry['action'] == action)) return;
        if (DateTime.now().isAfter(deadline)) {
          fail('Timed out waiting for $action audit entry on $id');
        }
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    });
    await tester.pumpAndSettle(const Duration(seconds: 10));
  }

  setUpAll(() {
    final build = Directory('build')..createSync(recursive: true);
    sandbox = build.createTempSync('sentinel_forge_handoff_').absolute;
  });

  setUp(() async {
    messenger.setMockMethodCallHandler(_pathProvider, (call) async {
      switch (call.method) {
        case 'getApplicationDocumentsDirectory':
        case 'getApplicationSupportDirectory':
          return sandbox.path;
        default:
          throw StateError('Unexpected path-provider method ${call.method}');
      }
    });
    messenger.setMockMethodCallHandler(_embeddings, (call) async {
      if (call.method == 'status') return {'loaded': false, 'filesReady': false};
      throw StateError('Unexpected embedding method ${call.method}');
    });
    world = AppGhostWorld(() => throw StateError('Forge handoff must use the tab bus'));
    await store.ensureLoaded();
    SentinelStore.onOpenInForge = null;
    SovereignState.pendingForge.value = null;
    SovereignState.currentTab.value = 4;
    SovereignState.forgeQueue.clear();
    GhostCommandBus.lastMountedForgePath = null;
    requests.clear();
    nativeCalls.clear();
    requestReceived = Completer<void>();
    SovereignState.pendingForge.addListener(recordRequest);
    for (final channel in _mediaChannels) {
      messenger.setMockMethodCallHandler(channel, (call) async {
        nativeCalls.add('${channel.name}/${call.method}');
        throw PlatformException(code: 'SYNTHETIC_MEDIA_ONLY');
      });
    }
    await store.removeAll(store.allHits.map((entry) => entry.id).toList());
    hit = _hit(sandbox);
    missingPath = _hit(sandbox, id: 'sentinel-forge-no-path', hasPath: false);
    File(hit.path).writeAsBytesSync(_syntheticMedia);
    await store.upsertAll([hit, missingPath]);
  });

  tearDown(() async {
    SovereignState.pendingForge.removeListener(recordRequest);
    SentinelStore.onOpenInForge = null;
    SovereignState.pendingForge.value = null;
    SovereignState.currentTab.value = 0;
    SovereignState.forgeQueue.clear();
    GhostCommandBus.lastMountedForgePath = null;
    await store.saveAtomically();
    for (final channel in _mediaChannels) {
      messenger.setMockMethodCallHandler(channel, null);
    }
    messenger.setMockMethodCallHandler(_pathProvider, null);
    messenger.setMockMethodCallHandler(_embeddings, null);
  });

  tearDownAll(() {
    if (sandbox.existsSync()) sandbox.deleteSync(recursive: true);
  });

  testWidgets('real Sentinel screen registers its Forge callback only while mounted', (tester) async {
    expect(SentinelStore.onOpenInForge, isNull);

    await _openScreen(tester);

    expect(SentinelStore.onOpenInForge, isNotNull);
    expect(
      find.descendant(
        of: find.byKey(ValueKey('sentinel_hit_${hit.id}')),
        matching: find.text(hit.displayName),
      ),
      findsOneWidget,
    );
    expect(requests, isEmpty);
    expect(store.byId(hit.id)!.status, SentinelStatus.open);
    expect(SovereignState.currentTab.value, 4);

    await tester.pageBack();
    await tester.pumpAndSettle(const Duration(seconds: 10));

    expect(find.byType(SentinelScreen), findsNothing);
    expect(SentinelStore.onOpenInForge, isNull);
    expect(requests, isEmpty);
    expectNoMediaMutation();
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Ghost uses the real screen callback for one prefill-only Forge handoff', (tester) async {
    await _openScreen(tester);
    expect(SentinelStore.onOpenInForge, isNotNull);

    final opened = await tester.runAsync(() async {
      final result = await world.sentinelOpenInForge(hit.id, source: 'ghost/voice');
      await requestReceived.future.timeout(const Duration(seconds: 5));
      await store.saveAtomically();
      return result;
    });
    await tester.pumpAndSettle(const Duration(seconds: 10));

    expect(opened, isTrue);
    _expectRequest(hit, requests);
    expect(GhostCommandBus.lastMountedForgePath, hit.path);
    expect(find.byType(SentinelScreen), findsNothing);
    expect(find.byKey(const ValueKey('test_open_sentinel')), findsOneWidget);
    expect(SentinelStore.onOpenInForge, isNull);
    final updated = store.byId(hit.id)!;
    expect(updated.status, SentinelStatus.inForge);
    expect(updated.tagSnapshot.toJson(), hit.tagSnapshot.toJson());
    expect(updated.expectedName, hit.expectedName);
    expect(updated.issues, hit.issues);
    _expectAudit(updated, 'ghost/voice');
    final saved = SentinelHit.fromJson(persistedHit(hit.id));
    expect(saved.status, SentinelStatus.inForge);
    _expectAudit(saved, 'ghost/voice');
    expectNoMediaMutation();
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('disposing an older Sentinel route preserves the newer screen Forge callback', (tester) async {
    await _openScreen(tester);
    final olderContext = tester.element(find.byType(SentinelScreen));
    final navigator = Navigator.of(olderContext);
    final olderRoute = ModalRoute.of(olderContext)!;
    final olderHandler = SentinelStore.onOpenInForge;
    unawaited(navigator.push<void>(
      MaterialPageRoute<void>(builder: (_) => const SentinelScreen()),
    ));
    await tester.pumpAndSettle(const Duration(seconds: 10));
    final newerHandler = SentinelStore.onOpenInForge;
    expect(newerHandler, isNotNull);
    expect(newerHandler, isNot(olderHandler));

    navigator.removeRoute(olderRoute);
    await tester.pumpAndSettle(const Duration(seconds: 10));

    expect(SentinelStore.onOpenInForge, same(newerHandler));
    expect(find.byType(SentinelScreen), findsOneWidget);
    final opened = await tester.runAsync(() async {
      final result = await world.sentinelOpenInForge(hit.id);
      await requestReceived.future.timeout(const Duration(seconds: 5));
      await store.saveAtomically();
      return result;
    });
    await tester.pumpAndSettle(const Duration(seconds: 10));

    expect(opened, isTrue);
    _expectRequest(hit, requests);
    expect(find.byType(SentinelScreen), findsNothing);
    expect(find.byKey(const ValueKey('test_open_sentinel')), findsOneWidget);
    expect(SentinelStore.onOpenInForge, isNull);
    expect(store.byId(hit.id)!.status, SentinelStatus.inForge);
    _expectAudit(store.byId(hit.id)!, 'ghost/text');
    expectNoMediaMutation();
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('disposed screen clears its callback and Ghost falls back to the tab bus', (tester) async {
    await _openScreen(tester);
    await tester.pageBack();
    await tester.pumpAndSettle(const Duration(seconds: 10));
    expect(SentinelStore.onOpenInForge, isNull);

    final opened = await tester.runAsync(() async {
      expect(await store.sentinelOpenInForge(hit.id), isFalse);
      expect(store.byId(hit.id)!.status, SentinelStatus.open);
      expect(store.byId(hit.id)!.evidence, hit.evidence);
      expect(requests, isEmpty);
      return world.sentinelOpenInForge(hit.id);
    });
    await tester.pumpAndSettle(const Duration(seconds: 10));

    expect(opened, isTrue);
    _expectRequest(hit, requests);
    expect(find.byKey(const ValueKey('test_open_sentinel')), findsOneWidget);
    expect(SentinelStore.onOpenInForge, isNull);
    final updated = store.byId(hit.id)!;
    expect(updated.status, SentinelStatus.inForge);
    expect(updated.statusReason, 'Opened in Forge by Ghost');
    _expectAudit(updated, 'ghost/text');
    _expectAudit(SentinelHit.fromJson(persistedHit(hit.id)), 'ghost/text');
    expectNoMediaMutation();
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('screen Forge menu action only prefills and does not claim Ghost authorship', (tester) async {
    await _openScreen(tester);
    final row = find.byKey(ValueKey('sentinel_hit_${hit.id}'));
    final menu = find.descendant(
      of: row,
      matching: find.byWidgetPredicate((widget) => widget is PopupMenuButton<String>),
    );
    final control = tester.widget<PopupMenuButton<String>>(menu);
    final forgeItem = control.itemBuilder(tester.element(menu))
        .whereType<PopupMenuItem<String>>()
        .singleWhere((item) => item.value == 'forge');
    expect((forgeItem.child as Text).data, 'OPEN IN FORGE');
    await tester.runAsync(() async {
      control.onSelected!('forge');
      await requestReceived.future.timeout(const Duration(seconds: 5));
      await store.saveAtomically();
    });
    await tester.pumpAndSettle(const Duration(seconds: 10));

    _expectRequest(hit, requests);
    expect(find.byType(SentinelScreen), findsNothing);
    expect(SentinelStore.onOpenInForge, isNull);
    final updated = store.byId(hit.id)!;
    expect(updated.status, SentinelStatus.inForge);
    expect(updated.statusReason, 'Opened in Forge');
    expect(updated.evidence, hit.evidence);
    expect(persistedHit(hit.id)['evidence'], hit.evidence);
    expectNoMediaMutation();
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('unknown and pathless hits do not invoke the live Forge callback or alter status', (tester) async {
    await _openScreen(tester);
    final registered = SentinelStore.onOpenInForge;

    await tester.runAsync(() async {
      for (final id in ['missing-synthetic-hit', missingPath.id]) {
        expect(await store.sentinelOpenInForge(id), isFalse);
        expect(await world.sentinelOpenInForge(id), isFalse);
      }
    });
    await tester.pumpAndSettle(const Duration(seconds: 10));

    expect(SentinelStore.onOpenInForge, same(registered));
    expect(find.byType(SentinelScreen), findsOneWidget);
    expect(SovereignState.pendingForge.value, isNull);
    expect(SovereignState.currentTab.value, 4);
    expect(requests, isEmpty);
    expect(store.byId(hit.id)!.status, SentinelStatus.open);
    expect(store.byId(missingPath.id)!.toJson(), missingPath.toJson());
    expect(persistedHit(missingPath.id), missingPath.toJson());
    expectNoMediaMutation();
    await tester.pumpWidget(const SizedBox.shrink());
    expect(SentinelStore.onOpenInForge, isNull);
  });

  testWidgets('registered screen callback refuses a pathless hit without leaving Sentinel', (tester) async {
    await _openScreen(tester);
    final registered = SentinelStore.onOpenInForge;

    registered!(missingPath);
    await tester.pump();

    expect(find.text('ERR: NO FILE PATH — CANNOT OPEN IN FORGE'), findsOneWidget);
    expect(find.byType(SentinelScreen), findsOneWidget);
    expect(SentinelStore.onOpenInForge, same(registered));
    expect(requests, isEmpty);
    expect(SovereignState.currentTab.value, 4);
    expect(store.byId(missingPath.id)!.toJson(), missingPath.toJson());
    expectNoMediaMutation();
    await tester.pumpWidget(const SizedBox.shrink());
    expect(SentinelStore.onOpenInForge, isNull);
  });

  testWidgets('fallback without a MediaStore URI preserves the filename suggestion without auto-tasking', (tester) async {
    final localHit = _hit(sandbox, id: 'sentinel-forge-local', uri: '');
    File(localHit.path).writeAsBytesSync(_syntheticMedia);
    await tester.runAsync(() => store.upsertAll([localHit]));

    final opened = await tester.runAsync(() => world.sentinelOpenInForge(localHit.id));
    await tester.pump();

    expect(opened, isTrue);
    expect(SentinelStore.onOpenInForge, isNull);
    _expectRequest(localHit, requests);
    expect(store.byId(localHit.id)!.status, SentinelStatus.inForge);
    _expectAudit(store.byId(localHit.id)!, 'ghost/text');
    expect(File(localHit.path).readAsBytesSync(), _syntheticMedia);
    expectNoMediaMutation();
  });

  testWidgets('screen IGNORE menu action records a sentinel/screen audit entry', (tester) async {
    await _openScreen(tester);
    final control = _menuControl(tester, hit);
    await tester.runAsync(() async {
      control.onSelected!('ignore');
    });
    await tester.pumpAndSettle(const Duration(seconds: 10));
    expect(find.text('IGNORE 1 HIT'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sentinel_confirm')));
    await waitForScreenAudit(tester, hit.id, 'ignore');

    final updated = store.byId(hit.id)!;
    expect(updated.status, SentinelStatus.ignored);
    expect(updated.statusReason, 'OPERATOR_IGNORED');
    _expectScreenAudit(updated, 'ignore', 'OPERATOR_IGNORED');
    await tester.runAsync(() => store.saveAtomically());
    _expectScreenAudit(SentinelHit.fromJson(persistedHit(hit.id)), 'ignore', 'OPERATOR_IGNORED');
    expectNoMediaMutation();
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('screen MARK UNCOMPLETABLE menu action records a sentinel/screen audit entry', (tester) async {
    await _openScreen(tester);
    final control = _menuControl(tester, hit);
    await tester.runAsync(() async {
      control.onSelected!('uncompletable');
    });
    await tester.pumpAndSettle(const Duration(seconds: 10));
    expect(find.text('MARK 1 UNCOMPLETABLE'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sentinel_confirm')));
    await waitForScreenAudit(tester, hit.id, 'mark_uncompletable');

    final updated = store.byId(hit.id)!;
    expect(updated.status, SentinelStatus.uncompletable);
    expect(updated.statusReason, SentinelUncompletableReason.noCatalogMatch);
    _expectScreenAudit(updated, 'mark_uncompletable', SentinelUncompletableReason.noCatalogMatch);
    await tester.runAsync(() => store.saveAtomically());
    _expectScreenAudit(SentinelHit.fromJson(persistedHit(hit.id)), 'mark_uncompletable', SentinelUncompletableReason.noCatalogMatch);
    expectNoMediaMutation();
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('screen SEND TO PIPELINE menu action records a sentinel/screen audit entry', (tester) async {
    final pipelineHits = <List<SentinelHit>>[];
    SentinelStore.onSendToPipeline = (hits) async {
      pipelineHits.add(hits);
    };
    addTearDown(() => SentinelStore.onSendToPipeline = null);
    await _openScreen(tester);
    final control = _menuControl(tester, hit);
    await tester.runAsync(() async {
      control.onSelected!('pipeline');
    });
    await waitForScreenAudit(tester, hit.id, 'send_to_pipeline');

    expect(pipelineHits, hasLength(1));
    expect(pipelineHits.single.single.id, hit.id);
    final updated = store.byId(hit.id)!;
    expect(updated.status, SentinelStatus.inPipeline);
    expect(updated.statusReason, 'Sent to Pipeline');
    _expectScreenAudit(updated, 'send_to_pipeline', 'Operator sent to Pipeline from Sentinel screen');
    await tester.runAsync(() => store.saveAtomically());
    _expectScreenAudit(SentinelHit.fromJson(persistedHit(hit.id)), 'send_to_pipeline', 'Operator sent to Pipeline from Sentinel screen');
    expectNoMediaMutation();
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
