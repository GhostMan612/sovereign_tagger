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
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sovereign_tagger/core/feedback_settings.dart';
import 'package:sovereign_tagger/core/ghost_commands.dart';
import 'package:sovereign_tagger/core/ghost_settings.dart';
import 'package:sovereign_tagger/core/playlists.dart';
import 'package:sovereign_tagger/screens/main_shell.dart';
import 'package:sovereign_tagger/screens/photos_screen.dart';
import 'package:sovereign_tagger/tabs/tab_library.dart';
import 'package:sovereign_tagger/widgets/ghost_avatar.dart';
import 'package:sovereign_tagger/widgets/ghost_chat_overlay.dart';
import 'package:sovereign_tagger/workbench/workbench_models.dart';
import 'package:sovereign_tagger/workbench/workbench_queue.dart';

import 'ghost_memory_commands_test.dart' show MemoryWorld;

class _WorkbenchDouble extends StatefulWidget {
  const _WorkbenchDouble({super.key, required this.ampProbe});

  final ValueNotifier<double> ampProbe;

  @override
  State<_WorkbenchDouble> createState() => _WorkbenchDoubleState();
}

class _WorkbenchDoubleState extends State<_WorkbenchDouble> {
  final WorkbenchQueue queue = WorkbenchQueue();
  final Map<String, List<String>> chains = {};
  final List<double> eqBands = List<double>.filled(15, 0.0);
  int deliveries = 0;

  @override
  void initState() {
    super.initState();
    widget.ampProbe.addListener(_onAmp);
    _loadChains();
  }

  void _onAmp() {
    if (!mounted) return;
    setState(() => deliveries++);
  }

  @override
  void dispose() {
    widget.ampProbe.removeListener(_onAmp);
    super.dispose();
  }

  Future<void> _loadChains() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('workbench_chains');
    if (raw == null || raw.isEmpty) return;
    final decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic>) {
      final loaded = <String, List<String>>{};
      decoded.forEach((key, value) {
        if (value is List) {
          loaded[key] = value
              .map((entry) => entry.toString())
              .where((entry) => DspOperation.chainableOperations.contains(entry))
              .toList();
        }
      });
      if (!mounted) return;
      setState(() => chains.addAll(loaded));
    }
  }

  Future<void> _persistChains() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('workbench_chains', jsonEncode(chains));
  }

  Future<void> _persistEq() async {
    final prefs = await SharedPreferences.getInstance();
    for (var i = 0; i < 15; i++) {
      await prefs.setDouble('eq15_band_$i', eqBands[i]);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            Text('QUEUE:${queue.totalJobs}'),
            Text('CHAIN:${chains['TEST_CHAIN']?.join(',') ?? 'NONE'}'),
            Text('EQ0:${eqBands[0]}'),
            Text('EQ7:${eqBands[7]}'),
            Text('DELIVERIES:$deliveries'),
            ElevatedButton(
              key: const ValueKey('test_config_add_job_a'),
              onPressed: () => setState(
                () => queue.addJob(
                  '/storage/music/SAMPLE A.flac',
                  'Normalize Audio (LUFS -14)',
                ),
              ),
              child: const Text('ADD_JOB_A'),
            ),
            ElevatedButton(
              key: const ValueKey('test_config_add_job_b'),
              onPressed: () => setState(
                () => queue.addJob(
                  '/storage/music/SAMPLE B.flac',
                  'Parametric EQ',
                ),
              ),
              child: const Text('ADD_JOB_B'),
            ),
            ElevatedButton(
              key: const ValueKey('test_config_save_chain'),
              onPressed: () {
                setState(() {
                  chains['TEST_CHAIN'] = [
                    'Normalize Audio (LUFS -14)',
                    'Parametric EQ',
                  ];
                });
                _persistChains();
              },
              child: const Text('SAVE_CHAIN'),
            ),
            ElevatedButton(
              key: const ValueKey('test_config_set_eq'),
              onPressed: () {
                setState(() {
                  eqBands[0] = 3.0;
                  eqBands[7] = -2.0;
                });
                _persistEq();
              },
              child: const Text('SET_EQ'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResettingWorkbenchDouble extends StatefulWidget {
  const _ResettingWorkbenchDouble();

  @override
  State<_ResettingWorkbenchDouble> createState() =>
      _ResettingWorkbenchDoubleState();
}

class _ResettingWorkbenchDoubleState extends State<_ResettingWorkbenchDouble> {
  WorkbenchQueue queue = WorkbenchQueue();

  @override
  Widget build(BuildContext context) {
    queue = WorkbenchQueue();
    return MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            Text('QUEUE:${queue.totalJobs}'),
            ElevatedButton(
              key: const ValueKey('test_config_add_job'),
              onPressed: () => setState(
                () => queue.addJob(
                  '/storage/music/SAMPLE A.flac',
                  'Normalize Audio (LUFS -14)',
                ),
              ),
              child: const Text('ADD_JOB'),
            ),
          ],
        ),
      ),
    );
  }
}

class _BuildListenerDouble extends StatefulWidget {
  const _BuildListenerDouble({super.key, required this.probe});

  final ValueNotifier<double> probe;

  @override
  State<_BuildListenerDouble> createState() => _BuildListenerDoubleState();
}

class _BuildListenerDoubleState extends State<_BuildListenerDouble> {
  int deliveries = 0;

  @override
  Widget build(BuildContext context) {
    widget.probe.addListener(() => deliveries++);
    return MaterialApp(
      home: Scaffold(
        body: Text('DELIVERIES:$deliveries'),
      ),
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const paths = MethodChannel('plugins.flutter.io/path_provider');
  const storage = MethodChannel('com.sovereign.tagger/storage');
  const permissions = MethodChannel('flutter.baseflow.com/permissions/methods');
  late Directory scratch;

  Future<void> flushAsync(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }

  Future<void> flipSurfaces(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(720, 1604));
    await tester.pump();
    await tester.binding.setSurfaceSize(const Size(1604, 720));
    await tester.pump();
    await tester.binding.setSurfaceSize(const Size(720, 1604));
    await tester.pump();
  }

  setUp(() {
    scratch = Directory(
      'build/t4q1-${DateTime.now().microsecondsSinceEpoch}',
    ).absolute
      ..createSync(recursive: true);
    SharedPreferences.setMockInitialValues({});
    SovereignState.currentTab.value = 0;
    SovereignState.pendingForge.value = null;
    PlaylistStore.resetForTest();
    messenger.setMockMethodCallHandler(paths, (_) async => scratch.path);
  });

  tearDown(() async {
    PlaylistStore.resetForTest();
    GhostSettings.proactive.value = false;
    GhostCommandBus.clearForgeFollowUp();
    SovereignState.pendingForge.value = null;
    if (scratch.existsSync()) scratch.deleteSync(recursive: true);
    messenger.setMockMethodCallHandler(paths, null);
    messenger.setMockMethodCallHandler(storage, null);
    messenger.setMockMethodCallHandler(permissions, null);
  });

  group('workbench rebuild survival (test double for TabWorkbench)', () {
    testWidgets('queue, chains and EQ survive rotation and re-pump',
        (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final probe = ValueNotifier<double>(0.0);
      addTearDown(probe.dispose);
      final widget = _WorkbenchDouble(ampProbe: probe);
      await tester.pumpWidget(widget);
      await tester.pump();

      await tester.tap(find.byKey(const ValueKey('test_config_add_job_a')));
      await tester.tap(find.byKey(const ValueKey('test_config_add_job_b')));
      await tester.tap(find.byKey(const ValueKey('test_config_save_chain')));
      await tester.tap(find.byKey(const ValueKey('test_config_set_eq')));
      await tester.pump();
      await flushAsync(tester);

      expect(find.text('QUEUE:2'), findsOneWidget);
      expect(
        find.text('CHAIN:Normalize Audio (LUFS -14),Parametric EQ'),
        findsOneWidget,
      );
      expect(find.text('EQ0:3.0'), findsOneWidget);
      expect(find.text('EQ7:-2.0'), findsOneWidget);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getDouble('eq15_band_0'), 3.0);
      expect(prefs.getDouble('eq15_band_7'), -2.0);
      final storedChains = jsonDecode(prefs.getString('workbench_chains')!);
      expect(storedChains['TEST_CHAIN'], [
        'Normalize Audio (LUFS -14)',
        'Parametric EQ',
      ]);

      await flipSurfaces(tester);
      expect(find.text('QUEUE:2'), findsOneWidget);
      expect(
        find.text('CHAIN:Normalize Audio (LUFS -14),Parametric EQ'),
        findsOneWidget,
      );
      expect(find.text('EQ0:3.0'), findsOneWidget);
      expect(find.text('EQ7:-2.0'), findsOneWidget);

      await tester.pumpWidget(widget);
      await tester.pump();
      expect(find.text('QUEUE:2'), findsOneWidget);
      expect(
        find.text('CHAIN:Normalize Audio (LUFS -14),Parametric EQ'),
        findsOneWidget,
      );
      expect(find.text('EQ0:3.0'), findsOneWidget);
      expect(find.text('EQ7:-2.0'), findsOneWidget);

      await tester.pumpWidget(
        _WorkbenchDouble(
          key: const ValueKey('fresh'),
          ampProbe: probe,
        ),
      );
      await tester.pump();
      await flushAsync(tester);
      expect(
        find.text('CHAIN:Normalize Audio (LUFS -14),Parametric EQ'),
        findsOneWidget,
      );
    });

    testWidgets('resetting double loses state on rebuild (sensitivity control)',
        (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      const widget = _ResettingWorkbenchDouble();
      await tester.pumpWidget(widget);
      await tester.pump();

      await tester.tap(find.byKey(const ValueKey('test_config_add_job')));
      await tester.pump();
      expect(find.text('QUEUE:0'), findsOneWidget);

      await flipSurfaces(tester);
      expect(find.text('QUEUE:0'), findsOneWidget);
    });

    testWidgets('amp listener delivers exactly once per set across rebuilds',
        (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final probe = ValueNotifier<double>(0.0);
      addTearDown(probe.dispose);
      final widget = _WorkbenchDouble(ampProbe: probe);
      await tester.pumpWidget(widget);
      await tester.pump();

      probe.value = 0.5;
      await tester.pump();
      probe.value = 0.6;
      await tester.pump();
      expect(find.text('DELIVERIES:2'), findsOneWidget);

      await flipSurfaces(tester);
      probe.value = 0.5;
      await tester.pump();
      expect(find.text('DELIVERIES:3'), findsOneWidget);

      await tester.pumpWidget(widget);
      await tester.pump();
      probe.value = 0.6;
      await tester.pump();
      expect(find.text('DELIVERIES:4'), findsOneWidget);
    });

    testWidgets('listener added in build duplicates deliveries (sensitivity control)',
        (tester) async {
      final probe = ValueNotifier<double>(0.0);
      addTearDown(probe.dispose);
      final key = GlobalKey<_BuildListenerDoubleState>();
      final widget = _BuildListenerDouble(key: key, probe: probe);
      await tester.pumpWidget(widget);
      await tester.pump();

      probe.value = 0.5;
      await tester.pump();
      expect(key.currentState!.deliveries, 1);

      await tester.pumpWidget(_BuildListenerDouble(key: key, probe: probe));
      await tester.pump();
      probe.value = 0.6;
      await tester.pump();
      expect(key.currentState!.deliveries, 3);
    });
  });

  group('library rebuild survival', () {
    testWidgets('search text survives rotation and re-pump', (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      const widget = MaterialApp(home: Scaffold(body: TabLibrary()));
      await tester.pumpWidget(widget);
      await tester.pump();
      await flushAsync(tester);

      final field = find.byType(TextField).first;
      await tester.enterText(field, 'SAMPLE ANCESTOR');
      await tester.pump();
      expect(
        tester.widget<TextField>(field).controller?.text,
        'SAMPLE ANCESTOR',
      );

      await flipSurfaces(tester);
      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller?.text,
        'SAMPLE ANCESTOR',
      );

      await tester.pumpWidget(widget);
      await tester.pump();
      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller?.text,
        'SAMPLE ANCESTOR',
      );
    });
  });

  group('photos grid rebuild survival', () {
    testWidgets('tiles survive rotation and re-pump', (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      messenger.setMockMethodCallHandler(permissions, (call) async {
        if (call.method == 'checkPermissionStatus') return 1;
        return null;
      });
      messenger.setMockMethodCallHandler(storage, (call) async {
        if (call.method == 'sdkInt') return 33;
        if (call.method == 'queryPhotos') {
          return [
            <String, Object?>{
              'id': 1,
              'uri': 'content://media/1',
              'path': '/photos/a.jpg',
              'displayName': 'a.jpg',
              'mime': 'image/jpeg',
              'size': 1000,
              'dateAdded': 1700000000,
              'width': 4000,
              'height': 3000,
            },
            <String, Object?>{
              'id': 2,
              'uri': 'content://media/2',
              'path': '/photos/b.jpg',
              'displayName': 'b.jpg',
              'mime': 'image/jpeg',
              'size': 2000,
              'dateAdded': 1700000001,
              'width': 3000,
              'height': 4000,
            },
          ];
        }
        if (call.method == 'loadPhotoThumbnail') return null;
        return null;
      });
      const widget = MaterialApp(home: PhotosScreen());
      await tester.pumpWidget(widget);
      await tester.pump();
      await flushAsync(tester);
      await tester.pump();

      expect(find.text('2 photos'), findsOneWidget);
      expect(find.byIcon(Icons.image_outlined), findsNWidgets(2));

      await flipSurfaces(tester);
      expect(find.text('2 photos'), findsOneWidget);
      expect(find.byIcon(Icons.image_outlined), findsNWidgets(2));

      await tester.pumpWidget(widget);
      await tester.pump();
      expect(find.text('2 photos'), findsOneWidget);
      expect(find.byIcon(Icons.image_outlined), findsNWidgets(2));
    });
  });

  group('orb rebuild survival', () {
    testWidgets('overlay state survives rotation, lifecycle and re-pump',
        (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      SharedPreferences.setMockInitialValues({
        'ghost_first_launch_complete_v2': true,
        'ghost_auto_expand': false,
      });
      SovereignState.currentTab.value = 4;
      FeedbackSettings.sound.value = false;
      FeedbackSettings.haptics.value = false;
      messenger.setMockMethodCallHandler(
        const MethodChannel('com.sovereign.tagger/embeddings'),
        (call) async {
          if (call.method == 'isAvailable') return false;
          if (call.method == 'getStatus') {
            return {'loaded': false, 'filesReady': false};
          }
          return null;
        },
      );
      GhostSettings.proactive.value = true;
      final world = MemoryWorld();
      final key = GlobalKey<GhostAvatarState>();
      final widget = MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomRight,
            child: GhostChatOverlay(
              accentColor: SovereignState.accentColor,
              ghostKey: key,
              ghostController: GhostAvatarController(key),
              sentinelSurface: true,
              world: world,
            ),
          ),
        ),
      );
      await tester.pumpWidget(widget);
      await tester.pump();

      await tester.tap(find.byType(GhostAvatar));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
      }
      await tester.pump();
      expect(find.textContaining('Library check:'), findsOneWidget);

      await flipSurfaces(tester);
      expect(find.textContaining('Library check:'), findsOneWidget);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(find.textContaining('Library check:'), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(find.textContaining('Library check:'), findsOneWidget);

      await tester.pumpWidget(widget);
      await tester.pump();
      expect(find.textContaining('Library check:'), findsOneWidget);
      messenger.setMockMethodCallHandler(
        const MethodChannel('com.sovereign.tagger/embeddings'),
        null,
      );
    });
  });

  group('process-death restore', () {
    test('detached lifecycle flushes pending playlist state to disk', () async {
      PlaylistStore.playlists.value = [
        Playlist(id: 'p2', name: 'DETACHED MIX', paths: ['/music/c.flac'], created: 2),
      ];
      PlaylistStore.favorites.value = {'/music/c.flac'};
      await flushForLifecycle(AppLifecycleState.detached);
      PlaylistStore.resetForTest();
      await PlaylistStore.load();
      expect(PlaylistStore.playlists.value.single.name, 'DETACHED MIX');
      expect(PlaylistStore.playlists.value.single.paths, ['/music/c.flac']);
      expect(PlaylistStore.favorites.value, {'/music/c.flac'});
    });

    test('workbench chains preference round-trips through JSON', () async {
      final playlist = Playlist(
        id: 'p1',
        name: 'TEST MIX',
        paths: ['/music/a.flac', '/music/b.flac'],
        created: 1700000000,
      );
      PlaylistStore.playlists.value = [playlist];
      PlaylistStore.favorites.value = {'/music/a.flac'};
      PlaylistStore.recent.value = ['/music/b.flac'];
      await PlaylistStore.flushNow();

      PlaylistStore.resetForTest();
      await PlaylistStore.load();
      expect(PlaylistStore.playlists.value.length, 1);
      expect(PlaylistStore.playlists.value.first.name, 'TEST MIX');
      expect(PlaylistStore.playlists.value.first.paths,
          ['/music/a.flac', '/music/b.flac']);
      expect(PlaylistStore.favorites.value, {'/music/a.flac'});
      expect(PlaylistStore.recent.value, ['/music/b.flac']);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'workbench_chains',
        jsonEncode({
          'TEST_CHAIN': ['Normalize Audio (LUFS -14)', 'Parametric EQ'],
        }),
      );
      final raw = prefs.getString('workbench_chains');
      final decoded = jsonDecode(raw!);
      final reloaded = <String, List<String>>{};
      (decoded as Map<String, dynamic>).forEach((key, value) {
        if (value is List) {
          reloaded[key] = value
              .map((entry) => entry.toString())
              .where((entry) => DspOperation.chainableOperations.contains(entry))
              .toList();
        }
      });
      expect(reloaded['TEST_CHAIN'], [
        'Normalize Audio (LUFS -14)',
        'Parametric EQ',
      ]);
    });
  });
}
