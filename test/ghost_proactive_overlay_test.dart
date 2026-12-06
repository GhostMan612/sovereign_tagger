import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sovereign_tagger/core/feedback_settings.dart';
import 'package:sovereign_tagger/core/forge_request.dart';
import 'package:sovereign_tagger/core/ghost_commands.dart';
import 'package:sovereign_tagger/core/ghost_memory.dart';
import 'package:sovereign_tagger/core/ghost_settings.dart';
import 'package:sovereign_tagger/screens/main_shell.dart';
import 'package:sovereign_tagger/services/sentinel_store.dart';
import 'package:sovereign_tagger/widgets/ghost_avatar.dart';
import 'package:sovereign_tagger/widgets/ghost_chat_overlay.dart';
import 'package:sovereign_tagger/widgets/ghost_memory_reset_button.dart';

import 'ghost_memory_commands_test.dart' show MemoryWorld;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const embedding = MethodChannel('com.sovereign.tagger/embeddings');
  const paths = MethodChannel('plugins.flutter.io/path_provider');
  late Directory scratch;
  final scenarios = <({String name, WidgetTesterCallback run})>[];
  void scenario(String name, WidgetTesterCallback body) => scenarios.add((name: name, run: body));

  setUp(() {
    scratch = Directory('build/pr94-overlay-${DateTime.now().microsecondsSinceEpoch}').absolute..createSync(recursive: true);
    SharedPreferences.setMockInitialValues({'ghost_first_launch_complete_v2': true, 'ghost_auto_expand': false});
    SovereignState.currentTab.value = 4;
    SovereignState.pendingForge.value = null;
    FeedbackSettings.sound.value = false;
    FeedbackSettings.haptics.value = false;
    messenger.setMockMethodCallHandler(embedding, (call) async {
      if (call.method == 'isAvailable') return false;
      if (call.method == 'getStatus') return {'loaded': false, 'filesReady': false};
      return null;
    });
    messenger.setMockMethodCallHandler(paths, (_) async => scratch.path);
  });

  tearDown(() async {
    GhostSettings.proactive.value = false;
    GhostCommandBus.clearForgeFollowUp();
    SovereignState.pendingForge.value = null;
    if (scratch.existsSync()) scratch.deleteSync(recursive: true);
    messenger.setMockMethodCallHandler(embedding, null);
    messenger.setMockMethodCallHandler(paths, null);
  });

  Future<void> show(WidgetTester tester, MemoryWorld world, {bool sentinel = true}) async {
    final key = GlobalKey<GhostAvatarState>();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: Align(
        alignment: Alignment.bottomRight,
        child: GhostChatOverlay(
          accentColor: SovereignState.accentColor,
          ghostKey: key,
          ghostController: GhostAvatarController(key),
          sentinelSurface: sentinel,
          world: world,
        ),
      )),
    ));
    await tester.pump();
  }

  Future<void> open(WidgetTester tester) async {
    await tester.tap(find.byType(GhostAvatar));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    }
    await tester.pump();
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 400));
  }

  for (final sentinel in [false, true]) {
    scenario('${sentinel ? 'Sentinel' : 'Library'} offers only after explicit chat expansion', (tester) async {
      GhostSettings.proactive.value = true;
      final world = MemoryWorld();
      await show(tester, world, sentinel: sentinel);
      expect(world.summaryReads, 0);
      await open(tester);
      expect(world.summaryReads, 1);
      expect(find.textContaining('Library check:'), findsOneWidget);
      expect(world.scansStarted, 0);
      expect(world.forgeHandoffs, isEmpty);
      await close(tester);
    });
  }

  scenario('default OFF remains inert even with Sentinel chat open', (tester) async {
    final world = MemoryWorld();
    await show(tester, world);
    await open(tester);
    expect(world.summaryReads, 0);
    expect(find.textContaining('Library check:'), findsNothing);
    await close(tester);
  });

  for (final invalidation in ['off', 'collapse', 'input', 'background', 'dispose']) {
    scenario('delayed overlay offer is rejected after $invalidation', (tester) async {
      GhostSettings.proactive.value = true;
      final world = MemoryWorld();
      final completion = Completer<SentinelSummary?>();
      world.delayedSummary = completion.future;
      await show(tester, world);
      await open(tester);
      if (invalidation == 'off') GhostSettings.proactive.value = false;
      if (invalidation == 'collapse') await tester.tap(find.byType(GhostAvatar));
      if (invalidation == 'input') await tester.enterText(find.byType(TextField), 'manual query');
      if (invalidation == 'background') {
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      }
      if (invalidation == 'dispose') await close(tester);
      completion.complete(SentinelSummary(
        totalHits: 1, byStatus: const {'open': 1}, byIssue: const {}, bySeverity: const {'low': 1},
        lastScanId: 'DELAYED', generatedAt: '2026-12-01',
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.textContaining('Library check:'), findsNothing);
      if (invalidation == 'background') {
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      }
      await close(tester);
    });
  }

  scenario('covered Library route cannot claim or display an offer', (tester) async {
    GhostSettings.proactive.value = true;
    final world = MemoryWorld();
    final completion = Completer<SentinelSummary?>();
    world.delayedSummary = completion.future;
    await show(tester, world, sentinel: false);
    await open(tester);
    final context = tester.element(find.byType(GhostChatOverlay));
    unawaited(Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('SYNTHETIC ROUTE')))));
    await tester.pump(const Duration(milliseconds: 400));
    completion.complete(SentinelSummary(
      totalHits: 1, byStatus: const {'open': 1}, byIssue: const {}, bySeverity: const {},
      lastScanId: 'COVERED', generatedAt: '2026-12-01',
    ));
    await tester.pump();
    expect(GhostMemory.lastSentinelSummary, isEmpty);
    await close(tester);
  });

  scenario('saved-file chip uses its captured path, prefills only, and is single-use', (tester) async {
    GhostSettings.proactive.value = true;
    final file = File('${scratch.path}/SAMPLE ANCESTOR A.flac')..writeAsStringSync('synthetic fixture');
    final before = file.readAsBytesSync();
    GhostCommandBus.offerForgeFollowUp(
      request: ForgeRequest(path: file.path, origin: ForgeOrigin.library, suggestedFileName: '01 - SAMPLE ANCESTOR A.flac'),
      displayName: 'SAMPLE ANCESTOR A.flac',
    );
    await show(tester, MemoryWorld(), sentinel: false);
    await open(tester);
    final chip = find.byKey(const ValueKey('ghost_overlay_chip_Review saved file'));
    expect(chip, findsOneWidget);
    final callback = tester.widget<ActionChip>(chip).onPressed!;
    callback();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump();
    expect(SovereignState.pendingForge.value!.path, file.path);
    expect(SovereignState.pendingForge.value!.suggestedFileName, '01 - SAMPLE ANCESTOR A.flac');
    expect(SovereignState.pendingForge.value!.autoTask, ForgeAutoTask.none);
    expect(file.readAsBytesSync(), before);
    SovereignState.pendingForge.value = null;
    callback();
    await tester.pump();
    expect(SovereignState.pendingForge.value, isNull);
    await close(tester);
  });

  scenario('forget invalidates an already displayed saved-file chip', (tester) async {
    GhostSettings.proactive.value = true;
    final file = File('${scratch.path}/SAMPLE ANCESTOR A.flac')..writeAsStringSync('synthetic fixture');
    GhostCommandBus.offerForgeFollowUp(
      request: ForgeRequest(path: file.path, origin: ForgeOrigin.library),
      displayName: 'SAMPLE ANCESTOR A.flac',
    );
    await show(tester, MemoryWorld(), sentinel: false);
    await open(tester);
    final callback = tester.widget<ActionChip>(find.byKey(const ValueKey('ghost_overlay_chip_Review saved file'))).onPressed!;
    await GhostMemory.forgetAll();
    callback();
    await tester.pump();
    expect(SovereignState.pendingForge.value, isNull);
    await close(tester);
  });

  scenario('Settings reset control requires confirmation and preserves data on cancel', (tester) async {
    await GhostMemory.recordPlay(path: '/synthetic/A.flac', title: 'Test Track 01', artist: 'SAMPLE ANCESTOR A');
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: GhostMemoryResetButton())));
    await tester.tap(find.byKey(const ValueKey('memory_reset_open')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const ValueKey('memory_reset_keep')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(GhostMemory.history, hasLength(1));
    await tester.tap(find.byKey(const ValueKey('memory_reset_open')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const ValueKey('memory_reset_forget')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(GhostMemory.history, isEmpty);
    await close(tester);
  });

  testWidgets('T4-T6 production overlay and Settings lifecycle scenarios', (tester) async {
    for (final entry in scenarios) {
      SharedPreferences.setMockInitialValues({'ghost_first_launch_complete_v2': true, 'ghost_auto_expand': false});
      await GhostSettings.load(await SharedPreferences.getInstance());
      await GhostMemory.forgetAll();
      SovereignState.currentTab.value = 4;
      SovereignState.pendingForge.value = null;
      debugPrint('PR94 widget scenario: ${entry.name}');
      try {
        await entry.run(tester);
      } finally {
        await close(tester);
        for (var i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 100));
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        }
      }
    }
  }, timeout: const Timeout(Duration(minutes: 3)));
}
