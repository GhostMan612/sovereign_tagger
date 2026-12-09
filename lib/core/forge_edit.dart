// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================
//
// Forge staged-edit model — the Phonograph Plus 4-action tag-write
// discipline, re-implemented in Dart for Tagger's Forge.
//
// Attribution (GPL-3.0, chr56/Phonograph_Plus — REA pass 2, track 6):
//   Phonograph Plus, Copyright (c) 2022~2025 chr_56, GPL-3.0.
//   Pinned source: dev branch, commit fc84e5e916b4d4e1a5616911b089943e69c62016
//   (verified live 2026-12-07; LICENSE.txt re-read via gh api).
//   Behavioural source: model/metadata/EditAction.kt (four actions,
//   validate-then-execute executors, merge() dedup),
//   mechanism/metadata/edit/JAudioTaggerAudioMetadataEditor.kt
//   (one commit per file), ui/modules/tag/TagBrowserActivityViewModel.kt
//   (staged edits + diff preview + confirm-to-save),
//   ui/modules/tag/MultiTagBrowserActivityViewModel.kt (batch display).
//   No Phonograph Plus code is pasted here: this is a fresh Dart
//   implementation against Tagger's own native id3 channel (TagIO).
//   Phonograph Plus and Tagger share the GPL-3.0 licence, so no new
//   licence obligation arises; see LICENSES.md §2.
//
// What this module is NOT (track 6 pitfalls deliberately NOT reproduced):
//   - No enum-by-ordinal key mapping (P8). Keys are plain strings checked
//     against an explicit name table (TagIO.editableKeys + the ReplayGain
//     keys the native layer already supports); an unknown key is refused
//     loudly instead of silently mis-mapping to another frame.
//   - No write without verification (P7). Every write is followed by a
//     re-read and a read-back check (TagIO.verify plus explicit checks
//     for deletes, artwork, and ReplayGain keys); a mismatch is reported
//     in the per-file result and the caller must decide — never a
//     success message on a failed or mismatched write. This generalises
//     the T7-R2 ReplayGain call-site check to the whole Forge write path.
//   - No batch rollback pretence (P7). A failed commit() leaves earlier
//     files written; this module reports per-file results with an
//     explicit partial-failure state instead of claiming atomicity.
//   - ImageReplace is NOT always valid (P6). The replacement bytes are
//     validated in valid() — decodable base64, non-empty, JPEG/PNG magic
//     — so a missing or corrupt artwork file is caught before execute().
//   - No first-file-only writability gate (P10). A batch is gated on ALL
//     files before any write; an unwritable file refuses the whole batch
//     with the file named, and per-file results are returned and checked.
//
// Deliberate divergences from the Phonograph Plus shape:
//   - Update is an upsert here, not an existing-field-only edit:
//     Phonograph's UpdateExecutor returns NoSuchKey when the field is
//     absent, but Tagger's native setField creates the field, and Forge
//     must let a user fill a field that is currently empty. NoSuchKey
//     therefore applies only to Delete / ImageDelete of an absent value.
//   - ReplayGain keys are supported actions here (Phonograph Plus has
//     none — track 6, P13). The native layer already writes them as
//     TXXX frames; the model adds the same validate-then-execute
//     discipline to them instead of leaving them on the old whole-map
//     write path.
//   - No MediaStore rescan lives here (P4). The Forge tab already
//     re-reads the saved file and bumps the library after save; this
//     module owns only the validate-execute-verify write itself.
//
// This module touches no GGUF path and names no model-store location.

import 'dart:convert';

import 'tag_io.dart';
import 'tag_model.dart';
import 'tag_write_status.dart';

/// The four staged edit actions. One action per field key; [ForgeEditAction.merge]
/// collapses a list to at most one action per key, later edits overriding
/// earlier ones.
sealed class ForgeEditAction {
  const ForgeEditAction();

  /// Sort/merge key: the field key for text actions, `ARTWORK` for both
  /// image actions.
  String get sortKey;

  /// Sort by key and drop all but the last action per key.
  static List<ForgeEditAction> merge(List<ForgeEditAction> actions) {
    final byKey = <String, ForgeEditAction>{};
    for (final action in actions) {
      byKey[action.sortKey] = action;
    }
    final merged = byKey.values.toList()
      ..sort((a, b) => a.sortKey.compareTo(b.sortKey));
    return merged;
  }
}

/// Set [key] to [value]. Upsert: creates the field when it is absent.
class ForgeUpdate extends ForgeEditAction {
  final String key;
  final String value;
  const ForgeUpdate(this.key, this.value);

  @override
  String get sortKey => key;

  @override
  bool operator ==(Object other) =>
      other is ForgeUpdate && other.key == key && other.value == value;

  @override
  int get hashCode => Object.hash(key, value);
}

/// Remove [key] from the file. Requires the field to exist.
class ForgeDelete extends ForgeEditAction {
  final String key;
  const ForgeDelete(this.key);

  @override
  String get sortKey => key;

  @override
  bool operator ==(Object other) => other is ForgeDelete && other.key == key;

  @override
  int get hashCode => key.hashCode;
}

/// Remove all embedded artwork. Requires artwork to be present.
class ForgeImageDelete extends ForgeEditAction {
  const ForgeImageDelete();

  @override
  String get sortKey => 'ARTWORK';

  @override
  bool operator ==(Object other) => other is ForgeImageDelete;

  @override
  int get hashCode => 'ARTWORK'.hashCode;
}

/// Replace the embedded artwork with [base64] (JPEG or PNG bytes,
/// base64-encoded, matching TagIO's ARTWORK_BASE64 convention).
class ForgeImageReplace extends ForgeEditAction {
  final String base64;
  const ForgeImageReplace(this.base64);

  @override
  String get sortKey => 'ARTWORK';

  @override
  bool operator ==(Object other) =>
      other is ForgeImageReplace && other.base64 == base64;

  @override
  int get hashCode => base64.hashCode;
}

/// Per-action validation outcome, mirroring Phonograph Plus' ValidResult
/// vocabulary with Tagger's additions ([invalidImage], [unknownKey]).
enum ForgeValidation {
  valid,
  noChange,
  noSuchKey,
  alreadyExisted,
  readOnly,
  invalidImage,
  unknownKey,
}

/// The validation verdict for one action, with a human-readable reason.
class ForgeActionCheck {
  final ForgeEditAction action;
  final ForgeValidation validation;
  final String reason;

  const ForgeActionCheck({
    required this.action,
    required this.validation,
    required this.reason,
  });

  /// True only when the action may execute.
  bool get actionable => validation == ForgeValidation.valid;

  /// True when the action is a harmless no-op (already in the wanted state).
  bool get isNoOp =>
      validation == ForgeValidation.noChange ||
      validation == ForgeValidation.alreadyExisted;
}

/// Outcome of writing one file. [ok] is true only for [applied] and
/// [skippedNoChange]; every other outcome must be surfaced to the user —
/// never reported as a success.
enum ForgeEditOutcome {
  applied,
  skippedNoChange,
  refused,
  failed,
  appliedWithMismatch,
}

/// Per-file result of a staged-edit write. Callers must check [ok] (and,
/// for [appliedWithMismatch], [mismatches]) before reporting success.
class ForgeFileEditResult {
  final String path;
  final ForgeEditOutcome outcome;
  final List<ForgeEditAction> applied;
  final List<ForgeEditAction> skipped;
  final List<ForgeActionCheck> refused;
  final List<String> mismatches;
  final String detail;

  const ForgeFileEditResult({
    required this.path,
    required this.outcome,
    this.applied = const [],
    this.skipped = const [],
    this.refused = const [],
    this.mismatches = const [],
    this.detail = '',
  });

  /// True only when the file ends in the wanted state with nothing left
  /// unresolved: written ([applied]) or already there ([skippedNoChange]).
  bool get ok =>
      outcome == ForgeEditOutcome.applied ||
      outcome == ForgeEditOutcome.skippedNoChange;

  /// True when a commit happened (even if the read-back mismatched).
  bool get committed =>
      outcome == ForgeEditOutcome.applied ||
      outcome == ForgeEditOutcome.appliedWithMismatch;
}

/// Result of a multi-file batch write. The batch is gated on ALL files
/// before any write; [unwritable] names every file that refused the gate.
/// Partial failure is explicit: [files] carries one result per file and
/// [ok] is false unless every file is [ForgeFileEditResult.ok].
class ForgeBatchEditResult {
  final List<ForgeFileEditResult> files;
  final List<String> unwritable;

  const ForgeBatchEditResult({this.files = const [], this.unwritable = const []});

  bool get ok =>
      unwritable.isEmpty && files.every((f) => f.ok);

  List<ForgeFileEditResult> get failedFiles =>
      files.where((f) => !f.ok).toList();
}

/// One line of a diff preview: what a staged edit will change.
enum ForgeDiffKind { updated, deleted, imageReplaced, imageDeleted }

class ForgeDiffEntry {
  final String key;
  final String oldValue;
  final String newValue;
  final ForgeDiffKind kind;

  const ForgeDiffEntry({
    required this.key,
    required this.oldValue,
    required this.newValue,
    required this.kind,
  });
}

typedef ForgeTagReader = Future<Map<String, String>> Function(String path);
typedef ForgeTagWriter = Future<bool> Function(String path, Map<String, String> metadata);

/// Validate-then-execute executor for staged Forge edits, over Tagger's
/// native id3 channel. Exactly one [TagIO.write] (one native commit) per
/// file, after all actions validate; the write is followed by a re-read
/// and read-back verification.
class ForgeEditExecutor {
  static const Set<String> replayGainKeys = {
    'REPLAYGAIN_TRACK_GAIN',
    'REPLAYGAIN_TRACK_PEAK',
    'REPLAYGAIN_ALBUM_GAIN',
    'REPLAYGAIN_ALBUM_PEAK',
  };

  /// Every key a staged action may address, by name — never by ordinal.
  static final Set<String> supportedKeys = {
    ...TagIO.editableKeys,
    ...replayGainKeys,
  };

  static const Set<String> _numericKeys = {
    'TRACK',
    'TRACK_TOTAL',
    'DISC_NO',
    'DISC_TOTAL',
  };

  /// TagIO's comparison normalisation, mirrored so NoChange detection
  /// agrees with the read-back check: numeric fields compare as ints,
  /// YEAR compares through TagModel's Poweramp 2-digit-year rule
  /// ('99' is 1999, '05' is 2005), so a 2-digit year and its 4-digit
  /// expansion stage no edit. A YEAR value the rule cannot parse
  /// ('unknown', '') still falls back to its first four characters,
  /// matching TagIO.verify. Everything else compares trimmed.
  static String normalizedForCompare(String key, String value) {
    final v = value.trim();
    if (_numericKeys.contains(key)) {
      final n = int.tryParse(v.split('/').first.trim());
      return n == null ? v : n.toString();
    }
    if (key == 'YEAR') {
      final year = TagModel.normalizeYearString(v);
      if (year != null) return year.toString();
      return v.length >= 4 ? v.substring(0, 4) : v;
    }
    return v;
  }

  static bool _isJpegOrPng(List<int> bytes) {
    if (bytes.length >= 3 && bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) {
      return true;
    }
    return bytes.length >= 4 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47;
  }

  /// Validate one action against the tags currently in the file.
  /// [writable] is false when the file cannot be written at all.
  static ForgeActionCheck validateOne(
    ForgeEditAction action,
    Map<String, String> current, {
    required bool writable,
  }) {
    if (!writable) {
      return ForgeActionCheck(
        action: action,
        validation: ForgeValidation.readOnly,
        reason: 'file is not writable',
      );
    }
    switch (action) {
      case ForgeUpdate(key: final key, value: final value):
        if (!supportedKeys.contains(key)) {
          return ForgeActionCheck(
            action: action,
            validation: ForgeValidation.unknownKey,
            reason: 'unknown field key $key',
          );
        }
        final currentValue = (current[key] ?? '').trim();
        if (normalizedForCompare(key, value) ==
            normalizedForCompare(key, currentValue)) {
          return ForgeActionCheck(
            action: action,
            validation: ForgeValidation.noChange,
            reason: '$key is already "$currentValue"',
          );
        }
        return ForgeActionCheck(
          action: action,
          validation: ForgeValidation.valid,
          reason: '',
        );
      case ForgeDelete(key: final key):
        if (!supportedKeys.contains(key)) {
          return ForgeActionCheck(
            action: action,
            validation: ForgeValidation.unknownKey,
            reason: 'unknown field key $key',
          );
        }
        if ((current[key] ?? '').trim().isEmpty) {
          return ForgeActionCheck(
            action: action,
            validation: ForgeValidation.noSuchKey,
            reason: '$key is not present in the file',
          );
        }
        return ForgeActionCheck(
          action: action,
          validation: ForgeValidation.valid,
          reason: '',
        );
      case ForgeImageDelete():
        if ((current['ARTWORK_BASE64'] ?? '').trim().isEmpty) {
          return ForgeActionCheck(
            action: action,
            validation: ForgeValidation.noSuchKey,
            reason: 'no artwork is present in the file',
          );
        }
        return ForgeActionCheck(
          action: action,
          validation: ForgeValidation.valid,
          reason: '',
        );
      case ForgeImageReplace(base64: final base64):
        List<int> bytes;
        try {
          bytes = base64Decode(base64);
        } catch (_) {
          return ForgeActionCheck(
            action: action,
            validation: ForgeValidation.invalidImage,
            reason: 'artwork is not valid base64',
          );
        }
        if (bytes.isEmpty) {
          return ForgeActionCheck(
            action: action,
            validation: ForgeValidation.invalidImage,
            reason: 'artwork is empty',
          );
        }
        if (!_isJpegOrPng(bytes)) {
          return ForgeActionCheck(
            action: action,
            validation: ForgeValidation.invalidImage,
            reason: 'artwork is neither JPEG nor PNG',
          );
        }
        final currentArt = (current['ARTWORK_BASE64'] ?? '').trim();
        if (currentArt.isNotEmpty && currentArt == base64.trim()) {
          return ForgeActionCheck(
            action: action,
            validation: ForgeValidation.alreadyExisted,
            reason: 'identical artwork is already embedded',
          );
        }
        return ForgeActionCheck(
          action: action,
          validation: ForgeValidation.valid,
          reason: '',
        );
    }
  }

  /// Validate every action against [current] tags.
  static List<ForgeActionCheck> validate(
    List<ForgeEditAction> actions,
    Map<String, String> current, {
    required bool writable,
  }) =>
      actions
          .map((a) => validateOne(a, current, writable: writable))
          .toList();

  /// Build the delta metadata map for one native write: only the keys the
  /// actionable actions touch. Deletes are sent as empty values — the
  /// native layer deletes the field on an empty value (AGENTS.md tagging
  /// law) — and artwork is sent as ARTWORK_BASE64.
  static Map<String, String> deltaFor(List<ForgeEditAction> actionable) {
    final delta = <String, String>{};
    for (final action in actionable) {
      switch (action) {
        case ForgeUpdate(key: final key, value: final value):
          delta[key] = value;
        case ForgeDelete(key: final key):
          delta[key] = '';
        case ForgeImageDelete():
          delta['ARTWORK_BASE64'] = '';
        case ForgeImageReplace(base64: final base64):
          delta['ARTWORK_BASE64'] = base64;
      }
    }
    return delta;
  }

  /// The tag map a successful write should produce, for read-back
  /// verification: [current] with the actionable actions applied.
  static Map<String, String> expectedAfter(
    Map<String, String> current,
    List<ForgeEditAction> actionable,
  ) {
    final expected = Map<String, String>.of(current);
    for (final action in actionable) {
      switch (action) {
        case ForgeUpdate(key: final key, value: final value):
          expected[key] = value;
        case ForgeDelete(key: final key):
          expected.remove(key);
        case ForgeImageDelete():
          expected.remove('ARTWORK_BASE64');
        case ForgeImageReplace(base64: final base64):
          expected['ARTWORK_BASE64'] = base64;
      }
    }
    return expected;
  }

  /// Verify a re-read against the expected post-write map. TagIO.verify
  /// covers the editable text keys and the artwork-present check; deletes,
  /// artwork removal, and the ReplayGain keys are checked explicitly
  /// because TagIO.verify only inspects keys present in the wanted map.
  static List<String> verifyApplied(
    Map<String, String> expected,
    Map<String, String> back,
    List<ForgeEditAction> actionable,
  ) {
    final mismatches = TagIO.verify(expected, back);
    for (final action in actionable) {
      switch (action) {
        case ForgeDelete(key: final key):
          if ((back[key] ?? '').trim().isNotEmpty) mismatches.add(key);
        case ForgeImageDelete():
          if ((back['ARTWORK_BASE64'] ?? '').trim().isNotEmpty) {
            mismatches.add('ARTWORK');
          }
        case ForgeUpdate(key: final key, value: final value):
          if (replayGainKeys.contains(key) &&
              normalizedForCompare(key, value) !=
                  normalizedForCompare(key, back[key] ?? '')) {
            mismatches.add(key);
          }
        case ForgeImageReplace():
          break;
      }
    }
    return mismatches.toSet().toList();
  }

  /// Validate, execute, and verify one file's staged edits. Exactly one
  /// write (one native commit) when at least one action is actionable;
  /// no write at all when every action is a no-op. [read] defaults to
  /// [TagIO.read] and [write] to [TagIO.write]; tests inject fakes.
  static Future<ForgeFileEditResult> applyToFile(
    String path,
    List<ForgeEditAction> actions, {
    ForgeTagReader? read,
    ForgeTagWriter? write,
  }) async {
    final reader = read ?? TagIO.read;
    final merged = ForgeEditAction.merge(actions);
    if (merged.isEmpty) {
      return ForgeFileEditResult(
        path: path,
        outcome: ForgeEditOutcome.skippedNoChange,
        detail: 'no staged actions',
      );
    }
    if (!TagIO.canWrite(path)) {
      final refused = merged
          .map((a) => ForgeActionCheck(
                action: a,
                validation: ForgeValidation.readOnly,
                reason: 'file type cannot hold tags here',
              ))
          .toList();
      return ForgeFileEditResult(
        path: path,
        outcome: ForgeEditOutcome.refused,
        refused: refused,
        detail: 'file type cannot hold tags here',
      );
    }
    final current = await reader(path);
    final checks = validate(merged, current, writable: true);
    final actionable =
        checks.where((c) => c.actionable).map((c) => c.action).toList();
    final skipped =
        checks.where((c) => c.isNoOp).map((c) => c.action).toList();
    final refused = checks.where((c) => !c.actionable && !c.isNoOp).toList();
    if (actionable.isEmpty) {
      if (refused.isEmpty) {
        return ForgeFileEditResult(
          path: path,
          outcome: ForgeEditOutcome.skippedNoChange,
          skipped: skipped,
          detail: 'every staged action was already in effect',
        );
      }
      return ForgeFileEditResult(
        path: path,
        outcome: ForgeEditOutcome.refused,
        skipped: skipped,
        refused: refused,
        detail: refused.map((c) => c.reason).join('; '),
      );
    }
    final delta = deltaFor(actionable);
    // The default write keeps the Poweramp (C10) status granularity:
    // TagIO.write collapses every non-success to false, which would
    // misreport a partial native commit ("nothing was saved") when some
    // fields did commit. A partial write therefore proceeds to the
    // re-read below — the read-back check identifies exactly which
    // fields failed, and the result reports appliedWithMismatch. Only
    // notWriteable / refused / channelError fail here, with the status
    // detail instead of a generic message. An injected bool writer
    // (tests) keeps the old fail-on-false shape.
    if (write == null) {
      final statusResult = await TagIO.writeWithStatus(path, delta);
      if (!statusResult.isSuccess &&
          statusResult.status != TagWriteStatus.partial) {
        return ForgeFileEditResult(
          path: path,
          outcome: ForgeEditOutcome.failed,
          skipped: skipped,
          refused: refused,
          detail: statusResult.detail.isEmpty
              ? 'native tag write ${statusResult.status.name}'
              : statusResult.detail,
        );
      }
    } else {
      // Injected writer (tests): bool seam, fail on false.
      final wrote = await write(path, delta);
      if (!wrote) {
        return ForgeFileEditResult(
          path: path,
          outcome: ForgeEditOutcome.failed,
          skipped: skipped,
          refused: refused,
          detail: 'native tag write refused the file',
        );
      }
    }
    final expected = expectedAfter(current, actionable);
    final back = await reader(path);
    final mismatches = verifyApplied(expected, back, actionable);
    if (mismatches.isNotEmpty) {
      return ForgeFileEditResult(
        path: path,
        outcome: ForgeEditOutcome.appliedWithMismatch,
        applied: actionable,
        skipped: skipped,
        refused: refused,
        mismatches: mismatches,
        detail: 'read-back differs on ${mismatches.join(', ')}',
      );
    }
    return ForgeFileEditResult(
      path: path,
      outcome: ForgeEditOutcome.applied,
      applied: actionable,
      skipped: skipped,
      refused: refused,
    );
  }

  /// Batch display semantic (P10): a field shows its value only when ALL
  /// selected files agree, otherwise blank.
  static Map<String, String> collapseDisplay(
    List<Map<String, String>> perFile,
    Iterable<String> keys,
  ) {
    final out = <String, String>{};
    for (final key in keys) {
      final values = perFile.map((tags) => (tags[key] ?? '').trim()).toSet();
      out[key] = values.length == 1 ? values.single : '';
    }
    return out;
  }

  /// Apply the same staged actions to every file. The batch is gated on
  /// ALL files before any write (never first-file-only): an unwritable
  /// file refuses the whole batch with the file named. Per-file results
  /// are returned and must be checked — a failed file does not roll back
  /// files already written.
  static Future<ForgeBatchEditResult> applyBatch(
    List<String> paths,
    List<ForgeEditAction> actions, {
    ForgeTagReader? read,
    ForgeTagWriter? write,
  }) async {
    final unwritable = paths.where((p) => !TagIO.canWrite(p)).toList();
    if (unwritable.isNotEmpty) {
      return ForgeBatchEditResult(unwritable: unwritable);
    }
    final results = <ForgeFileEditResult>[];
    for (final path in paths) {
      results.add(await applyToFile(path, actions, read: read, write: write));
    }
    return ForgeBatchEditResult(files: results);
  }
}

/// Staged edits for one mounted Forge file: derive typed actions from the
/// form versus the snapshot taken at mount, and render the old → new diff
/// for the confirm-to-save dialog. Nothing writes until the caller runs
/// the actions through [ForgeEditExecutor].
class ForgeStagedEdits {
  /// Derive actions from [form] (current field values, ARTWORK_BASE64
  /// included) versus [original] (tags as read at mount).
  static List<ForgeEditAction> buildActions({
    required Map<String, String> original,
    required Map<String, String> form,
  }) {
    final actions = <ForgeEditAction>[];
    for (final entry in form.entries) {
      final key = entry.key;
      if (key == 'ARTWORK_BASE64') continue;
      final oldValue = (original[key] ?? '').trim();
      final newValue = entry.value.trim();
      if (ForgeEditExecutor.normalizedForCompare(key, newValue) ==
          ForgeEditExecutor.normalizedForCompare(key, oldValue)) {
        continue;
      }
      if (newValue.isEmpty) {
        if (oldValue.isNotEmpty) actions.add(ForgeDelete(key));
      } else {
        actions.add(ForgeUpdate(key, entry.value));
      }
    }
    final oldArt = (original['ARTWORK_BASE64'] ?? '').trim();
    final newArt = (form['ARTWORK_BASE64'] ?? '').trim();
    if (oldArt != newArt) {
      if (newArt.isEmpty) {
        actions.add(const ForgeImageDelete());
      } else {
        actions.add(ForgeImageReplace(form['ARTWORK_BASE64']!));
      }
    }
    return ForgeEditAction.merge(actions);
  }

  /// Old → new diff lines for [actions] against the [original] snapshot.
  static List<ForgeDiffEntry> diffPreview({
    required Map<String, String> original,
    required List<ForgeEditAction> actions,
  }) {
    final diff = <ForgeDiffEntry>[];
    for (final action in actions) {
      switch (action) {
        case ForgeUpdate(key: final key, value: final value):
          diff.add(ForgeDiffEntry(
            key: key,
            oldValue: (original[key] ?? '').trim(),
            newValue: value.trim(),
            kind: ForgeDiffKind.updated,
          ));
        case ForgeDelete(key: final key):
          diff.add(ForgeDiffEntry(
            key: key,
            oldValue: (original[key] ?? '').trim(),
            newValue: '',
            kind: ForgeDiffKind.deleted,
          ));
        case ForgeImageDelete():
          diff.add(const ForgeDiffEntry(
            key: 'ARTWORK',
            oldValue: '[embedded]',
            newValue: '',
            kind: ForgeDiffKind.imageDeleted,
          ));
        case ForgeImageReplace():
          diff.add(ForgeDiffEntry(
            key: 'ARTWORK',
            oldValue: (original['ARTWORK_BASE64'] ?? '').isEmpty
                ? '[none]'
                : '[embedded]',
            newValue: '[new image]',
            kind: ForgeDiffKind.imageReplaced,
          ));
      }
    }
    diff.sort((a, b) => a.key.compareTo(b.key));
    return diff;
  }

  /// One compact line per diff entry for the confirm dialog.
  static String renderDiff(List<ForgeDiffEntry> diff) {
    final lines = <String>[];
    for (final entry in diff) {
      switch (entry.kind) {
        case ForgeDiffKind.updated:
          lines.add('${entry.key}: "${entry.oldValue}" → "${entry.newValue}"');
        case ForgeDiffKind.deleted:
          lines.add('${entry.key}: "${entry.oldValue}" → [removed]');
        case ForgeDiffKind.imageReplaced:
          lines.add('ARTWORK: ${entry.oldValue} → [new image]');
        case ForgeDiffKind.imageDeleted:
          lines.add('ARTWORK: [embedded] → [removed]');
      }
    }
    return lines.join('\n');
  }
}
