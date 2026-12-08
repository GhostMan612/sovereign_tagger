// Copyright (c) 2024 Jhin Lee — MIT License (see ../LICENSE).
//
// Vendored excerpt from leehack/llamadart v0.26.0 (main 5257438473b97c297dcb7010028a162a0422bed6).
// Source file: lib/src/backends/llama_cpp/model_fd_api.dart.
// Copied verbatim: ModelFdStatus (lines 23-73), modelFdUnsupported
// (lines 148-181), modelFdFailure (lines 183-225).
// ADAPTED, not verbatim: the ModelFdApi class below keeps only the two
// constants the helpers reference (minimumNativeRelease, minimumVersion).
// The FFI resolver (ModelFdApi.tryResolve, load/ownerLoad fields) and the
// _bindingsSymbol lookup (lines 75-150, 227-241) were NOT copied: they need
// llamadart's generated bindings.dart and the llamadart-native runtime,
// neither of which this slice wires. The fd-load native call itself is
// ideas-only until a backend lands; this file is the status contract for it.
// The upstream import of '../../core/exceptions.dart' is re-pointed to
// 'llama_exceptions.dart' in this package; nothing else changed.

import 'llama_exceptions.dart';

/// The result of `llama_dart_model_load_from_fd`, as documented by
/// llamadart-native's `docs/model_load_from_fd.md`.
enum ModelFdStatus {
  /// `*out_model` is a tracked model.
  success(0),

  /// `out_model` was null.
  invalidArgument(1),

  /// The platform has no descriptor loader (Windows). Never a success.
  unsupported(2),

  /// The descriptor is negative, closed, write-only, not a regular file or
  /// not seekable.
  invalidDescriptor(3),

  /// The expected size differs from the size of the file.
  sizeMismatch(4),

  /// llama.cpp refused the file, or teardown cancelled the load.
  loadFailed(5),

  /// A caught exception, an unknown or inactive owner or no free descriptor.
  error(6);

  const ModelFdStatus(this.value);

  /// The value the wrapper returns.
  final int value;

  /// The status the wrapper returned as [value], or `null` for a value this
  /// release does not know.
  static ModelFdStatus? fromValue(int value) {
    for (final status in values) {
      if (status.value == value) return status;
    }
    return null;
  }
}

/// The optional caller-owned file-descriptor model loader of
/// llamadart-native, resolved as one unit.
///
/// `llama_dart_model_load_from_fd` and `llama_dart_owner_model_load_from_fd`
/// are the descriptor twins of the path loaders: they share the exit-teardown
/// guard, progress callback, cancellation and owner semantics, and the model
/// they return is tracked, so it is freed with the same `llama_dart_exit_free`
/// as a path-loaded one. The wrapper duplicates the descriptor and closes
/// only its duplicate, so the caller keeps its own.
///
/// A runtime resolves to `null` if it lacks any required export or reports

/// The native fd-loader contract, constants only.
///
/// The full [ModelFdApi] in llamadart also resolves `load` / `ownerLoad`
/// from the loaded llamadart-native runtime via dart:ffi. That resolver is
/// deliberately NOT vendored here: it depends on the generated bindings and
/// on a native library Tagger does not ship yet. These two constants are
/// kept so [modelFdUnsupported] and [modelFdFailure] stay verbatim.
abstract final class ModelFdApi {
  /// The oldest `llamadart-native` release that exports the loader.
  static const String minimumNativeRelease = 'v1.1.0-1';

  /// The version `llama_dart_model_fd_api_version` reports from
  /// [minimumNativeRelease] on every platform with a loader.
  static const int minimumVersion = 1;
}

/// The exception for a runtime without a descriptor loader.
///
/// Names the capability, the condition and [ModelFdApi.minimumNativeRelease];
/// loading from a descriptor never reports success without the loader.
LlamaUnsupportedException modelFdUnsupported({
  required bool isWindows,
  bool hasExitTeardown = true,
}) {
  const capability = 'Loading a model from a caller-owned file descriptor';
  const fallback =
      'Load the model by path instead, copying a file that has no '
      'local path into a local file first.';
  if (isWindows) {
    return LlamaUnsupportedException(
      '$capability is not supported on Windows: the llama.cpp runtime has no '
      'descriptor loader there. $fallback',
    );
  }
  final reason = hasExitTeardown
      ? 'the loaded llama.cpp runtime does not export '
            'llama_dart_model_fd_api_version, llama_dart_model_load_from_fd '
            'and llama_dart_owner_model_load_from_fd at version '
            '${ModelFdApi.minimumVersion} or later'
      : 'the loaded llama.cpp runtime predates the exit-teardown functions '
            'the loader builds on';
  return LlamaUnsupportedException(
    '$capability needs llamadart-native ${ModelFdApi.minimumNativeRelease} or '
    'later, but $reason. Use the package-pinned native runtime. $fallback',
  );
}

/// The exception for a non-success [status] of the descriptor loader.
///
/// The messages carry no path, descriptor content or native error text.

LlamaException modelFdFailure(int status, {required int size}) {
  const copyFallback = 'Copy the model to a local file and load it by path.';
  switch (ModelFdStatus.fromValue(status)) {
    case ModelFdStatus.success:
      throw StateError('A successful status has no failure.');
    case ModelFdStatus.invalidArgument:
      return LlamaArgumentException(
        'The native descriptor loader rejected its arguments.',
      );
    case ModelFdStatus.unsupported:
      return modelFdUnsupported(isWindows: true);
    case ModelFdStatus.invalidDescriptor:
      return LlamaArgumentException(
        'The file descriptor is not a readable, seekable regular file. A '
        'content provider that streams the document returns a pipe or a '
        'socket instead. $copyFallback',
        name: 'fileDescriptor',
      );
    case ModelFdStatus.sizeMismatch:
      return LlamaArgumentException(
        'The size of the file behind the descriptor is not the expected '
        '$size bytes. The file may be incomplete or have changed.',
        name: 'size',
        invalidValue: size,
      );
    case ModelFdStatus.loadFailed:
      return LlamaModelException(
        'llama.cpp could not load a model from the file descriptor: it is not '
        'a complete single-file GGUF at offset 0, cannot be memory-mapped '
        '(set ModelParams.useMmap to false to read it instead), or the load '
        'was cancelled.',
      );
    case ModelFdStatus.error:
      return LlamaModelException(
        'The native descriptor loader failed: it caught an exception, has no '
        'free descriptor or lost its owner.',
      );
    case null:
      return LlamaModelException(
        'The native descriptor loader returned the unknown status $status.',
      );
  }
}
