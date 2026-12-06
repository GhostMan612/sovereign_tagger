// T6A: Ghost golden tool-selection eval + stable error shape.
// Sovereign Tagger — Audit #4 T6-M1 / T6-m2.
import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/ghost_commands.dart';
import 'package:sovereign_tagger/services/ghost_brain.dart';
import 'package:sovereign_tagger/services/sentinel_store.dart';

class EvalGhostWorld extends GhostWorld {
  List<GrabberSearchHit> searchHits = const [
    GrabberSearchHit(title: 'Gling-Gló', artistOrChannel: 'Björk', url: 'https://example.invalid/watch?v=sample1'),
  ];
  List<GhostTrack> libraryTracks = const [
    GhostTrack(path: '/sample/neon-rain.flac', title: 'Neon Rain', artist: 'SAMPLE ARTIST', album: 'SAMPLE ALBUM'),
    GhostTrack(path: '/sample/static-hum.flac', title: 'Static Hum', artist: 'DULL BAND', album: 'GREY STATIC'),
  ];
  List<SentinelHit> cannedSentinelHits = [
    const SentinelHit(
      id: 'hit-1',
      uri: 'file:///sample/one.flac',
      path: '/sample/one.flac',
      size: 1000,
      dateAdded: 0,
      displayName: 'one.flac',
      expectedName: 'One.flac',
      issues: [SentinelIssue.missingArtwork],
      severity: 'medium',
      tagSnapshot: SentinelTagSnapshot(),
      firstSeen: '2026-01-01',
      lastSeen: '2026-01-01',
      scanId: 'scan-1',
    ),
    const SentinelHit(
      id: 'hit-2',
      uri: 'file:///sample/two.flac',
      path: '/sample/two.flac',
      size: 2000,
      dateAdded: 0,
      displayName: 'two.flac',
      expectedName: 'Two.flac',
      issues: [SentinelIssue.missingArtwork],
      severity: 'medium',
      tagSnapshot: SentinelTagSnapshot(),
      firstSeen: '2026-01-01',
      lastSeen: '2026-01-01',
      scanId: 'scan-1',
    ),
  ];
  SentinelSummary summary = const SentinelSummary(
    totalHits: 2,
    byStatus: {SentinelStatus.open: 2},
    byIssue: {SentinelIssue.missingArtwork: 2},
    bySeverity: {'medium': 2},
    lastScanId: 'scan-1',
  );
  String inspectSummary = 'INSPECT SUMMARY';
  bool openInForgeResult = true;
  bool markResult = true;
  bool ignoreResult = true;
  int pipelineSent = 1;
  Object? pipelineError;

  final searchCalls = <({String query, String source})>[];
  final downloadCalls = <({String url, String? label, bool isVideo, String mode, bool sendToForgeWhenDone})>[];
  final forgeCalls = <({String? targetPath, String? customQuery, bool fetchMetadata, bool fetchLyrics, bool useAcrFingerprint})>[];
  final openTabs = <int>[];
  final inspectCalls = <bool>[];
  final playCalls = <({List<GhostTrack> tracks, bool shuffle})>[];
  final queueCalls = <({List<GhostTrack> tracks, bool next})>[];
  final openInspectorCalls = <bool>[];
  final sentinelOpenCalls = <String>[];
  final pipelineCalls = <List<String>>[];
  final markCalls = <String>[];
  final ignoreCalls = <String>[];

  @override
  int get currentTab => 0;

  @override
  bool get hasMedia => true;

  @override
  bool get isPlaying => false;

  @override
  String get nowTitle => 'Neon Rain';

  @override
  String get nowArtist => 'SAMPLE ARTIST';

  @override
  int get queueLength => 0;

  @override
  bool get shuffle => false;

  @override
  String get repeat => 'off';

  @override
  bool get currentIsFavorite => false;

  @override
  Future<List<GhostTrack>> library() async => libraryTracks;

  @override
  Future<void> play() async {}

  @override
  Future<void> pause() async {}

  @override
  void next() {}

  @override
  void previous() {}

  @override
  void setShuffle(bool on) {}

  @override
  void setRepeat(String mode) {}

  @override
  void setSleepMinutes(int minutes) {}

  @override
  void setSleepAtEndOfTrack(bool on) {}

  @override
  Future<void> playTracks(List<GhostTrack> tracks, {bool shuffle = false}) async => playCalls.add((tracks: tracks, shuffle: shuffle));

  @override
  Future<void> queueTracks(List<GhostTrack> tracks, {bool next = false}) async => queueCalls.add((tracks: tracks, next: next));

  @override
  Future<List<GhostTrack>> favorites() async => const [];

  @override
  Future<void> clearQueueExceptCurrent() async {}

  @override
  void openTab(int index) => openTabs.add(index);

  @override
  void openPlayer() {}

  @override
  void openSettings() {}

  @override
  void openEq() {}

  @override
  void openPlaybackEngine() {}

  @override
  void grab(String url) {}

  @override
  bool forgeCurrent() => true;

  @override
  bool toggleFavoriteCurrent() => false;

  @override
  Future<bool> openUrl(String url) async => true;

  @override
  Future<bool> openWebPage(String url, String title) async => true;

  @override
  Future<List<GrabberSearchHit>> searchGrabber(String query, {String source = 'youtube'}) async {
    searchCalls.add((query: query, source: source));
    return searchHits;
  }

  @override
  Future<String?> downloadInGrabber(String url, {String? label, bool isVideo = false, String mode = 'm4a', bool sendToForgeWhenDone = false}) async {
    downloadCalls.add((url: url, label: label, isVideo: isVideo, mode: mode, sendToForgeWhenDone: sendToForgeWhenDone));
    return null;
  }

  @override
  Future<GhostForgeOutcome> forgeExtract({String? targetPath, String? customQuery, bool fetchMetadata = true, bool fetchLyrics = true, bool useAcrFingerprint = false}) async {
    forgeCalls.add((targetPath: targetPath, customQuery: customQuery, fetchMetadata: fetchMetadata, fetchLyrics: fetchLyrics, useAcrFingerprint: useAcrFingerprint));
    return const GhostForgeOutcome(ok: true, summary: 'Forge OK');
  }

  @override
  Future<String?> inspectActiveMedia({bool runForensics = false}) async {
    inspectCalls.add(runForensics);
    return inspectSummary;
  }

  @override
  void openMediaInspector({String? path, bool autoRunForensics = false}) => openInspectorCalls.add(autoRunForensics);

  @override
  Future<List<SentinelHit>> sentinelHits({String? issue, String? severity, String? status, int limit = 5}) async => cannedSentinelHits;

  @override
  Future<SentinelSummary?> sentinelSummary() async => summary;

  @override
  Future<bool> sentinelOpenInForge(String hitId, {String source = 'ghost/text'}) async {
    sentinelOpenCalls.add(hitId);
    return openInForgeResult;
  }

  @override
  Future<int> sentinelSendToPipeline(List<String> hitIds, {String source = 'ghost/text'}) async {
    pipelineCalls.add(hitIds);
    if (pipelineError != null) throw pipelineError!;
    return pipelineSent;
  }

  @override
  Future<bool> sentinelMarkUncompletable(String hitId, String reason, {String source = 'ghost/text'}) async {
    markCalls.add(hitId);
    return markResult;
  }

  @override
  Future<bool> sentinelIgnore(String hitId, String reason, {String source = 'ghost/text'}) async {
    ignoreCalls.add(hitId);
    return ignoreResult;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late EvalGhostWorld world;
  late GhostBrain brain;

  setUp(() {
    world = EvalGhostWorld();
    brain = GhostBrain(world);
    GhostCommandBus.pendingWorkbenchCommand.value = null;
  });

  tearDown(() {
    GhostCommandBus.pendingWorkbenchCommand.value = null;
  });

  Future<GhostReply> ask(String input) async => await brain.respond(input);

  group('golden tool selection (12 intents)', () {
    test('grabSearch routes to searchGrabber with the stripped query', () async {
      final reply = await ask('search youtube for Björk - Gling-Gló');
      expect(reply.text, contains('Gling-Gló'));
      expect(world.searchCalls, hasLength(1));
      expect(world.searchCalls.single.query, 'Björk - Gling-Gló');
      expect(world.searchCalls.single.source, 'youtube');
      expect(world.downloadCalls, isEmpty);
    });

    test('grabDownload searches then downloads the top hit as m4a', () async {
      await ask('download Björk - Gling-Gló from youtube');
      expect(world.searchCalls, hasLength(1));
      expect(world.downloadCalls, hasLength(1));
      expect(world.downloadCalls.single.url, 'https://example.invalid/watch?v=sample1');
      expect(world.downloadCalls.single.label, 'Gling-Gló');
      expect(world.downloadCalls.single.mode, 'm4a');
      expect(world.downloadCalls.single.sendToForgeWhenDone, isFalse);
    });

    test('grabThenForge downloads with sendToForgeWhenDone', () async {
      await ask('download Björk - Gling-Gló from youtube for the forge');
      expect(world.searchCalls, hasLength(1));
      expect(world.searchCalls.single.query, 'Björk - Gling-Gló from youtube for the forge');
      expect(world.downloadCalls, hasLength(1));
      expect(world.downloadCalls.single.sendToForgeWhenDone, isTrue);
      expect(world.forgeCalls, isEmpty);
    });

    test('forgeExtractMetadata fetches metadata and lyrics, no ACR', () async {
      await ask('extract metadata for this song');
      expect(world.forgeCalls, hasLength(1));
      expect(world.forgeCalls.single.fetchMetadata, isTrue);
      expect(world.forgeCalls.single.fetchLyrics, isTrue);
      expect(world.forgeCalls.single.useAcrFingerprint, isFalse);
    });

    test('forgeFindLyrics fetches lyrics only', () async {
      await ask('find lyrics for this song');
      expect(world.forgeCalls, hasLength(1));
      expect(world.forgeCalls.single.fetchMetadata, isFalse);
      expect(world.forgeCalls.single.fetchLyrics, isTrue);
      expect(world.forgeCalls.single.useAcrFingerprint, isFalse);
    });

    test('forgeAcrIdentify uses the ACR fingerprint', () async {
      await ask('identify this song with acrcloud fingerprint');
      expect(world.forgeCalls, hasLength(1));
      expect(world.forgeCalls.single.fetchMetadata, isTrue);
      expect(world.forgeCalls.single.fetchLyrics, isFalse);
      expect(world.forgeCalls.single.useAcrFingerprint, isTrue);
    });

    test('forgeFullAuto fetches metadata and lyrics', () async {
      await ask('auto tag everything in forge');
      expect(world.forgeCalls, hasLength(1));
      expect(world.forgeCalls.single.fetchMetadata, isTrue);
      expect(world.forgeCalls.single.fetchLyrics, isTrue);
      expect(world.forgeCalls.single.useAcrFingerprint, isFalse);
    });

    test('workbenchWhisper opens tab 3 and queues a Whisper command', () async {
      await ask('run whisper transcription');
      expect(world.openTabs, contains(3));
      expect(GhostCommandBus.pendingWorkbenchCommand.value?.task, WorkbenchTaskType.transcribeLyricsWhisper);
    });

    test('workbenchReplayGain opens tab 3 and queues a ReplayGain command', () async {
      await ask('run replaygain scan');
      expect(world.openTabs, contains(3));
      expect(GhostCommandBus.pendingWorkbenchCommand.value?.task, WorkbenchTaskType.analyzeReplayGain);
    });

    test('playSemanticVibe plays the vector winner', () async {
      final reply = await ask('play songs about neon rain');
      expect(world.playCalls, hasLength(1));
      expect(world.playCalls.single.tracks, hasLength(1));
      expect(world.playCalls.single.tracks.single.title, 'Neon Rain');
      expect(reply.text, contains('Neon Rain'));
    });

    test('inspectMedia returns the forensics summary without forensics', () async {
      final reply = await ask('what is the bitrate codec sample rate of this song');
      expect(world.inspectCalls, [false]);
      expect(reply.text, 'INSPECT SUMMARY');
    });

    test('auditLossless runs forensics', () async {
      final reply = await ask('check if this flac is true lossless');
      expect(world.inspectCalls, [true]);
      expect(reply.text, 'INSPECT SUMMARY');
    });
  });

  group('deliberate mis-route fails the eval', () {
    test('a grabber download must not reach the forge', () async {
      await ask('download Björk - Gling-Gló from youtube');
      expect(world.forgeCalls, isEmpty);
      expect(world.downloadCalls, hasLength(1));
    });

    test('a lyrics request must not open the workbench', () async {
      await ask('find lyrics for this song');
      expect(world.openTabs, isEmpty);
      expect(GhostCommandBus.pendingWorkbenchCommand.value, isNull);
    });
  });

  group('stable error shape (T6-m2)', () {
    Future<void> showList() async {
      final reply = await ask('show missing art');
      expect(reply.text, contains('one.flac'));
    }

    test('unknown sentinel number echoes the number', () async {
      await showList();
      final reply = await ask('open 7 in forge');
      expect(reply.errorCode, 'unknown_sentinel_number');
      expect(reply.errorId, '7');
      expect(world.sentinelOpenCalls, isEmpty);
    });

    test('failed forge open echoes the hit id', () async {
      await showList();
      world.openInForgeResult = false;
      final reply = await ask('open 1 in forge');
      expect(reply.errorCode, 'sentinel_open_failed');
      expect(reply.errorId, 'hit-1');
    });

    test('failed mark echoes the hit id', () async {
      await showList();
      world.markResult = false;
      final reply = await ask('mark 2 uncompletable');
      expect(reply.errorCode, 'sentinel_mark_failed');
      expect(reply.errorId, 'hit-2');
    });

    test('failed ignore echoes the hit id', () async {
      await showList();
      world.ignoreResult = false;
      final reply = await ask('ignore 1');
      expect(reply.errorCode, 'sentinel_ignore_failed');
      expect(reply.errorId, 'hit-1');
    });

    test('pipeline refusal echoes the hit id', () async {
      await showList();
      world.pipelineError = StateError('pipeline down');
      final reply = await ask('send 1 to pipeline');
      expect(reply.errorCode, 'pipeline_refused');
      expect(reply.errorId, 'hit-1');
    });

    test('pipeline unavailable echoes the hit id', () async {
      await showList();
      world.pipelineSent = 0;
      final reply = await ask('send 2 to pipeline');
      expect(reply.errorCode, 'pipeline_unavailable');
      expect(reply.errorId, 'hit-2');
    });
  });
}
