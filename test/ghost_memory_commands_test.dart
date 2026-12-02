import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sovereign_tagger/core/forge_request.dart';
import 'package:sovereign_tagger/core/ghost_commands.dart';
import 'package:sovereign_tagger/core/ghost_memory.dart';
import 'package:sovereign_tagger/core/ghost_settings.dart';
import 'package:sovereign_tagger/core/qualified_play_counter.dart';
import 'package:sovereign_tagger/services/ghost_brain.dart';
import 'package:sovereign_tagger/services/sentinel_store.dart';

import 'ghost_sentinel_test.dart' show SpyWorld, fixtureHit;

class MemoryWorld extends SpyWorld {
  MemoryWorld() : super([fixtureHit('A')]);

  List<GhostTrack> tracks = [
    for (var i = 0; i < 12; i++)
      GhostTrack(path: '/synthetic/$i.flac', title: 'Test Track $i', artist: 'SAMPLE ANCESTOR A', album: 'Test Album'),
  ];
  final List<List<GhostTrack>> played = [];
  final List<List<GhostTrack>> queued = [];
  String scanId = 'SCAN_A';
  Future<SentinelSummary?>? delayedSummary;

  @override
  Future<List<GhostTrack>> library() async => tracks;

  @override
  String? get activeFilePath => tracks.isEmpty ? null : tracks.first.path;

  @override
  Future<void> playTracks(List<GhostTrack> tracks, {bool shuffle = false}) async => played.add(tracks);

  @override
  Future<void> queueTracks(List<GhostTrack> tracks, {bool next = false}) async => queued.add(tracks);

  @override
  Future<SentinelSummary?> sentinelSummary() async {
    if (delayedSummary != null) return delayedSummary!;
    final summary = await super.sentinelSummary();
    return SentinelSummary(
      totalHits: summary!.totalHits, byStatus: summary.byStatus, byIssue: summary.byIssue,
      bySeverity: summary.bySeverity, lastScanId: scanId, generatedAt: summary.generatedAt,
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await GhostMemory.forgetAll();
    GhostSettings.proactive.value = false;
  });

  tearDown(() {
    GhostSettings.proactive.value = false;
    GhostCommandBus.clearForgeFollowUp();
  });

  Future<void> record(String path, {String title = 'Test Track 01'}) =>
      GhostMemory.recordPlay(path: path, title: title, artist: 'SAMPLE ANCESTOR A');

  for (final query in [
    'what did I play today',
    'what have I played today',
    'what did I listen to today',
    "what's my most played",
    'how many songs did I play',
    "don't play my most played",
    'what does play more like this do',
  ]) {
    test('history question is read-only: $query', () async {
      final world = MemoryWorld();
      await record(world.tracks.first.path);
      final reply = await GhostBrain(world).respond(query);
      expect(reply.text, isNotEmpty);
      expect(world.played, isEmpty);
      expect(world.queued, isEmpty);
      expect(world.forgeHandoffs, isEmpty);
      expect(world.extractionRequests, 0);
      expect(world.scansStarted, 0);
    });
  }

  test('today and yesterday use the injected local calendar and do not play', () async {
    final world = MemoryWorld();
    final now = DateTime.now();
    await record(world.tracks.first.path);
    final tomorrow = DateTime(now.year, now.month, now.day + 1, 12);
    final brain = GhostBrain(world, now: () => tomorrow);
    expect((await brain.respond('what did I play yesterday')).text, contains('Yesterday: 1 played'));
    expect((await brain.respond('what did I play today')).text, contains('Nothing yet today'));
    expect(world.played, isEmpty);
  });

  test('empty history is honest without playback', () async {
    final world = MemoryWorld();
    expect((await GhostBrain(world).respond('what did I play today')).text, contains('Nothing yet today'));
    expect(world.played, isEmpty);
  });

  test('history listing is capped at five plus a count', () async {
    final world = MemoryWorld();
    for (var i = 0; i < 8; i++) {
      await record(world.tracks[i].path, title: 'Test Track $i');
    }
    final reply = await GhostBrain(world).respond('what did I play today');
    expect(reply.text, contains('8 played'));
    expect(reply.text, contains('and 3 more'));
    expect(world.played, isEmpty);
  });

  test('retained history bound is disclosed rather than called lifetime total', () async {
    final world = MemoryWorld();
    for (var i = 0; i < 125; i++) {
      await record(world.tracks.first.path);
    }
    expect(GhostMemory.history, hasLength(120));
    expect((await GhostBrain(world).respond('how many songs did I play')).text, contains('120 retained plays'));
  });

  test('explicit most-played command ranks existing files before taking ten', () async {
    final world = MemoryWorld();
    for (var i = 0; i < 12; i++) {
      await record('/synthetic/deleted_$i.flac');
    }
    await record(world.tracks.last.path);
    await GhostBrain(world).respond('play my most played');
    expect(world.played.single.map((t) => t.path), contains(world.tracks.last.path));
  });

  test('deleted history is distinguished from no history', () async {
    final world = MemoryWorld();
    await record('/synthetic/deleted.flac');
    final reply = await GhostBrain(world).respond("what's my most played");
    expect(reply.text, contains("aren't in the library"));
    expect(world.played, isEmpty);
  });

  test('queue history does not replace playback', () async {
    final world = MemoryWorld();
    await record(world.tracks.first.path);
    await GhostBrain(world).respond('queue my most played');
    expect(world.played, isEmpty);
    expect(world.queued.single.single.path, world.tracks.first.path);
  });

  test('explicit yesterday playback deduplicates repeated records', () async {
    final world = MemoryWorld();
    await record(world.tracks.first.path);
    await record(world.tracks.first.path);
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1, 12);
    await GhostBrain(world, now: () => tomorrow).respond('play what I played yesterday');
    expect(world.played.single, hasLength(1));
  });

  test('more-like-this excludes the current path and uses same artist only', () async {
    final world = MemoryWorld();
    await GhostBrain(world).respond('play more like this');
    expect(world.played.single, hasLength(11));
    expect(world.played.single.map((t) => t.path), isNot(contains(world.activeFilePath)));
  });

  test('default OFF makes proactive service inert', () async {
    final world = MemoryWorld();
    expect(await GhostBrain(world).proactiveOffer(), isNull);
    expect(world.summaryReads, 0);
  });

  test('proactive offers claim once per scan, not once per status change', () async {
    GhostSettings.proactive.value = true;
    final world = MemoryWorld();
    final brain = GhostBrain(world);
    expect(await brain.proactiveOffer(), isNotNull);
    world.hits.clear();
    expect(await brain.proactiveOffer(), isNull);
    world.scanId = 'SCAN_B';
    expect((await brain.proactiveOffer())!.text, contains('clean'));
    expect(world.scansStarted, 0);
  });

  test('two surfaces racing can claim only one scan offer', () async {
    GhostSettings.proactive.value = true;
    final world = MemoryWorld();
    final replies = await Future.wait([GhostBrain(world).proactiveOffer(), GhostBrain(world).proactiveOffer()]);
    expect(replies.whereType<GhostReply>(), hasLength(1));
  });

  for (final invalidation in ['off', 'context', 'forget']) {
    test('delayed offer fails closed after $invalidation', () async {
      GhostSettings.proactive.value = true;
      final world = MemoryWorld();
      final completion = Completer<SentinelSummary?>();
      world.delayedSummary = completion.future;
      var current = true;
      final request = GhostBrain(world).proactiveOffer(isCurrent: () => current);
      await Future<void>.delayed(Duration.zero);
      if (invalidation == 'off') GhostSettings.proactive.value = false;
      if (invalidation == 'context') current = false;
      if (invalidation == 'forget') await GhostMemory.forgetAll();
      completion.complete(SentinelSummary(
        totalHits: 1, byStatus: const {'open': 1}, byIssue: const {}, bySeverity: const {},
        lastScanId: 'DELAYED_SCAN', generatedAt: '2026-12-01',
      ));
      expect(await request, isNull);
      expect(GhostMemory.lastSentinelSummary, isEmpty);
    });
  }

  test('forget serializes after pending writes and invalidates saved-file offers', () async {
    final pending = record('/synthetic/A.flac');
    GhostCommandBus.offerForgeFollowUp(
      request: const ForgeRequest(path: '/synthetic/A.flac', origin: ForgeOrigin.library),
      displayName: 'A.flac',
    );
    final offer = GhostCommandBus.pendingForgeFollowUp!;
    await GhostMemory.forgetAll();
    await pending;
    expect(GhostMemory.history, isEmpty);
    expect(GhostMemory.artistCounts, isEmpty);
    expect(GhostCommandBus.pendingForgeFollowUp, isNull);
    expect(offer.isCurrent, isFalse);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys().where((key) => key.startsWith('ghost_memory_')), isEmpty);
  });

  test('new saved-file offer invalidates the old immutable target', () {
    GhostCommandBus.offerForgeFollowUp(
      request: const ForgeRequest(path: '/synthetic/A.flac', origin: ForgeOrigin.library, suggestedFileName: 'A policy.flac'),
      displayName: 'A.flac',
    );
    final a = GhostCommandBus.pendingForgeFollowUp!;
    GhostCommandBus.offerForgeFollowUp(
      request: const ForgeRequest(path: '/synthetic/B.flac', origin: ForgeOrigin.library),
      displayName: 'B.flac',
    );
    expect(a.request.path, '/synthetic/A.flac');
    expect(a.isCurrent, isFalse);
    expect(GhostCommandBus.pendingForgeFollowUp!.request.path, '/synthetic/B.flac');
  });

  test('play counter shares the strict position threshold and once-per-track guard', () {
    final counter = QualifiedPlayCounter();
    expect(counter.record(path: 'A', position: const Duration(seconds: 30), playing: true), isFalse);
    expect(counter.record(path: 'A', position: const Duration(seconds: 31), playing: false), isFalse);
    expect(counter.record(path: 'A', position: const Duration(seconds: 31), playing: true), isTrue);
    expect(counter.record(path: 'A', position: const Duration(seconds: 90), playing: true), isFalse);
    counter.loaded('A');
    expect(counter.record(path: 'A', position: const Duration(seconds: 31), playing: true), isFalse);
    counter.loaded('B');
    expect(counter.record(path: 'B', position: const Duration(seconds: 31), playing: true), isTrue);
    counter.loaded('A');
    expect(counter.record(path: 'A', position: const Duration(seconds: 31), playing: true), isTrue);
  });

  test('expired and future-dated saved-file offers fail closed', () {
    for (final offset in [const Duration(minutes: -11), const Duration(minutes: 1)]) {
      final offer = GhostForgeFollowUp(
        id: GhostCommandBus.forgeFollowUpGeneration,
        request: const ForgeRequest(path: '/synthetic/A.flac', origin: ForgeOrigin.library),
        displayName: 'A.flac',
        createdAt: DateTime.now().add(offset),
      );
      expect(offer.isCurrent, isFalse);
    }
  });
}
