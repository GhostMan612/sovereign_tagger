import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/services/ghost_brain.dart';
import 'package:sovereign_tagger/services/sentinel_store.dart';

SentinelHit fixtureHit(String id, {String status = SentinelStatus.open}) => SentinelHit(
      id: id,
      uri: 'content://review.synthetic/audio/$id',
      path: '/synthetic/review/$id.flac',
      size: 44,
      dateAdded: 1,
      displayName: 'SAMPLE ANCESTOR $id.flac',
      expectedName: '01 - SAMPLE ANCESTOR $id · Test Track 01.flac',
      issues: const [SentinelIssue.missingArtwork],
      severity: 'low',
      tagSnapshot: const SentinelTagSnapshot(),
      firstSeen: '2026-12-01T00:00:00.000Z',
      lastSeen: '2026-12-01T00:00:00.000Z',
      scanId: 'SYNTHETIC_SCAN',
      status: status,
    );

class SpyWorld extends GhostWorld {
  SpyWorld(this.hits);

  final List<SentinelHit> hits;
  final List<({List<String> ids, String source})> handoffs = [];
  final List<({String id, String source})> forgeHandoffs = [];
  final List<String> statusMutations = [];
  int scansStarted = 0;
  int summaryReads = 0;
  int extractionRequests = 0;
  bool refusePipeline = false;

  @override
  int get currentTab => 4;
  @override
  bool get hasMedia => hits.isNotEmpty;
  @override
  bool get isPlaying => false;
  @override
  String get nowTitle => 'Test Track 01';
  @override
  String get nowArtist => 'SAMPLE ANCESTOR A';
  @override
  int get queueLength => 1;
  @override
  bool get shuffle => false;
  @override
  String get repeat => 'off';
  @override
  bool get currentIsFavorite => false;
  @override
  String? get activeFilePath => hits.isEmpty ? null : hits.first.path;
  @override
  Future<List<GhostTrack>> library() async => const [];
  @override
  Future<List<GhostTrack>> favorites() async => const [];

  @override
  Future<SentinelSummary?> sentinelSummary() async {
    summaryReads++;
    final open = hits.where((hit) => hit.status == SentinelStatus.open).length;
    return SentinelSummary(
      totalHits: hits.length,
      byStatus: {SentinelStatus.open: open},
      byIssue: {SentinelIssue.missingArtwork: open},
      bySeverity: {'low': open},
      lastScanId: 'SYNTHETIC_SCAN',
      generatedAt: '2026-12-01T00:00:00.000Z',
    );
  }

  @override
  Future<List<SentinelHit>> sentinelHits({
    String? issue,
    String? severity,
    String? status,
    int limit = 5,
  }) async {
    final selected = hits.where((hit) {
      if (issue != null && !hit.issues.contains(issue)) return false;
      if (severity != null && hit.severity != severity) return false;
      if (status != null && hit.status != status) return false;
      return true;
    }).toList();
    return limit > 0 ? selected.take(limit).toList() : selected;
  }

  @override
  Future<int> sentinelSendToPipeline(List<String> hitIds, {String source = 'ghost/text'}) async {
    if (refusePipeline) throw StateError('SYNTHETIC BUSY');
    handoffs.add((ids: List.of(hitIds), source: source));
    return hitIds.length;
  }

  @override
  Future<String?> sentinelScanStart() async {
    scansStarted++;
    return null;
  }

  @override
  void sentinelOpenScreen() {}

  @override
  Future<String> sentinelScanStatus() async => 'SYNTHETIC SCAN STATUS';

  @override
  Future<SentinelHit?> sentinelCurrentHit() async => hits.isEmpty ? null : hits.first;

  @override
  Future<bool> sentinelMarkUncompletable(String hitId, String reason, {String source = 'ghost/text'}) async {
    statusMutations.add('$hitId:$reason:$source');
    final index = hits.indexWhere((hit) => hit.id == hitId);
    hits[index] = hits[index].copyWith(status: SentinelStatus.uncompletable);
    return true;
  }

  @override
  Future<bool> sentinelIgnore(String hitId, String reason, {String source = 'ghost/text'}) async {
    statusMutations.add('$hitId:ignored:$source');
    final index = hits.indexWhere((hit) => hit.id == hitId);
    hits[index] = hits[index].copyWith(status: SentinelStatus.ignored);
    return true;
  }

  @override
  Future<GhostForgeOutcome> forgeExtract({
    String? targetPath,
    String? customQuery,
    bool fetchMetadata = true,
    bool fetchLyrics = true,
    bool useAcrFingerprint = false,
  }) async {
    extractionRequests++;
    return const GhostForgeOutcome(ok: true, summary: 'SYNTHETIC EXTRACTION');
  }

  @override
  Future<bool> sentinelOpenInForge(String hitId, {String source = 'ghost/text'}) async {
    forgeHandoffs.add((id: hitId, source: source));
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw StateError('Unexpected world call: ${invocation.memberName}');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<({SpyWorld world, GhostBrain brain, GhostReply listing})> prepare(int count) async {
    final world = SpyWorld([for (var i = 0; i < count; i++) fixtureHit(String.fromCharCode(65 + i))]);
    final brain = GhostBrain(world, random: math.Random(1));
    final listing = await brain.respond('show missing art');
    expect(listing.text, contains('SAMPLE ANCESTOR A'));
    expect(world.handoffs, isEmpty);
    return (world: world, brain: brain, listing: listing);
  }

  for (final voice in [false, true]) {
    test('Q1 ${voice ? 'voice' : 'text'} bulk command needs a separate confirmation and retains source', () async {
      final f = await prepare(2);
      final reply = await f.brain.respond('send these to Pipeline', viaVoice: voice);
      expect(f.world.handoffs, isEmpty);
      expect(reply.text, contains('Send 2 files'));
      expect(reply.chips, ['Confirm queue', 'Cancel']);
      final confirmed = await f.brain.respond('Confirm queue');
      expect(confirmed.text, contains('Queued 2'));
      expect(f.world.handoffs, hasLength(1));
      expect(f.world.handoffs.single.ids, ['A', 'B']);
      expect(f.world.handoffs.single.source, voice ? 'ghost/voice' : 'ghost/text');
      await f.brain.respond('Confirm queue');
      expect(f.world.handoffs, hasLength(1));
    });
  }

  test('Q1 list chip requires confirmation and cancel dispatches nothing', () async {
    final f = await prepare(2);
    await f.brain.respond(f.listing.chips.firstWhere((chip) => chip == 'Send these to Pipeline'));
    expect(f.world.handoffs, isEmpty);
    final cancelled = await f.brain.respond('Cancel', viaVoice: true);
    expect(cancelled.text, contains('Cancelled'));
    await f.brain.respond('Confirm queue');
    expect(f.world.handoffs, isEmpty);
  });

  for (final response in ['no', 'yes but do not send', 'dont queue them', "don't queue them"]) {
    test('Q1 "$response" is not affirmative authorization', () async {
      final f = await prepare(2);
      await f.brain.respond('send these to Pipeline');
      expect((await f.brain.respond(response)).text, contains('Cancelled'));
      expect(f.world.handoffs, isEmpty);
    });
  }

  test('Q1 unrelated read invalidates pending confirmation', () async {
    final f = await prepare(2);
    await f.brain.respond('send these to Pipeline');
    await f.brain.respond('what needs fixing?');
    expect((await f.brain.respond('Confirm queue')).text, contains('No pending'));
    expect(f.world.handoffs, isEmpty);
  });

  test('Q1 changed filter contents require a new request', () async {
    final f = await prepare(2);
    await f.brain.respond('send these to Pipeline');
    f.world.hits.add(fixtureHit('C'));
    expect((await f.brain.respond('yes')).text, contains('list changed'));
    expect(f.world.handoffs, isEmpty);
  });

  test('Q1 status change invalidates the pending snapshot', () async {
    final f = await prepare(2);
    await f.brain.respond('send these to Pipeline');
    f.world.hits[1] = fixtureHit('B', status: SentinelStatus.ignored);
    expect((await f.brain.respond('confirm queue')).text, contains('list changed'));
    expect(f.world.handoffs, isEmpty);
  });

  test('Q1 confirmation expires after two minutes', () async {
    final world = SpyWorld([fixtureHit('A'), fixtureHit('B')]);
    var now = DateTime.utc(2026, 12, 1);
    final brain = GhostBrain(world, now: () => now);
    await brain.respond('show missing art');
    await brain.respond('send these to Pipeline');
    now = now.add(const Duration(minutes: 2));
    expect((await brain.respond('confirm queue')).text, contains('expired'));
    expect(world.handoffs, isEmpty);
  });

  test('Q1 a chained confirmation is not a separate user turn', () async {
    final f = await prepare(2);
    await f.brain.respond('send these to Pipeline and then confirm queue');
    expect(f.world.handoffs, isEmpty);
  });

  test('Q1 refusal consumes confirmation rather than silently retrying', () async {
    final f = await prepare(2);
    await f.brain.respond('send these to Pipeline');
    f.world.refusePipeline = true;
    expect((await f.brain.respond('confirm queue')).text, contains('refused'));
    f.world.refusePipeline = false;
    expect((await f.brain.respond('confirm queue')).text, contains('No pending'));
    expect(f.world.handoffs, isEmpty);
  });

  test('Q1 explicit single hit needs no bulk confirmation', () async {
    final f = await prepare(1);
    expect((await f.brain.respond('send these to Pipeline')).text, contains('Queued 1'));
    expect(f.world.handoffs.single.ids, ['A']);
  });

  test('Q2 Library suggestions are ask-only and do not read health automatically', () {
    final world = SpyWorld([fixtureHit('A')]);
    final brain = GhostBrain(world);
    expect(brain.suggestionsFor(4), isNot(contains('What needs fixing?')));
    expect(brain.suggestionsFor(4).join(' ').toLowerCase(), isNot(contains('sentinel')));
    expect(world.summaryReads, 0);
    expect(world.scansStarted, 0);
  });

  test('Q2 explicit summary and list are read-only', () async {
    final f = await prepare(2);
    expect((await f.brain.respond('what needs fixing?')).text, contains('2 files'));
    expect(f.world.summaryReads, 2);
    expect(f.world.scansStarted, 0);
    expect(f.world.handoffs, isEmpty);
    expect(f.world.forgeHandoffs, isEmpty);
    expect(f.world.statusMutations, isEmpty);
  });

  test('Lists and counts include only open hits', () async {
    final f = await prepare(1);
    f.world.hits.add(fixtureHit('B', status: SentinelStatus.ignored));
    final list = await f.brain.respond('show missing art');
    expect(list.text, contains('1 file'));
    expect(list.text, isNot(contains('SAMPLE ANCESTOR B')));
    await f.brain.respond('send these to Pipeline');
    expect(f.world.handoffs.single.ids, ['A']);
  });

  for (final request in [
    'how do I run a scan?',
    'please explain how to run a scan',
    'how do I run a scan and then mark 1 uncompletable?',
    'do not run a scan',
    "don't run a scan",
    'never run sentinel',
    'how do I know this cannot be fixed?',
    'how do I send 2 to Pipeline?',
    'do not send 2 to Pipeline',
    'how do I open 1 in Forge?',
    'do not open 1 in Forge',
    'how do I mark 1 uncompletable?',
    'do not ignore 1',
    'how do I rename this to policy?',
    'do not fix this song and rename it to policy',
  ]) {
    test('Informational/negative intent is read-only: $request', () async {
      final f = await prepare(2);
      expect((await f.brain.respond(request)).text, contains('No Sentinel action taken'));
      expect(f.world.scansStarted, 0);
      expect(f.world.handoffs, isEmpty);
      expect(f.world.forgeHandoffs, isEmpty);
      expect(f.world.statusMutations, isEmpty);
      expect(f.world.extractionRequests, 0);
    });
  }

  test('Explicit scan and scan-status route to Sentinel', () async {
    final f = await prepare(1);
    expect((await f.brain.respond('run a scan')).text, contains('Scan started'));
    expect(f.world.scansStarted, 1);
    expect((await f.brain.respond('scan summary')).text, 'SYNTHETIC SCAN STATUS');
    expect((await f.brain.respond('how is the scan?')).text, 'SYNTHETIC SCAN STATUS');
  });

  test('Numbered Forge choice preserves voice attribution and never extracts', () async {
    final f = await prepare(2);
    expect((await f.brain.respond('Open 2 in Forge', viaVoice: true)).text, contains('prefilled'));
    expect(f.world.forgeHandoffs, [(id: 'B', source: 'ghost/voice')]);
    expect(f.world.extractionRequests, 0);
  });

  test('Numbered queue choice sends only that hit', () async {
    final f = await prepare(2);
    await f.brain.respond('Send 2 to Pipeline');
    expect(f.world.handoffs.single.ids, ['B']);
  });

  test('Explicit status commands retain their routing', () async {
    final f = await prepare(2);
    await f.brain.respond('mark 2 uncompletable');
    await f.brain.respond('show missing art');
    await f.brain.respond('ignore 1');
    expect(f.world.statusMutations, ['B:NO_ARTWORK_SOURCE:ghost/text', 'A:ignored:ghost/text']);
  });

  test('Numbered actions never silently retarget a changed displayed list', () async {
    final f = await prepare(3);
    await f.brain.respond('ignore 1');
    expect((await f.brain.respond('mark 2 uncompletable')).text, contains('list changed'));
    expect((await f.brain.respond('Open 2 in Forge')).text, contains('list changed'));
    expect((await f.brain.respond('Send 2 to Pipeline')).text, contains('list changed'));
    expect(f.world.statusMutations, ['A:ignored:ghost/text']);
    expect(f.world.forgeHandoffs, isEmpty);
    expect(f.world.handoffs, isEmpty);
    await f.brain.respond('show missing art');
    await f.brain.respond('mark 1 uncompletable');
    expect(f.world.statusMutations.last, 'B:NO_ARTWORK_SOURCE:ghost/text');
  });

  test('Chained single-item sends cannot bypass bulk confirmation', () async {
    final f = await prepare(2);
    expect(
      (await f.brain.respond('send 1 to Pipeline and then send 2 to Pipeline')).text,
      contains('separate requests'),
    );
    expect(f.world.handoffs, isEmpty);
  });

  test('Q3 rename-to-policy dispatches only a Forge prefill', () async {
    final f = await prepare(1);
    expect((await f.brain.respond("fix this song's tags and rename it to policy")).text, contains('prefilled'));
    expect(f.world.forgeHandoffs, [(id: 'A', source: 'ghost/text')]);
    expect(f.world.extractionRequests, 0);
    expect(f.world.handoffs, isEmpty);
  });

  test('Whole-library paraphrase is refused', () async {
    final f = await prepare(1);
    expect((await f.brain.respond('fix everything')).text, contains("won't rewrite"));
    expect(f.world.handoffs, isEmpty);
    expect(f.world.forgeHandoffs, isEmpty);
  });
}
