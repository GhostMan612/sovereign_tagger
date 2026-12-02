import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/services/ghost_brain.dart';
import 'package:sovereign_tagger/services/sentinel_store.dart';

import 'ghost_sentinel_test.dart' show SpyWorld, fixtureHit;

class PagingWorld extends SpyWorld {
  PagingWorld(int count)
      : super([for (var i = 1; i <= count; i++) fixtureHit(i.toString().padLeft(2, '0'))]);

  bool noScan = false;

  @override
  Future<SentinelSummary?> sentinelSummary() async {
    if (noScan) return null;
    return super.sentinelSummary();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final count in [0, 1, 5]) {
    test('Ghost $count-hit list can page past the end and restart safely', () async {
      final world = PagingWorld(count);
      final brain = GhostBrain(world);
      final first = await brain.respond('show ghost files');
      expect(first.text, contains(count == 0 ? 'No ghost files' : 'showing 1–$count'));
      final next = await brain.respond('next 5');
      expect(next.text, contains(count == 0 ? 'No ghost files' : "That's the whole list"));
      final restart = await brain.respond('next 5');
      expect(restart.text, contains(count == 0 ? 'No ghost files' : 'showing 1–$count'));
      expect(world.handoffs, isEmpty);
      expect(world.forgeHandoffs, isEmpty);
      expect(world.scansStarted, 0);
    });
  }

  test('Next one advances beyond the previously displayed page', () async {
    final world = PagingWorld(7);
    final brain = GhostBrain(world);
    expect((await brain.respond('show ghost files')).text, contains('showing 1–5'));
    final sixth = await brain.respond('next one');
    expect(sixth.text, contains('showing 6–6'));
    expect(sixth.text, contains('SAMPLE ANCESTOR 06'));
    expect(sixth.text, isNot(contains('SAMPLE ANCESTOR 02')));
    expect((await brain.respond('next 5')).text, contains('showing 7–7'));
    expect((await brain.respond('next 5')).text, contains("That's the whole list"));
    expect((await brain.respond('next 5')).text, contains('showing 1–5'));
  });

  test('Mixed five and single-item pages never skip or overlap entries', () async {
    final world = PagingWorld(12);
    final brain = GhostBrain(world);
    await brain.respond('show ghost files');
    expect((await brain.respond('next 5')).text, contains('showing 6–10'));
    expect((await brain.respond('next one')).text, contains('showing 11–11'));
    expect((await brain.respond('next one')).text, contains('showing 12–12'));
    expect((await brain.respond('next one')).text, contains("That's the whole list"));
    expect((await brain.respond('next one')).text, contains('showing 1–1'));
    expect((await brain.respond('next 5')).text, contains('showing 2–6'));
  });

  test('Shrinking ghost list resets the cursor and reports the change', () async {
    final world = PagingWorld(12);
    final brain = GhostBrain(world);
    await brain.respond('show ghost files');
    await brain.respond('next 5');
    world.hits.removeRange(0, 11);
    final fresh = await brain.respond('next 5');
    expect(fresh.text, contains('list changed'));
    expect(fresh.text, contains('showing 1–1'));
    expect(fresh.text, contains('SAMPLE ANCESTOR 12'));
  });

  test('Clearing a ghost list cannot leave actionable cached hits', () async {
    final world = PagingWorld(7);
    final brain = GhostBrain(world);
    await brain.respond('show ghost files');
    world.hits.clear();
    expect((await brain.respond('next one')).text, contains('No ghost files'));
    expect((await brain.respond('Open 1 in Forge')).text, contains('list changed'));
    expect((await brain.respond('Send 1 to Pipeline')).text, contains('list changed'));
    expect(world.forgeHandoffs, isEmpty);
    expect(world.handoffs, isEmpty);
  });

  test('Growing a ghost list restarts with fresh numbering', () async {
    final world = PagingWorld(1);
    final brain = GhostBrain(world);
    await brain.respond('show ghost files');
    world.hits.insert(0, fixtureHit('00'));
    final fresh = await brain.respond('next 5');
    expect(fresh.text, contains('list changed'));
    expect(fresh.text, contains('showing 1–2'));
    expect(fresh.text.indexOf('SAMPLE ANCESTOR 00'), lessThan(fresh.text.indexOf('SAMPLE ANCESTOR 01')));
  });

  test('Cached ghost choices are invalidated by status changes', () async {
    final world = PagingWorld(3);
    final brain = GhostBrain(world);
    await brain.respond('show ghost files');
    await brain.respond('ignore 1');
    expect((await brain.respond('Open 2 in Forge')).text, contains('list changed'));
    expect((await brain.respond('Send 2 to Pipeline')).text, contains('list changed'));
    expect((await brain.respond('mark 2 uncompletable')).text, contains('list changed'));
    expect(world.statusMutations, ['01:ignored:ghost/text']);
    expect(world.forgeHandoffs, isEmpty);
    expect(world.handoffs, isEmpty);
    expect((await brain.respond('next 5')).text, contains('showing 1–2'));
    await brain.respond('Open 1 in Forge');
    expect(world.forgeHandoffs.single.id, '02');
  });

  test('Ghost classification changes cannot reuse old numbered choices', () async {
    final world = PagingWorld(2);
    final brain = GhostBrain(world);
    await brain.respond('show ghost files');
    world.hits[0] = world.hits[0].copyWith(tagSnapshot: const SentinelTagSnapshot(
      title: 'Test Track 01', artist: 'SAMPLE ANCESTOR A',
    ));
    expect((await brain.respond('Open 1 in Forge')).text, contains('list changed'));
    expect((await brain.respond('next one')).text, contains('showing 1–1'));
    expect(world.forgeHandoffs, isEmpty);
  });

  test('Empty issue-list request clears a previously active ghost list', () async {
    final world = PagingWorld(2);
    final brain = GhostBrain(world);
    await brain.respond('show ghost files');
    expect((await brain.respond('show bad names')).text, contains('No files'));
    expect((await brain.respond('Open 1 in Forge')).text, contains('list changed'));
    expect(world.forgeHandoffs, isEmpty);
  });

  test('No-scan paging remains read-only rather than advancing playback', () async {
    final world = PagingWorld(2)..noScan = true;
    final brain = GhostBrain(world);
    expect((await brain.respond('show ghost files')).text, contains('No scan yet'));
    expect((await brain.respond('next 5')).text, contains('No scan yet'));
    expect((await brain.respond('Open 1 in Forge')).text, contains('list changed'));
    expect(world.forgeHandoffs, isEmpty);
  });

  for (final request in ['do not open 1 in Forge', 'how do I send 1 to Pipeline?', 'do not ignore 1']) {
    test('Ghost-list context preserves negative/question safety: $request', () async {
      final world = PagingWorld(2);
      final brain = GhostBrain(world);
      await brain.respond('show ghost files');
      expect((await brain.respond(request)).text, contains('No Sentinel action taken'));
      expect(world.forgeHandoffs, isEmpty);
      expect(world.handoffs, isEmpty);
      expect(world.statusMutations, isEmpty);
    });
  }

  for (final number in [0, 2, 999]) {
    test('Out-of-range ghost choice $number cannot dispatch', () async {
      final world = PagingWorld(1);
      final brain = GhostBrain(world);
      await brain.respond('show ghost files');
      expect((await brain.respond('Open $number in Forge')).text, contains('unavailable'));
      expect(world.forgeHandoffs, isEmpty);
    });
  }
}
