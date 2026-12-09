// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================
// SPDX-FileCopyrightText: 2020 The Calyx Institute
// SPDX-License-Identifier: Apache-2.0
//
// Backup backend abstraction: one interface with pluggable
// backends, plus a retry decorator, adapted from Seedvault
// (seedvault-app/seedvault, Apache-2.0):
// core/.../backends/Backend.kt (test, getFreeSpace, save, load,
// list, remove, rename, removeAll, isTransientException,
// providerPackageName) and core/.../backends/RetryBackend.kt
// (max 5 retries, linear +2500 ms delay — explicitly NOT
// exponential, because the system backup API has strict timeouts).
//
// Only the LOCAL backend ships here: it is pure `dart:io` and
// verifiable on the VM. SAF / WebDAV / USB backends need a device
// (SAF tree + ContentResolver, USB plug events) or a network peer
// (WebDAV) and are specced, not built — see the Seedvault leftovers
// spec in the work dir. Wiring this interface into the backup
// write path (today backups are written directly to a user-picked
// file) is a follow-up; this file is the seam.
// Third-party notice: see LICENSES.md section 2.

import 'dart:async';
import 'dart:io';

/// Thrown when a backend operation fails. [cause] carries the
/// underlying error when one exists.
class VaultBackendException implements Exception {
  const VaultBackendException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() =>
      'VaultBackendException: $message${cause == null ? '' : ' ($cause)'}';
}

/// One backup destination. Handles are opaque backup-set ids, not
/// paths: the backend decides how a handle maps to storage.
///
/// Adapted from Seedvault's `Backend` interface. Differences are
/// deliberate: `providerPackageName` (an AOSP install concept) is
/// dropped; `getAvailableBackupFileHandles` (Seedvault's v1/v2
/// layout enumeration) is covered by [list]; [save] takes bytes
/// instead of a callback saver, because Tagger's payloads are
/// in-memory `.sov2` blobs.
abstract class VaultBackend {
  /// Probe that the backend is reachable and usable, without
  /// writing a backup. Throws [VaultBackendException] otherwise.
  Future<void> test();

  /// Free bytes available at the destination, or null when the
  /// backend cannot report it (the local backend returns null:
  /// `dart:io` has no disk-free query; the platform channel in
  /// `StorageClient.getFreeSpaceBytes` is the source for that).
  Future<int?> getFreeSpace();

  /// Store [bytes] under [handle]. The write must be atomic: a
  /// failed save leaves no partial file behind (Seedvault's
  /// `RetryBackend` carries a `TODO need to delete failed file?`
  /// for exactly this; the local backend writes temp + rename).
  Future<void> save(String handle, List<int> bytes);

  /// Load the bytes stored under [handle], or null when no such
  /// backup exists.
  Future<List<int>?> load(String handle);

  /// Handles currently stored, sorted ascending.
  Future<List<String>> list();

  /// Delete the backup under [handle]. Missing handles are a
  /// no-op so prune passes stay idempotent.
  Future<void> remove(String handle);

  /// Move the backup from [from] to [to]. Throws
  /// [VaultBackendException] when [from] does not exist.
  Future<void> rename(String from, String to);

  /// Delete every stored backup.
  Future<void> removeAll();

  /// Whether [error] is transient and worth retrying. Only
  /// transient failures are retried; anything else fails fast.
  bool isTransientException(Object error);
}

/// Local-file backend: one directory, one file per handle.
///
/// Handles must match `^[A-Za-z0-9][A-Za-z0-9_.-]*$` so a handle
/// can never escape the root directory (no separators, no `..`).
/// Files are stored under their handle name with no extension
/// mangling, so [list] returns handles directly.
class LocalFileVaultBackend implements VaultBackend {
  LocalFileVaultBackend(this.root);

  final Directory root;

  static final RegExp _handlePattern = RegExp(r'^[A-Za-z0-9][A-Za-z0-9_.-]*$');

  static void validateHandle(String handle) {
    if (!_handlePattern.hasMatch(handle)) {
      throw VaultBackendException(
        'Invalid backup handle "$handle": must match '
        '${_handlePattern.pattern}',
      );
    }
  }

  File _fileFor(String handle) {
    validateHandle(handle);
    return File('${root.path}/$handle');
  }

  @override
  Future<void> test() async {
    try {
      await root.create(recursive: true);
      final probe = File(
        '${root.path}/.vault-backend-probe-${DateTime.now().microsecondsSinceEpoch}',
      );
      await probe.writeAsBytes(<int>[0], flush: true);
      await probe.delete();
    } on VaultBackendException {
      rethrow;
    } catch (e) {
      throw VaultBackendException('Local backend is not writable', e);
    }
  }

  @override
  Future<int?> getFreeSpace() async => null;

  @override
  Future<void> save(String handle, List<int> bytes) async {
    final file = _fileFor(handle);
    final tmp = File('${file.path}.tmp-${DateTime.now().microsecondsSinceEpoch}');
    try {
      await root.create(recursive: true);
      await tmp.writeAsBytes(bytes, flush: true);
      await tmp.rename(file.path);
    } catch (e) {
      try {
        if (await tmp.exists()) await tmp.delete();
      } catch (_) {
        // Best effort: the torn temp file is reported, not hidden.
      }
      if (e is VaultBackendException) rethrow;
      throw VaultBackendException('Failed to save backup "$handle"', e);
    }
  }

  @override
  Future<List<int>?> load(String handle) async {
    final file = _fileFor(handle);
    try {
      if (!await file.exists()) return null;
      return await file.readAsBytes();
    } catch (e) {
      if (e is VaultBackendException) rethrow;
      throw VaultBackendException('Failed to load backup "$handle"', e);
    }
  }

  @override
  Future<List<String>> list() async {
    try {
      if (!await root.exists()) return <String>[];
      final handles = <String>[];
      await for (final entity in root.list(followLinks: false)) {
        if (entity is File) {
          final name = entity.path.split('/').last;
          if (_handlePattern.hasMatch(name)) handles.add(name);
        }
      }
      handles.sort();
      return handles;
    } catch (e) {
      throw VaultBackendException('Failed to list backups', e);
    }
  }

  @override
  Future<void> remove(String handle) async {
    final file = _fileFor(handle);
    try {
      if (await file.exists()) await file.delete();
    } catch (e) {
      if (e is VaultBackendException) rethrow;
      throw VaultBackendException('Failed to remove backup "$handle"', e);
    }
  }

  @override
  Future<void> rename(String from, String to) async {
    final source = _fileFor(from);
    final target = _fileFor(to);
    try {
      if (!await source.exists()) {
        throw VaultBackendException('No backup stored under "$from"');
      }
      await source.rename(target.path);
    } on VaultBackendException {
      rethrow;
    } catch (e) {
      throw VaultBackendException(
        'Failed to rename backup "$from" to "$to"',
        e,
      );
    }
  }

  @override
  Future<void> removeAll() async {
    try {
      if (!await root.exists()) return;
      await for (final entity in root.list(followLinks: false)) {
        if (entity is File) await entity.delete();
      }
    } catch (e) {
      throw VaultBackendException('Failed to remove all backups', e);
    }
  }

  @override
  bool isTransientException(Object error) {
    // Local disk errors are generally not transient. The only
    // retryable OS errors here are interrupted / would-block
    // syscalls (EINTR 4, EAGAIN 11); everything else — including
    // ENOSPC — fails fast. Network / USB backends override this
    // with their own transient set.
    if (error is FileSystemException) {
      final osError = error.osError;
      if (osError != null) {
        return osError.errorCode == 4 || osError.errorCode == 11;
      }
    }
    return false;
  }
}

/// Retry decorator for any [VaultBackend].
///
/// Retries a failed operation only when the inner backend reports
/// the error as transient ([VaultBackend.isTransientException]),
/// up to [maxAttempts] total attempts, with a fixed linear
/// [retryDelay] between attempts. Defaults are Seedvault's
/// `RetryBackend` values (max 5 retries, +2500 ms, linear — not
/// exponential). Pass [retryDelay] as [Duration.zero] in tests.
class RetryVaultBackend implements VaultBackend {
  RetryVaultBackend(
    this.inner, {
    this.maxAttempts = 5,
    this.retryDelay = const Duration(milliseconds: 2500),
  }) {
    if (maxAttempts < 1) {
      throw ArgumentError.value(maxAttempts, 'maxAttempts', 'Must be >= 1');
    }
    if (retryDelay < Duration.zero) {
      throw ArgumentError.value(
        retryDelay,
        'retryDelay',
        'Must be >= 0',
      );
    }
  }

  final VaultBackend inner;
  final int maxAttempts;
  final Duration retryDelay;

  Future<T> _retry<T>(Future<T> Function() attempt) async {
    Object? lastError;
    for (var i = 0; i < maxAttempts; i++) {
      try {
        return await attempt();
      } catch (e) {
        lastError = e;
        if (!inner.isTransientException(e) || i == maxAttempts - 1) {
          rethrow;
        }
        if (retryDelay > Duration.zero) {
          await Future<void>.delayed(retryDelay);
        }
      }
    }
    // Unreachable: the loop either returns or rethrows.
    throw VaultBackendException('Retry exhausted', lastError);
  }

  @override
  Future<void> test() => _retry(() => inner.test());

  @override
  Future<int?> getFreeSpace() => _retry(() => inner.getFreeSpace());

  @override
  Future<void> save(String handle, List<int> bytes) =>
      _retry(() => inner.save(handle, bytes));

  @override
  Future<List<int>?> load(String handle) =>
      _retry(() => inner.load(handle));

  @override
  Future<List<String>> list() => _retry(() => inner.list());

  @override
  Future<void> remove(String handle) => _retry(() => inner.remove(handle));

  @override
  Future<void> rename(String from, String to) =>
      _retry(() => inner.rename(from, to));

  @override
  Future<void> removeAll() => _retry(() => inner.removeAll());

  @override
  bool isTransientException(Object error) =>
      inner.isTransientException(error);
}
