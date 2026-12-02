// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/embedding_service.dart';
import 'package:sovereign_tagger/services/ghost_brain.dart';
import 'package:sovereign_tagger/services/ghost_vector_index.dart';

GhostTrack _track(int number, {String title = 'Sample Song'}) => GhostTrack(
  path: '/sample/reference-$number.flac',
  title: title,
  artist: 'Sample Artist',
  album: 'Sample Album',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('test/warm-index/embeddings');
  const id3 = MethodChannel('com.sovereign.tagger/id3');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late Directory root;
  late EmbeddingGemmaService embedder;
  late GhostVectorIndex index;
  late List<String> calls;
  late bool nativeAvailable;
  late bool nativeLoaded;
  late int assetPreparations;
  late int diskAccesses;
  final vector = List<double>.generate(256, (i) => i == 0 ? 1.0 : 0.0);

  setUp(() async {
    root = await Directory.systemTemp.createTemp('ghost_warm_index_');
    calls = [];
    nativeAvailable = false;
    nativeLoaded = false;
    assetPreparations = 0;
    diskAccesses = 0;
    embedder = EmbeddingGemmaService.forTesting(
      channel: channel,
      prepareAssets: () async { assetPreparations++; },
    );
    index = GhostVectorIndex.scoped(
      embedder: embedder,
      indexFile: () async {
        diskAccesses++;
        return File('${root.path}/vectors.bin');
      },
    );
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      switch (call.method) {
        case 'isAvailable':
          return nativeAvailable;
        case 'status':
          return {'filesReady': nativeAvailable, 'loaded': nativeLoaded};
        case 'embedText':
          nativeLoaded = true;
          return vector;
        case 'embedBatch':
          nativeLoaded = true;
          final args = call.arguments as Map<Object?, Object?>;
          return [for (final _ in args['texts'] as List<Object?>) vector];
        case 'unloadModel':
          nativeLoaded = false;
          return true;
        default:
          throw StateError('Unexpected native call: ${call.method}');
      }
    });
    messenger.setMockMethodCallHandler(id3, (call) async => <String, String>{});
  });

  tearDown(() async {
    messenger.setMockMethodCallHandler(channel, null);
    messenger.setMockMethodCallHandler(id3, null);
    index.state.dispose();
    embedder.nativeActiveNotifier.dispose();
    await root.delete(recursive: true);
  });

  test('warm search on a cold index does not check availability or touch disk', () async {
    expect(await index.searchWarm([_track(1)], 'Sample Song'), isEmpty);
    expect(await index.searchForProposals(
      [_track(1)], 'Sample Song', allowIndexing: false,
    ), isEmpty);
    expect(embedder.embedIfWarm('Sample Song'), isNull);
    expect(calls, isEmpty);
    expect(assetPreparations, 0);
    expect(diskAccesses, 0);
    expect(index.isWarm, isFalse);
  });

  test('complete fallback index supports warm ranking without cold work', () async {
    final library = [_track(1), _track(2)];
    await index.ensureIndexed(library, readEmbeddedLyrics: false);
    expect(index.isWarmFor(library), isTrue);
    calls.clear();
    final accesses = diskAccesses;
    final preparations = assetPreparations;
    final matches = await index.searchWarm(library, 'Sample Song', topK: 1);
    expect(matches, hasLength(1));
    expect(matches.single.score, greaterThan(0.35));
    expect(calls, isEmpty);
    expect(diskAccesses, accesses);
    expect(assetPreparations, preparations);
  });

  test('warm coverage rejects added removed duplicate and changed library metadata', () async {
    final library = [_track(1), _track(2)];
    await index.ensureIndexed(library, readEmbeddedLyrics: false);
    calls.clear();
    final accesses = diskAccesses;
    for (final changed in [
      [...library, _track(3)],
      [_track(1)],
      [_track(1), _track(1)],
      [_track(1, title: 'Changed Sample Title'), _track(2)],
      [_track(1), _track(3)],
    ]) {
      expect(index.isWarmFor(changed), isFalse);
      expect(await index.searchWarm(changed, 'Sample Song'), isEmpty);
    }
    expect(calls, isEmpty);
    expect(diskAccesses, accesses);
  });

  test('engine transition invalidates warm index without rebuilding during search', () async {
    final library = [_track(1)];
    await index.ensureIndexed(library, readEmbeddedLyrics: false);
    nativeAvailable = true;
    await embedder.checkNativeAvailability(force: true);
    expect(index.isWarm, isFalse);
    calls.clear();
    final accesses = diskAccesses;
    expect(await index.searchWarm(library, 'Sample Song'), isEmpty);
    expect(calls, isEmpty);
    expect(diskAccesses, accesses);
  });

  test('native warm search uses cached query and never invokes lazy-loading inference', () async {
    nativeAvailable = true;
    final library = [_track(1)];
    expect(await index.searchForProposals(library, 'Sample Song'), hasLength(1));
    expect(index.isWarm, isTrue);
    calls.clear();
    final accesses = diskAccesses;
    expect(await index.searchWarm(library, 'Sample Song'), hasLength(1));
    expect(await index.searchWarm(library, 'An Uncached Query'), isEmpty);
    expect(calls, isEmpty);
    expect(diskAccesses, accesses);
  });

  test('native unload retaining availability still blocks warm search', () async {
    nativeAvailable = true;
    final library = [_track(1)];
    await index.searchForProposals(library, 'Sample Song');
    await embedder.unloadNativeModel();
    expect(embedder.isNativeAvailable, isTrue);
    expect(embedder.isReadyForWarmSearch, isFalse);
    expect(index.isWarm, isFalse);
    calls.clear();
    expect(await index.searchWarm(library, 'Sample Song'), isEmpty);
    expect(calls, isEmpty);
  });

  test('explicit request after unload really reenters native model and query work', () async {
    nativeAvailable = true;
    final library = [_track(1)];
    await index.searchForProposals(library, 'Sample Song');
    await embedder.unloadNativeModel();
    calls.clear();
    final matches = await index.searchForProposals(library, 'Sample Song');
    expect(matches, hasLength(1));
    expect(calls.where((call) => call == 'embedBatch'), hasLength(1));
    expect(calls.where((call) => call == 'embedText'), hasLength(1));
    expect(index.state.value.engineId, EmbeddingGemmaService.nativeEngineId);
    expect(index.isWarmFor(library), isTrue);
  });

  test('reported native model eviction blocks warm search even when files remain ready', () async {
    nativeAvailable = true;
    final library = [_track(1)];
    await index.searchForProposals(library, 'Sample Song');
    nativeLoaded = false;
    await embedder.queryStatus();
    expect(embedder.isNativeAvailable, isTrue);
    expect(index.isWarm, isFalse);
    calls.clear();
    expect(await index.searchWarm(library, 'Sample Song'), isEmpty);
    expect(calls, isEmpty);
  });

  test('canceled partial native coverage is never treated as warm', () async {
    nativeAvailable = true;
    final library = List.generate(6, _track);
    void cancelAfterFirstBatch() {
      if (index.state.value.isIndexing && index.state.value.indexedCount == 4) {
        index.cancelIndexing();
      }
    }
    index.state.addListener(cancelAfterFirstBatch);
    await index.ensureIndexed(library, readEmbeddedLyrics: false);
    index.state.removeListener(cancelAfterFirstBatch);
    expect(index.state.value.indexedCount, 4);
    expect(index.state.value.totalCount, 6);
    expect(index.isWarm, isFalse);
    calls.clear();
    final accesses = diskAccesses;
    expect(await index.searchWarm(library, 'Sample Song'), isEmpty);
    expect(calls, isEmpty);
    expect(diskAccesses, accesses);
  });

  test('disk-loaded records require explicit preparation before warm search', () async {
    final library = [_track(1)];
    await index.ensureIndexed(library, readEmbeddedLyrics: false);
    final reloaded = GhostVectorIndex.scoped(
      embedder: embedder,
      indexFile: () async => File('${root.path}/vectors.bin'),
    );
    addTearDown(reloaded.state.dispose);
    await reloaded.loadFromDiskIfNeeded();
    expect(reloaded.state.value.indexedCount, 1);
    expect(reloaded.isWarm, isFalse);
    calls.clear();
    expect(await reloaded.searchWarm(library, 'Sample Song'), isEmpty);
    expect(calls, isEmpty);
    await reloaded.ensureIndexed(library, readEmbeddedLyrics: false);
    expect(reloaded.isWarmFor(library), isTrue);
  });

  test('explicit proposal search joins in-flight preparation before ranking', () async {
    nativeAvailable = true;
    final library = [_track(1)];
    final started = Completer<void>();
    final release = Completer<void>();
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      if (call.method == 'isAvailable') return true;
      if (call.method == 'embedBatch') {
        started.complete();
        await release.future;
        return [vector];
      }
      if (call.method == 'embedText') return vector;
      throw StateError('Unexpected native call: ${call.method}');
    });
    final preparation = index.ensureIndexed(library, readEmbeddedLyrics: false);
    await started.future;
    var completed = false;
    final proposal = index.searchForProposals(library, 'Sample Song').then((value) {
      completed = true;
      return value;
    });
    expect(await index.searchWarm(library, 'Sample Song'), isEmpty);
    expect(completed, isFalse);
    release.complete();
    await preparation;
    expect(await proposal, hasLength(1));
    expect(calls.where((call) => call == 'embedBatch'), hasLength(1));
  });

  test('proposal query failure rebuilds in actual fallback engine rather than mixing spaces', () async {
    nativeAvailable = true;
    final library = [_track(1)];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      if (call.method == 'isAvailable') return true;
      if (call.method == 'embedBatch') return [vector];
      if (call.method == 'embedText') return null;
      throw StateError('Unexpected native call: ${call.method}');
    });
    final matches = await index.searchForProposals(library, 'Sample Song');
    expect(matches, hasLength(1));
    expect(index.state.value.engineId, EmbeddingGemmaService.fallbackEngineId);
    expect(embedder.activeEngineId, EmbeddingGemmaService.fallbackEngineId);
    expect(index.isWarmFor(library), isTrue);
    calls.clear();
    expect(await index.searchWarm(library, 'Sample Song'), hasLength(1));
    expect(calls, isEmpty);
  });

  test('ordinary search retains nonblocking native background preparation behavior', () async {
    nativeAvailable = true;
    final library = List.generate(6, _track);
    final started = Completer<void>();
    final release = Completer<void>();
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      if (call.method == 'isAvailable') return true;
      if (call.method == 'embedBatch') {
        if (!started.isCompleted) started.complete();
        await release.future;
        final args = call.arguments as Map<Object?, Object?>;
        return [for (final _ in args['texts'] as List<Object?>) vector];
      }
      throw StateError('Unexpected native call: ${call.method}');
    });
    expect(await index.search(library, 'Sample Song'), hasLength(5));
    await started.future;
    expect(index.state.value.isIndexing, isTrue);
    expect(index.isWarm, isFalse);
    release.complete();
    await index.ensureIndexed(library, readEmbeddedLyrics: false);
    expect(index.isWarmFor(library), isTrue);
    expect(calls, isNot(contains('embedText')));
  });
}
