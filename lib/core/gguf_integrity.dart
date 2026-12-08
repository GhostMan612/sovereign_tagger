// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================
//
// GGUF integrity, validation, and quantization policy for Sovereign Tagger.
//
// Attribution (MIT, ggml-org/llama.cpp — REA pass 2, track 10):
//   llama.cpp, Copyright (c) 2023-2026 The ggml authors, MIT License.
//   Pinned source: release b13047, commit 8b8662c3707c3707c
//   (commit re-verified live 2026-12-07; LICENSE re-read via gh api).
//   The MIT notice is kept in LICENSES.md §4. No llama.cpp code is vendored
//   here: the validation checklist below re-implements the checks of
//   ggml/src/gguf.cpp (gguf_init_from_reader, gguf_init_from_file) in Dart,
//   the per-tensor manifest check follows the shape of
//   examples/gguf-hash (llama-gguf-hash --check <manifest>), and the
//   quantization defaults follow include/llama.h (LLAMA_FTYPE_*) and
//   ggml/include/ggml.h (enum ggml_type).
//
// What this module is NOT:
//   - It is not a GGUF loader and not an engine swap. Tagger has no GGUF
//     inference engine yet; when one lands it must call the real
//     gguf_init_from_file through JNI and surface its error strings.
//   - It builds no downloader. llama.cpp has none (track 10, F13); the
//     download layer is Tagger-side and lives in the model classes.
//   - It adds no KleidiAI. Its license was not verified in REA pass 2;
//     confirm at integration time, never inside this module.
//   - It does not trust the file. GGUF carries no signature or hash
//     (track 10, P3): a well-formed header with bit-flipped weights parses
//     cleanly. Trust comes from the download layer (SHA-256 manifest),
//     never from the file itself.
//
// Store location (shared GGUF store spec, ~/workspace/shared-gguf-store/SPEC.md):
//   the canonical shared store is Documents/.Sovereign_GGUFs —
//   /storage/emulated/0/Documents/.Sovereign_GGUFs — reached via SAF (D2/D3).
//   The storage-root location was reversed by Glenn on 6 Dec 2026 and must
//   never be re-proposed. This module names no store path: it validates
//   whatever file (or fd-backed path, D5) the caller resolved. Its
//   GgufHeader.parse is the header walk the spec's scanner (§5) requires,
//   and verifyWholeFile / verifyTensorManifest are the D4 rule (SHA-256
//   verification before first load, always). The D6 downloader rules
//   (shared folder only, 2x free-space gate) and the D7 models.json index
//   belong to the future GGUF downloader/loader and are NOT built here.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import 'model_digest.dart';

/// Fail-closed refusal: a GGUF file that fails any integrity or validation
/// check is refused with a named reason. Callers must never silently accept
/// the file, fall back to an unverified copy, or load it anyway.
class GgufIntegrityException implements Exception {
  final String message;
  const GgufIntegrityException(this.message);

  @override
  String toString() => 'GgufIntegrityException: $message';
}

/// One admitted ggml tensor type: its on-disk number, name, bytes per
/// quantization block, and weights per block.
///
/// Sizes are cross-checked against the bits-per-weight table in REA pass 2
/// track 10 (F7): bpw = 8 * typeSize / blockSize. Types whose block size
/// could not be verified against that table (MXFP4-adjacent NVFP4, Q1_0,
/// Q2_0) are deliberately NOT in this table: a file claiming them is
/// rejected with a named reason instead of being measured with a guessed
/// size. Removed enum slots (Q4_2, Q4_3, Q4_0_4_4, Q4_0_4_8, Q4_0_8_8,
/// IQ4_NL_4_4, IQ4_NL_4_8, IQ4_NL_8_8) are likewise rejected.
class _GgmlType {
  final int code;
  final String name;
  final int typeSize;
  final int blockSize;

  const _GgmlType(this.code, this.name, this.typeSize, this.blockSize);

  double get bitsPerWeight => 8.0 * typeSize / blockSize;
}

const Map<int, _GgmlType> _ggmlTypes = <int, _GgmlType>{
  0: _GgmlType(0, 'F32', 4, 1),
  1: _GgmlType(1, 'F16', 2, 1),
  2: _GgmlType(2, 'Q4_0', 18, 32),
  3: _GgmlType(3, 'Q4_1', 20, 32),
  6: _GgmlType(6, 'Q5_0', 22, 32),
  7: _GgmlType(7, 'Q5_1', 24, 32),
  8: _GgmlType(8, 'Q8_0', 34, 32),
  9: _GgmlType(9, 'Q8_1', 36, 32),
  10: _GgmlType(10, 'Q2_K', 84, 256),
  11: _GgmlType(11, 'Q3_K', 110, 256),
  12: _GgmlType(12, 'Q4_K', 144, 256),
  13: _GgmlType(13, 'Q5_K', 176, 256),
  14: _GgmlType(14, 'Q6_K', 210, 256),
  15: _GgmlType(15, 'Q8_K', 292, 256),
  16: _GgmlType(16, 'IQ2_XXS', 66, 256),
  17: _GgmlType(17, 'IQ2_XS', 74, 256),
  18: _GgmlType(18, 'IQ3_XXS', 98, 256),
  19: _GgmlType(19, 'IQ1_S', 50, 256),
  20: _GgmlType(20, 'IQ4_NL', 18, 32),
  21: _GgmlType(21, 'IQ3_S', 110, 256),
  22: _GgmlType(22, 'IQ2_S', 82, 256),
  23: _GgmlType(23, 'IQ4_XS', 136, 256),
  24: _GgmlType(24, 'I8', 1, 1),
  25: _GgmlType(25, 'I16', 2, 1),
  26: _GgmlType(26, 'I32', 4, 1),
  27: _GgmlType(27, 'I64', 8, 1),
  28: _GgmlType(28, 'F64', 8, 1),
  29: _GgmlType(29, 'IQ1_M', 56, 256),
  30: _GgmlType(30, 'BF16', 2, 1),
  34: _GgmlType(34, 'TQ1_0', 54, 256),
  35: _GgmlType(35, 'TQ2_0', 66, 256),
  39: _GgmlType(39, 'MXFP4', 17, 32),
  43: _GgmlType(43, 'F8_E4M3', 1, 1),
};

/// One tensor entry from a GGUF header. Weights are never loaded: only the
/// name, shape, type, and byte range are recorded (cf. llama.cpp
/// gguf_init_params.no_alloc — metadata-only inspection).
class GgufTensorInfo {
  final String name;
  final List<int> dims;
  final int typeCode;
  final String typeName;
  final int offset;
  final int byteSize;

  const GgufTensorInfo({
    required this.name,
    required this.dims,
    required this.typeCode,
    required this.typeName,
    required this.offset,
    required this.byteSize,
  });

  double get bitsPerWeight {
    final type = _ggmlTypes[typeCode];
    return type?.bitsPerWeight ?? double.nan;
  }
}

/// A parsed and validated GGUF header: magic, version, KV metadata, and
/// tensor infos. A [GgufHeader] only exists when every checklist item
/// passed; anything else throws [GgufIntegrityException] during [parse].
class GgufHeader {
  final int version;
  final int tensorCount;
  final int kvCount;
  final int alignment;
  final Map<String, Object> values;
  final List<GgufTensorInfo> tensors;
  final int dataOffset;

  const GgufHeader({
    required this.version,
    required this.tensorCount,
    required this.kvCount,
    required this.alignment,
    required this.values,
    required this.tensors,
    required this.dataOffset,
  });

  /// The `general.file_type` ftype code (e.g. 15 = Q4_K_M), or null when
  /// the file does not declare one. Advisory only: it is a metadata
  /// integer, not a measurement (track 10, P11). Derive the quant from
  /// the actual tensor types when it matters.
  int? get fileType {
    final v = values['general.file_type'];
    return v is int ? v : null;
  }

  String? get architecture {
    final v = values['general.architecture'];
    return v is String ? v : null;
  }

  String? get modelName {
    final v = values['general.name'];
    return v is String ? v : null;
  }

  /// Parses and validates [file] against the llama.cpp fail-closed
  /// checklist (ggml/src/gguf.cpp, gguf_init_from_reader). Throws
  /// [GgufIntegrityException] with a named reason on the first failure.
  /// Reads the header only; tensor weights are never loaded.
  static GgufHeader parse(File file) {
    if (!file.existsSync()) {
      throw GgufIntegrityException('GGUF file does not exist: ${file.path}');
    }
    final fileLength = file.lengthSync();
    const minHeaderBytes = 24;
    if (fileLength < minHeaderBytes) {
      throw GgufIntegrityException(
        'GGUF file too small for a header ($fileLength bytes): ${file.path}',
      );
    }
    final raf = file.openSync(mode: FileMode.read);
    try {
      return _GgufParser(raf, fileLength, file.path).parse();
    } finally {
      raf.closeSync();
    }
  }
}

class _GgufParser {
  final RandomAccessFile _raf;
  final int _fileLength;
  final String _path;

  _GgufParser(this._raf, this._fileLength, this._path);

  GgufHeader parse() {
    final magic = _readBytes(4);
    if (magic.getUint8(0) != 0x47 ||
        magic.getUint8(1) != 0x47 ||
        magic.getUint8(2) != 0x55 ||
        magic.getUint8(3) != 0x46) {
      throw GgufIntegrityException('Bad GGUF magic (not "GGUF"): $_path');
    }
    final versionRaw = _readU32();
    if (versionRaw == 0) {
      throw const GgufIntegrityException('GGUF version 0 is invalid');
    }
    // Upstream endianness check (gguf_init_from_reader): a non-native-endian
    // v3 file reads with its low 16 bits zero (the comment there cites
    // 0x30000000); any version with (version & 0xFFFF) == 0 is treated as a
    // host/model endianness mismatch. Checked before the v1/>3 rejects,
    // in upstream order.
    if ((versionRaw & 0xFFFF) == 0) {
      throw GgufIntegrityException(
        'GGUF version field reads as 0x${versionRaw.toRadixString(16)}: '
        'implausibly large version, host/model endianness mismatch '
        '(llama.cpp rejects non-native-endian files)',
      );
    }
    if (versionRaw == 1) {
      throw const GgufIntegrityException('GGUF version 1 is no longer supported');
    }
    if (versionRaw > 3) {
      throw GgufIntegrityException('GGUF version $versionRaw is newer than supported v3');
    }
    final version = versionRaw;
    final tensorCount = version == 3 ? _readU64() : _readU32();
    final kvCount = version == 3 ? _readU64() : _readU32();
    if (tensorCount < 0 || tensorCount > _fileLength ~/ 24) {
      throw GgufIntegrityException(
        'GGUF tensor count $tensorCount is out of bounds for a $_fileLength-byte file',
      );
    }
    if (kvCount < 0 || kvCount > _fileLength ~/ 13) {
      throw GgufIntegrityException(
        'GGUF KV count $kvCount is out of bounds for a $_fileLength-byte file',
      );
    }

    final values = <String, Object>{};
    for (var i = 0; i < kvCount; i++) {
      final key = _readString();
      if (key.isEmpty) {
        throw const GgufIntegrityException('GGUF metadata key is empty');
      }
      if (values.containsKey(key)) {
        throw GgufIntegrityException('GGUF duplicate metadata key: "$key"');
      }
      values[key] = _readValue();
    }

    var alignment = 32;
    final alignmentValue = values['general.alignment'];
    if (alignmentValue != null) {
      if (alignmentValue is! int) {
        throw const GgufIntegrityException(
          'GGUF general.alignment must be a UINT32 value',
        );
      }
      if (alignmentValue <= 0 || (alignmentValue & (alignmentValue - 1)) != 0) {
        throw GgufIntegrityException(
          'GGUF general.alignment $alignmentValue is not a power of 2',
        );
      }
      alignment = alignmentValue;
    }

    final tensors = <GgufTensorInfo>[];
    final seenNames = <String>{};
    var runningOffset = 0;
    for (var i = 0; i < tensorCount; i++) {
      final name = _readString();
      if (name.isEmpty) {
        throw const GgufIntegrityException('GGUF tensor name is empty');
      }
      if (name.length > 64) {
        throw GgufIntegrityException(
          'GGUF tensor name longer than GGML_MAX_NAME (64): "$name"',
        );
      }
      if (!seenNames.add(name)) {
        throw GgufIntegrityException('GGUF duplicate tensor name: "$name"');
      }
      final nDims = _readU32();
      if (nDims == 0 || nDims > 4) {
        throw GgufIntegrityException(
          'GGUF tensor "$name" has n_dims $nDims (GGML_MAX_DIMS is 4; 0-dim scalars are rejected)',
        );
      }
      final dims = <int>[];
      for (var d = 0; d < nDims; d++) {
        final dim = _readU64();
        if (dim < 0) {
          throw GgufIntegrityException(
            'GGUF tensor "$name" has a dimension exceeding INT64_MAX',
          );
        }
        dims.add(dim);
      }
      final typeCode = _readU32();
      final type = _ggmlTypes[typeCode];
      if (type == null) {
        throw GgufIntegrityException(
          'GGUF tensor "$name" has unknown or unsupported ggml type $typeCode '
          '(removed slot, or a newer type whose block size is unverified in this build)',
        );
      }
      final offset = _readU64();
      if (offset < 0) {
        throw GgufIntegrityException('GGUF tensor "$name" has a negative data offset');
      }
      if (offset != runningOffset) {
        throw GgufIntegrityException(
          'GGUF tensor "$name" data offset $offset is not contiguous '
          '(expected $runningOffset)',
        );
      }
      if (dims[0] % type.blockSize != 0) {
        throw GgufIntegrityException(
          'GGUF tensor "$name": ne[0] ${dims[0]} is not a multiple of the '
          '${type.name} block size ${type.blockSize}',
        );
      }
      var elements = BigInt.one;
      for (final dim in dims) {
        elements *= BigInt.from(dim);
      }
      final byteSizeBig = elements ~/ BigInt.from(type.blockSize) * BigInt.from(type.typeSize);
      if (byteSizeBig > BigInt.from(_fileLength)) {
        throw GgufIntegrityException(
          'GGUF tensor "$name" byte size $byteSizeBig exceeds the file size $_fileLength',
        );
      }
      final byteSize = byteSizeBig.toInt();
      tensors.add(GgufTensorInfo(
        name: name,
        dims: dims,
        typeCode: typeCode,
        typeName: type.name,
        offset: offset,
        byteSize: byteSize,
      ));
      runningOffset = _pad(offset + byteSize, alignment);
    }

    final headerEnd = _raf.positionSync();
    final dataOffset = tensorCount > 0 ? _pad(headerEnd, alignment) : headerEnd;
    if (dataOffset + runningOffset > _fileLength) {
      throw GgufIntegrityException(
        'GGUF tensor data section (offset $dataOffset + $runningOffset bytes) '
        'runs past the end of a $_fileLength-byte file',
      );
    }
    return GgufHeader(
      version: version,
      tensorCount: tensorCount,
      kvCount: kvCount,
      alignment: alignment,
      values: values,
      tensors: tensors,
      dataOffset: dataOffset,
    );
  }

  ByteData _readBytes(int count) {
    final bytes = _raf.readSync(count);
    if (bytes.lengthInBytes != count) {
      throw const GgufIntegrityException('GGUF file is truncated inside the header');
    }
    return ByteData.sublistView(bytes);
  }

  int _readU32() => _readBytes(4).getUint32(0, Endian.little);

  int _readU64() => _readBytes(8).getUint64(0, Endian.little);

  String _readString() {
    final length = _readU64();
    if (length < 0 || length > _fileLength - _raf.positionSync()) {
      throw const GgufIntegrityException('GGUF string length is out of bounds');
    }
    final bytes = _raf.readSync(length);
    if (bytes.lengthInBytes != length) {
      throw const GgufIntegrityException('GGUF file is truncated inside a string');
    }
    for (final byte in bytes) {
      if (byte == 0) {
        throw const GgufIntegrityException('GGUF string contains a NUL byte');
      }
    }
    try {
      return utf8.decode(bytes);
    } on FormatException {
      throw const GgufIntegrityException('GGUF string is not valid UTF-8');
    }
  }

  Object _readValue() {
    final valueType = _readU32();
    if (valueType < 0 || valueType > 12) {
      throw GgufIntegrityException('GGUF unknown metadata value type $valueType');
    }
    return _readTypedValue(valueType);
  }

  Object _readTypedValue(int valueType) {
    switch (valueType) {
      case 0:
        return _readBytes(1).getUint8(0);
      case 1:
        return _readBytes(1).getInt8(0);
      case 2:
        return _readBytes(2).getUint16(0, Endian.little);
      case 3:
        return _readBytes(2).getInt16(0, Endian.little);
      case 4:
        return _readBytes(4).getUint32(0, Endian.little);
      case 5:
        return _readBytes(4).getInt32(0, Endian.little);
      case 6:
        return _readBytes(4).getFloat32(0, Endian.little);
      case 7:
        return _readBytes(1).getUint8(0) != 0;
      case 8:
        return _readString();
      case 9:
        final elementType = _readU32();
        if (elementType < 0 || elementType > 12 || elementType == 9) {
          throw GgufIntegrityException(
            'GGUF array has unknown or nested element type $elementType',
          );
        }
        final count = _readU64();
        if (count < 0 || count > _fileLength) {
          throw const GgufIntegrityException('GGUF array length is out of bounds');
        }
        return <Object>[
          for (var i = 0; i < count; i++) _readTypedValue(elementType),
        ];
      case 10:
        return _readU64();
      case 11:
        return _readBytes(8).getInt64(0, Endian.little);
      case 12:
        return _readBytes(8).getFloat64(0, Endian.little);
      default:
        throw GgufIntegrityException('GGUF unknown metadata value type $valueType');
    }
  }

  int _pad(int value, int alignment) {
    return (value + alignment - 1) ~/ alignment * alignment;
  }
}

/// Whole-file and per-tensor integrity for GGUF models, following the
/// llama-gguf-hash design (examples/gguf-hash/README.md): hash the tensor
/// payload, not the whole file, so metadata edits do not invalidate the
/// hash; check the whole file first, then narrow a mismatch down to the
/// specific tensor layer. Every refusal is fail-closed.
class GgufIntegrity {
  const GgufIntegrity._();

  /// Validates [file] against the llama.cpp parse-time checklist and
  /// returns its parsed header. Throws [GgufIntegrityException] on any
  /// failure. This is the pre-load gate: run it at scan time on every
  /// file in the GGUF store, before any loader touches the weights.
  static GgufHeader validate(File file) => GgufHeader.parse(file);

  /// Whole-file SHA-256 verification against the source's published hash
  /// (the floor for trusting a downloaded model). Throws
  /// [GgufIntegrityException] when the file is missing, the byte count
  /// differs, or the hash differs. A missing hash is a refusal, never an
  /// accept: callers must supply the published hash; there is no
  /// "unverified but probably fine" path.
  static Future<void> verifyWholeFile(
    File file, {
    required int bytes,
    required String sha256Hex,
  }) async {
    final expected = sha256Hex.trim().toLowerCase();
    if (expected.isEmpty || !_isHex64(expected)) {
      throw const GgufIntegrityException(
        'No published SHA-256 hash was supplied: an unverified model file '
        'is refused, never trusted',
      );
    }
    final ok = await ModelDigest.matches(file, bytes: bytes, sha256Hex: expected);
    if (!ok) {
      throw GgufIntegrityException(
        'Whole-file SHA-256 verification failed for ${file.path} '
        '(expected $bytes bytes, sha256 $expected)',
      );
    }
  }

  /// Per-tensor SHA-256 hashes of the tensor payloads only (gguf-hash
  /// style). Returns tensor name to lowercase hex digest. Metadata-only:
  /// weights are streamed in chunks, never held in memory. The returned
  /// map is the manifest a publisher (or a later check) verifies against.
  static Future<Map<String, String>> computeTensorHashes(File file) async {
    final header = validate(file);
    final hashes = <String, String>{};
    for (final tensor in header.tensors) {
      final start = header.dataOffset + tensor.offset;
      final end = start + tensor.byteSize;
      final digest = await sha256.bind(file.openRead(start, end)).first;
      hashes[tensor.name] = digest.toString();
    }
    return hashes;
  }

  /// Verifies [file] against a per-tensor manifest (tensor name to
  /// expected SHA-256 hex), the `--check <manifest>` shape from
  /// llama-gguf-hash. Throws [GgufIntegrityException] naming every
  /// mismatched, missing, and unexpected tensor. An empty manifest is a
  /// refusal: there is nothing to verify against, so the file is not
  /// trusted. A metadata-only change (e.g. renaming the model) does not
  /// fail this check, because only tensor payloads are hashed.
  static Future<void> verifyTensorManifest(
    File file,
    Map<String, String> manifest,
  ) async {
    if (manifest.isEmpty) {
      throw const GgufIntegrityException(
        'Per-tensor manifest is empty: a model file cannot be verified '
        'against no hashes',
      );
    }
    final actual = await computeTensorHashes(file);
    final mismatched = <String>[];
    final missing = <String>[];
    for (final entry in manifest.entries) {
      final got = actual[entry.key];
      if (got == null) {
        missing.add(entry.key);
      } else if (got != entry.value.trim().toLowerCase()) {
        mismatched.add(entry.key);
      }
    }
    final unexpected = actual.keys.where((k) => !manifest.containsKey(k)).toList();
    if (mismatched.isEmpty && missing.isEmpty && unexpected.isEmpty) return;
    final reasons = <String>[];
    if (mismatched.isNotEmpty) reasons.add('hash mismatch: ${mismatched.join(', ')}');
    if (missing.isNotEmpty) reasons.add('missing from file: ${missing.join(', ')}');
    if (unexpected.isNotEmpty) reasons.add('unexpected tensors: ${unexpected.join(', ')}');
    throw GgufIntegrityException(
      'Per-tensor manifest verification failed for ${file.path} (${reasons.join('; ')})',
    );
  }

  /// Validates a split-file model set as one atomic unit (llama.cpp
  /// llama_model_load_from_splits rule, track 10 F20): every shard must
  /// match `*-NNNNN-of-NNNNN.gguf`, indices must run 1..N contiguously
  /// with no duplicates and no missing shard, and every shard must pass
  /// the header checklist. One missing shard means the whole model is
  /// unloadable; it must not leave a half-usable entry in the picker.
  static List<GgufHeader> validateSplitSet(List<File> files) {
    if (files.isEmpty) {
      throw const GgufIntegrityException('Split-file model set is empty');
    }
    final pattern = RegExp(r'^(.+)-(\d{5})-of-(\d{5})\.gguf$');
    String? base;
    final indices = <int>[];
    var total = 0;
    for (final file in files) {
      final name = file.uri.pathSegments.last;
      final match = pattern.firstMatch(name);
      if (match == null) {
        throw GgufIntegrityException(
          'Split shard "$name" does not match *-NNNNN-of-NNNNN.gguf',
        );
      }
      final thisBase = match.group(1)!;
      if (base == null) {
        base = thisBase;
      } else if (base != thisBase) {
        throw GgufIntegrityException(
          'Split shards mix model bases "$base" and "$thisBase"',
        );
      }
      final index = int.parse(match.group(2)!);
      final count = int.parse(match.group(3)!);
      if (total == 0) {
        total = count;
      } else if (total != count) {
        throw GgufIntegrityException(
          'Split shards disagree on the total shard count ($total vs $count)',
        );
      }
      indices.add(index);
    }
    if (total != files.length) {
      throw GgufIntegrityException(
        'Split-file model set is incomplete: ${files.length} shard(s) present, $total expected',
      );
    }
    indices.sort();
    for (var i = 0; i < indices.length; i++) {
      if (indices[i] != i + 1) {
        throw GgufIntegrityException(
          'Split-file model set is not contiguous: shard ${i + 1} is missing',
        );
      }
    }
    return [for (final file in files) validate(file)];
  }

  static bool _isHex64(String value) {
    if (value.length != 64) return false;
    for (var i = 0; i < value.length; i++) {
      final c = value.codeUnitAt(i);
      final isDigit = c >= 0x30 && c <= 0x39;
      final isLowerHex = c >= 0x61 && c <= 0x66;
      if (!isDigit && !isLowerHex) return false;
    }
    return true;
  }
}

/// Quantization policy for GGUF models on the Moto G 2025 (Dimensity 6300:
/// 2x Cortex-A76 @ 2.4 GHz + 6x Cortex-A55 @ 2.0 GHz, ARMv8.2-A, no
/// i8mm/SME/SVE — NEON dotprod is the ceiling for CPU kernels).
///
/// Source: llama.cpp include/llama.h (LLAMA_FTYPE_*) and the bits-per-weight
/// table in REA pass 2 track 10 (F7). Recommendations are ftype-level, not
/// type-level: the ftype encodes the mixed-precision policy (sensitive
/// tensors stay at Q6_K/Q8_0) that keeps quality. Never quantize uniformly.
class GgufQuantization {
  const GgufQuantization._();

  /// LLAMA_FTYPE_MOSTLY_Q4_K_M (include/llama.h). The default ship target
  /// for 0.5-3B models on the Moto G: best quality per byte in that size
  /// class. The widely quoted "Q4_K_M is ~4.85 bpw" is the mixed-ftype
  /// average (some tensors stay at Q6_K/Q8_0), not the pure Q4_K type
  /// (4.50 bpw): size estimates must use the ftype average.
  static const int defaultFileType = 15;

  static const String defaultFileTypeName = 'Q4_K_M';

  /// Mixed-ftype average bits per weight for the recommended ftype.
  static const double defaultMixedBitsPerWeight = 4.85;

  /// Tight-RAM / larger-model fallback: IQ4_XS (4.25 bpw).
  static const int tightRamFileType = 30;

  static const String tightRamFileTypeName = 'IQ4_XS';

  /// Quality-first fallback for small (<=1B) models: Q6_K.
  static const int qualityFirstFileType = 18;

  static const String qualityFirstFileTypeName = 'Q6_K';

  /// Pure-type bits per weight for one ggml tensor type, or null when the
  /// type is not admitted by the validator. Compare ftypes with
  /// [defaultMixedBitsPerWeight], never with this number.
  static double? bitsPerWeightForType(int ggmlTypeCode) {
    return _ggmlTypes[ggmlTypeCode]?.bitsPerWeight;
  }

  /// Human-readable recommendation for the model picker. Kept as data, not
  /// UI: the picker renders it.
  static const String motoGRecommendation =
      'Default ship: Q4_K_M (0.5-3B models). Tight RAM / larger model: IQ4_XS. '
      'Quality-first small model (<=1B): Q6_K or Q8_0. Avoid below ~2 bpw '
      '(IQ1/IQ2/TQ) without an imatrix, and avoid F16/BF16 weights '
      '(2x RAM, no speed benefit on CPU). Ship pre-quantized models: '
      'quantizing on the phone needs a second full copy on disk plus a '
      'full read/write pass, and the llama.cpp quantizer default target is '
      'Q8_0, not Q4_K_M — the ftype must be chosen explicitly.';
}

/// API contract for the future GGUF inference integration (GhostBrain).
///
/// The n_ctx trap (llama.cpp src/llama-context.cpp, llama_context_default_params):
/// llama.cpp defaults n_ctx to 512 with no error and no warning. Any
/// integration that forgets to set n_ctx truncates sessions silently.
/// Tagger has no inference engine yet, so there is no current default to
/// change — this contract exists so the first engine integration cannot
/// inherit the trap: n_ctx MUST be set explicitly on every context, and
/// the value must come from the model's trained context
/// (llm.context_length), never from a library default.
///
/// Companion traps recorded here, same source:
/// - check_tensors defaults to false: corrupt weights load fine and fail
///   only as garbage output. Verify after download (GgufIntegrity), never
///   rely on load-time checks.
/// - KV cache defaults to F16 and is large: at 8k context it can rival the
///   weights in RAM. Quantize KV (q8_0/q4_0) deliberately; K-shift is
///   unavailable for models with per-layer RoPE dims.
/// - The Android example caps n_ctx at the model's trained size with a
///   warning and shifts (drops the oldest half after the system prompt)
///   on overflow instead of crashing.
class GgufContextContract {
  const GgufContextContract._();

  /// llama.cpp's silent default. Never rely on it; always set n_ctx.
  static const int llamaDefaultNCtx = 512;

  /// Recommended explicit n_ctx range for GhostBrain on the Moto G.
  static const int recommendedNCtxMin = 4096;
  static const int recommendedNCtxMax = 8192;

  /// llama.cpp's check_tensors default: row-level weight validation is
  /// OFF unless requested. Tagger verifies after download instead.
  static const bool llamaCheckTensorsDefault = false;

  /// KV cache type defaults (llama_context_default_params): F16 for both
  /// K and V. Deliberate choice required; see the class doc.
  static const String llamaDefaultKvType = 'F16';
}
