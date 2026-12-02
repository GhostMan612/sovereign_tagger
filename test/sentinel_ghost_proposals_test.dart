// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/embedding_service.dart';
import 'package:sovereign_tagger/core/sentinel_scanner.dart';
import 'package:sovereign_tagger/services/ghost_brain.dart';
import 'package:sovereign_tagger/services/ghost_vector_index.dart';

GhostTrack _track(String path, {String title = 'Sample Song', String artist = 'Sample Artist'}) {
  return GhostTrack(path: path, title: title, artist: artist, album: 'Sample Album');
}

GhostSemanticMatch _match(String path, double score, {String title = 'Sample Song', String artist = 'Sample Artist'}) {
  return GhostSemanticMatch(
    track: _track(path, title: title, artist: artist),
    score: score,
    snippet: 'Synthetic snippet',
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const embeddings = MethodChannel('test/sentinel/embeddings');
  const storage = MethodChannel('com.sovereign.tagger/storage');
  const id3 = MethodChannel('com.sovereign.tagger/id3');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late Directory root;
  late EmbeddingGemmaService embedder;
  late GhostVectorIndex index;
  late List<String> nativeCalls;
  late int assetPreparations;
  late int indexFileAccesses;
  late int storageCalls;
  late int tagReads;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('sentinel_proposals_');
    nativeCalls = [];
    assetPreparations = 0;
    indexFileAccesses = 0;
    storageCalls = 0;
    tagReads = 0;
    embedder = EmbeddingGemmaService.forTesting(
      channel: embeddings,
      prepareAssets: () async { assetPreparations++; },
    );
    index = GhostVectorIndex.scoped(
      embedder: embedder,
      indexFile: () async {
        indexFileAccesses++;
        return File('${root.path}/vectors.bin');
      },
    );
    messenger.setMockMethodCallHandler(embeddings, (call) async {
      nativeCalls.add(call.method);
      if (call.method == 'isAvailable') return false;
      throw StateError('Unexpected native call: ${call.method}');
    });
    messenger.setMockMethodCallHandler(storage, (call) async {
      storageCalls++;
      return <Object?>[];
    });
    messenger.setMockMethodCallHandler(id3, (call) async {
      tagReads++;
      return <String, String>{};
    });
  });

  tearDown(() async {
    messenger.setMockMethodCallHandler(embeddings, null);
    messenger.setMockMethodCallHandler(storage, null);
    messenger.setMockMethodCallHandler(id3, null);
    index.state.dispose();
    embedder.nativeActiveNotifier.dispose();
    await root.delete(recursive: true);
  });

  test('proposal threshold includes 0.35 and rejects the value below it', () {
    final proposals = SentinelGhostProposals.selectProposals([
      _match('/sample/below.flac', 0.349999),
      _match('/sample/boundary.flac', 0.35),
      _match('/sample/above.flac', 0.350001),
    ], path: '/sample/current.flac');
    expect(proposals.map((p) => p.track.path), [
      '/sample/above.flac',
      '/sample/boundary.flac',
    ]);
  });

  test('proposal ranking caps at three after self and untagged filtering', () {
    final proposals = SentinelGhostProposals.selectProposals([
      _match('/sample/low.flac', 0.4),
      _match('/sample/current.flac', 1.0),
      _match('/sample/unknown.flac', 0.99, artist: 'Unknown Artist'),
      _match('/sample/empty.flac', 0.98, title: ''),
      _match('/sample/placeholder.flac', 0.97, title: 'Track 01'),
      _match('/sample/first.flac', 0.9),
      _match('/sample/second.flac', 0.8),
      _match('/sample/third.flac', 0.7),
      _match('/sample/first.flac', 0.6),
      _match('/sample/nan.flac', double.nan),
    ], path: '/sample/current.flac');
    expect(proposals.map((p) => p.track.path), [
      '/sample/first.flac',
      '/sample/second.flac',
      '/sample/third.flac',
    ]);
  });

  test('proposal calibration exposes threshold and result limit', () {
    final proposals = SentinelGhostProposals.selectProposals([
      _match('/sample/first.flac', 0.65),
      _match('/sample/second.flac', 0.6),
      _match('/sample/third.flac', 0.59),
    ], path: '/sample/current.flac', minimumScore: 0.6, proposalLimit: 1);
    expect(proposals.single.track.path, '/sample/first.flac');
    expect(SentinelGhostProposals.selectProposals(
      [_match('/sample/first.flac', 1.0)],
      path: '/sample/current.flac',
      proposalLimit: 0,
    ), isEmpty);
  });

  test('query uses cleaned filename folder and album', () {
    expect(
      SentinelGhostProposals.queryForFile(
        displayName: '03 - Sample_Song [Official].flac',
        path: '/sample/Sample Folder/file.flac',
        album: 'Sample Album',
      ),
      'Sample Song Sample Folder Sample Album',
    );
  });

  test('cold warm-only proposal performs no availability model disk index or library load', () async {
    expect(SentinelGhostProposals.isIndexWarm, isFalse);
    expect(await SentinelGhostProposals.proposeForFile(
      path: '/sample/current.flac',
      displayName: 'Sample Song.flac',
      allowIndexing: false,
      index: index,
    ), isEmpty);
    expect(nativeCalls, isEmpty);
    expect(assetPreparations, 0);
    expect(indexFileAccesses, 0);
    expect(storageCalls, 0);
    expect(tagReads, 0);
    expect(index.state.value.indexedCount, 0);
  });

  test('warm-only proposal rechecks index after asynchronous library lookup', () async {
    final library = [_track('/sample/reference.flac')];
    await index.ensureIndexed(library, readEmbeddedLyrics: false);
    expect(index.isWarm, isTrue);
    final oldNativeCalls = nativeCalls.length;
    final oldIndexAccesses = indexFileAccesses;
    messenger.setMockMethodCallHandler(storage, (call) async {
      storageCalls++;
      index.cancelIndexing();
      return [
        {
          'path': library.single.path,
          'title': library.single.title,
          'artist': library.single.artist,
          'album': library.single.album,
        },
      ];
    });
    expect(await SentinelGhostProposals.proposeForFile(
      path: '/sample/current.flac',
      displayName: 'Sample Song.flac',
      index: index,
      allowIndexing: false,
    ), isEmpty);
    expect(storageCalls, 1);
    expect(nativeCalls.length, oldNativeCalls);
    expect(indexFileAccesses, oldIndexAccesses);
    expect(tagReads, 0);
  });

  test('explicit synthetic-library proposal awaits actual native index preparation', () async {
    final started = Completer<void>();
    final release = Completer<void>();
    final library = List.generate(6, (i) => _track('/sample/reference-$i.flac'));
    final vector = List<double>.generate(256, (i) => i == 0 ? 1.0 : 0.0);
    messenger.setMockMethodCallHandler(embeddings, (call) async {
      nativeCalls.add(call.method);
      if (call.method == 'isAvailable') return true;
      if (call.method == 'embedBatch') {
        if (!started.isCompleted) started.complete();
        await release.future;
        final args = call.arguments as Map<Object?, Object?>;
        return [for (final _ in args['texts'] as List<Object?>) vector];
      }
      if (call.method == 'embedText') return vector;
      throw StateError('Unexpected native call: ${call.method}');
    });
    var completed = false;
    final pending = SentinelGhostProposals.proposeForFile(
      path: '/sample/current.flac',
      displayName: 'Sample Song.flac',
      library: library,
      index: index,
    ).then((value) {
      completed = true;
      return value;
    });
    await started.future;
    expect(completed, isFalse);
    expect(index.state.value.isIndexing, isTrue);
    release.complete();
    final proposals = await pending;
    expect(proposals, hasLength(3));
    expect(index.state.value.indexedCount, 6);
    expect(index.state.value.isIndexing, isFalse);
    expect(index.isWarmFor(library), isTrue);
    expect(nativeCalls.where((c) => c == 'embedBatch'), hasLength(2));
    expect(nativeCalls.where((c) => c == 'embedText'), hasLength(1));
    expect(storageCalls, 0);
    final oldNativeCalls = nativeCalls.length;
    expect(await SentinelGhostProposals.proposeForFile(
      path: '/sample/current.flac',
      displayName: 'Sample Song.flac',
      library: library,
      index: index,
      allowIndexing: false,
    ), hasLength(3));
    expect(nativeCalls.length, oldNativeCalls);
    expect(storageCalls, 0);
  });
}
