// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/vault_backend.dart';

/// Fake backend that fails [failuresLeft] times with a transient
/// error (or a permanent one when [transient] is false), then
/// succeeds. Counts every attempt.
class FlakyBackend implements VaultBackend {
  FlakyBackend({required this.failuresLeft, this.transient = true});

  int failuresLeft;
  final bool transient;
  int attempts = 0;

  @override
  Future<void> test() async {
    attempts++;
    if (failuresLeft > 0) {
      failuresLeft--;
      throw _boom();
    }
  }

  Object _boom() => transient
      ? FileSystemException(
          'resource temporarily unavailable',
          '',
          OSError('Resource temporarily unavailable', 11),
        )
      : StateError('permanent failure');

  @override
  Future<int?> getFreeSpace() async => 1234;

  @override
  Future<void> save(String handle, List<int> bytes) async {}

  @override
  Future<List<int>?> load(String handle) async => null;

  @override
  Future<List<String>> list() async => <String>[];

  @override
  Future<void> remove(String handle) async {}

  @override
  Future<void> rename(String from, String to) async {}

  @override
  Future<void> removeAll() async {}

  @override
  bool isTransientException(Object error) =>
      error is FileSystemException &&
      error.osError?.errorCode == 11;
}

void main() {
  group('LocalFileVaultBackend', () {
    late Directory tmp;
    late LocalFileVaultBackend backend;

    setUp(() async {
      tmp = await Directory.systemTemp.createTemp('tagger-backend-');
      backend = LocalFileVaultBackend(tmp);
    });

    tearDown(() async {
      if (await tmp.exists()) await tmp.delete(recursive: true);
    });

    test('round-trips save/load/list/remove/rename/removeAll', () async {
      await backend.test();
      expect(await backend.list(), isEmpty);
      expect(await backend.getFreeSpace(), isNull);
      expect(await backend.load('missing'), isNull);

      await backend.save('set-a', <int>[1, 2, 3]);
      await backend.save('set-b', <int>[4, 5]);
      expect(await backend.list(), <String>['set-a', 'set-b']);
      expect(await backend.load('set-a'), <int>[1, 2, 3]);

      await backend.rename('set-b', 'set-c');
      expect(await backend.list(), <String>['set-a', 'set-c']);
      expect(
        () => backend.rename('nope', 'set-d'),
        throwsA(isA<VaultBackendException>()),
      );

      await backend.remove('set-a');
      await backend.remove('set-a'); // Missing remove is a no-op.
      expect(await backend.list(), <String>['set-c']);

      await backend.removeAll();
      expect(await backend.list(), isEmpty);
    });

    test('rejects handles that could escape the root', () {
      for (final bad in <String>[
        '',
        '../escape',
        'a/b',
        'a\\b',
        '.hidden',
        'has space',
      ]) {
        expect(
          () => backend.save(bad, <int>[0]),
          throwsA(isA<VaultBackendException>()),
          reason: 'handle "$bad"',
        );
      }
      // A traversal handle must not have created anything outside.
      expect(tmp.listSync(), isEmpty);
    });

    test('save failure leaves no partial or temp file behind', () async {
      // A regular file in place of the root directory makes every
      // write fail deterministically (no permission tricks, which
      // root would bypass).
      final notADir = File('${tmp.path}/not-a-dir');
      await notADir.writeAsString('x');
      final broken = LocalFileVaultBackend(Directory(notADir.path));
      await expectLater(
        () => broken.save('set-a', <int>[1, 2, 3]),
        throwsA(isA<VaultBackendException>()),
      );
      expect(await broken.list(), isEmpty);
      expect(tmp.listSync().whereType<File>().length, 1);
    });

    test('isTransientException only for EINTR/EAGAIN', () {
      expect(
        backend.isTransientException(
          FileSystemException('', '', OSError('', 11)),
        ),
        isTrue,
      );
      expect(
        backend.isTransientException(
          FileSystemException('', '', OSError('', 4)),
        ),
        isTrue,
      );
      expect(
        backend.isTransientException(
          FileSystemException('No space left on device', ''),
        ),
        isFalse,
      );
      expect(backend.isTransientException(StateError('x')), isFalse);
    });
  });

  group('RetryVaultBackend', () {
    test('retries transient failures and then succeeds', () async {
      final flaky = FlakyBackend(failuresLeft: 2);
      final retrying = RetryVaultBackend(flaky, retryDelay: Duration.zero);
      await retrying.test();
      expect(flaky.attempts, 3);
    });

    test('does not retry permanent failures', () async {
      final flaky = FlakyBackend(failuresLeft: 5, transient: false);
      final retrying = RetryVaultBackend(flaky, retryDelay: Duration.zero);
      await expectLater(() => retrying.test(), throwsStateError);
      expect(flaky.attempts, 1);
    });

    test('gives up after maxAttempts on persistent transient failure',
        () async {
      final flaky = FlakyBackend(failuresLeft: 99);
      final retrying = RetryVaultBackend(
        flaky,
        maxAttempts: 3,
        retryDelay: Duration.zero,
      );
      await expectLater(
        () => retrying.test(),
        throwsA(isA<FileSystemException>()),
      );
      expect(flaky.attempts, 3);
    });

    test('rejects maxAttempts below 1 and negative delays', () {
      final flaky = FlakyBackend(failuresLeft: 0);
      expect(
        () => RetryVaultBackend(flaky, maxAttempts: 0),
        throwsArgumentError,
      );
      expect(
        () => RetryVaultBackend(
          flaky,
          retryDelay: const Duration(milliseconds: -1),
        ),
        throwsArgumentError,
      );
    });

    test('defaults match Seedvault RetryBackend (5, 2500 ms)', () {
      final retrying = RetryVaultBackend(FlakyBackend(failuresLeft: 0));
      expect(retrying.maxAttempts, 5);
      expect(retrying.retryDelay, const Duration(milliseconds: 2500));
    });
  });
}
