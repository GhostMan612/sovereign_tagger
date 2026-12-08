// Copyright (c) 2024 Jhin Lee — MIT License (see ../LICENSE).
//
// Vendored excerpt from leehack/llamadart v0.26.0 (main 5257438473b97c297dcb7010028a162a0422bed6).
// Source file: lib/src/core/exceptions.dart.
// Copied verbatim: LlamaException (lines 6-20), LlamaModelException
// (lines 22-26), LlamaArgumentException (lines 84-96),
// LlamaUnsupportedException (lines 200-204).
// Every other exception class in that file was NOT copied: they belong to
// backends (image, speech, OpenVINO, speculative decoding) this slice does
// not wire. Add them only with a fresh live check and a README note.

/// Base class for all Llama-related exceptions.
abstract class LlamaException implements Exception {
  /// A human-readable error message.
  final String message;

  /// Optional detail about the error.
  final dynamic details;

  /// Creates a new [LlamaException].
  LlamaException(this.message, [this.details]);

  @override
  String toString() =>
      'LlamaException: $message${details != null ? ' ($details)' : ''}';
}

/// Exception thrown when a model fails to load.
class LlamaModelException extends LlamaException {
  /// Creates a new [LlamaModelException].
  LlamaModelException(super.message, [super.details]);
}

/// Exception thrown when an argument or a combination of parameters is
/// invalid, such as by `ModelParams.validate`.
class LlamaArgumentException extends LlamaException {
  /// The name of the rejected argument, or `null` when a combination of
  /// arguments is at fault.
  final String? name;

  /// The rejected value of [name].
  final Object? invalidValue;

  /// Creates a new [LlamaArgumentException].
  LlamaArgumentException(super.message, {this.name, this.invalidValue});
}

/// Exception thrown when an operation is not supported on the current platform.
class LlamaUnsupportedException extends LlamaException {
  /// Creates a new [LlamaUnsupportedException].
  LlamaUnsupportedException(super.message);
}
