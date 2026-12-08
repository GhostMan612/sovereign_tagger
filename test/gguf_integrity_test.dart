// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/embedding_model.dart';
import 'package:sovereign_tagger/core/gguf_integrity.dart';

List<int> _u32(int value) {
  final bytes = ByteData(4)..setUint32(0, value, Endian.little);
  return bytes.buffer.asUint8List();
}

List<int> _u64(int value) {
  final bytes = ByteData(8)..setUint64(0, value, Endian.little);
  return bytes.buffer.asUint8List();
}

List<int> _str(String value) {
  final bytes = utf8.encode(value);
  return [..._u64(bytes.length), ...bytes];
}

List<int> _kvU32(String key, int value) => [..._str(key), ..._u32(4), ..._u32(value)];

List<int> _kvString(String key, String value) => [..._str(key), ..._u32(8), ..._str(value)];

int _pad(int value, int alignment) => (value + alignment - 1) ~/ alignment * alignment;

class _TensorSpec {
  final String name;
  final List<int> dims;
  final int type;
  final List<int> data;
  final int? offsetOverride;

  const _TensorSpec({
    required this.name,
    required this.dims,
    required this.type,
    required this.data,
    this.offsetOverride,
  });
}

Uint8List _buildGguf({
  List<int>? magic,
  List<int>? versionBytes,
  List<List<int>> kv = const [],
  List<_TensorSpec> tensors = const [],
  int alignment = 32,
}) {
  final out = BytesBuilder();
  out.add(magic ?? [0x47, 0x47, 0x55, 0x46]);
  out.add(versionBytes ?? _u32(3));
  out.add(_u64(tensors.length));
  out.add(_u64(kv.length));
  for (final entry in kv) {
    out.add(entry);
  }
  var running = 0;
  for (final tensor in tensors) {
    out.add(_str(tensor.name));
    out.add(_u32(tensor.dims.length));
    for (final dim in tensor.dims) {
      out.add(_u64(dim));
    }
    out.add(_u32(tensor.type));
    out.add(_u64(tensor.offsetOverride ?? running));
    running += _pad(tensor.data.length, alignment);
  }
  final header = out.toBytes();
  final dataStart = _pad(header.length, alignment);
  final body = BytesBuilder();
  body.add(header);
  body.add(List<int>.filled(dataStart - header.length, 0));
  var cursor = 0;
  for (final tensor in tensors) {
    body.add(tensor.data);
    cursor += _pad(tensor.data.length, alignment);
    body.add(List<int>.filled(cursor - (body.length - dataStart), 0));
  }
  return body.toBytes();
}

List<int> _q80Payload([int seed = 11]) {
  return List<int>.generate(2176, (i) => (i * 37 + seed) % 256);
}

Uint8List _validGguf({String modelName = 'test-model', List<_TensorSpec>? tensors}) {
  return _buildGguf(
    kv: [
      _kvString('general.architecture', 'llama'),
      _kvU32('general.file_type', 15),
      _kvString('general.name', modelName),
      _kvU32('general.alignment', 32),
    ],
    tensors: tensors ??
        [
          _TensorSpec(
            name: 'blk.0.attn_q.weight',
            dims: [256, 8],
            type: 8,
            data: _q80Payload(),
          ),
        ],
  );
}

Future<File> _writeTemp(Directory dir, String name, List<int> bytes) async {
  final file = File('${dir.path}/$name');
  await file.writeAsBytes(bytes, flush: true);
  return file;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('GGUF header validation (llama.cpp F3 checklist)', () {
    test('valid v3 header parses with metadata and tensor info', () async {
      final dir = await Directory.systemTemp.createTemp('gguf_valid_');
      try {
        final file = await _writeTemp(dir, 'model.gguf', _validGguf());
        final header = GgufHeader.parse(file);
        expect(header.version, 3);
        expect(header.tensorCount, 1);
        expect(header.kvCount, 4);
        expect(header.alignment, 32);
        expect(header.fileType, 15);
        expect(header.architecture, 'llama');
        expect(header.modelName, 'test-model');
        expect(header.tensors, hasLength(1));
        final tensor = header.tensors.single;
        expect(tensor.name, 'blk.0.attn_q.weight');
        expect(tensor.dims, [256, 8]);
        expect(tensor.typeCode, 8);
        expect(tensor.typeName, 'Q8_0');
        expect(tensor.byteSize, 2176);
        expect(tensor.bitsPerWeight, 8.5);
        expect(header.dataOffset % 32, 0);
      } finally {
        await dir.delete(recursive: true);
      }
    });

    test('missing file refuses', () async {
      final dir = await Directory.systemTemp.createTemp('gguf_missing_');
      try {
        expect(
          () => GgufHeader.parse(File('${dir.path}/nope.gguf')),
          throwsA(isA<GgufIntegrityException>()),
        );
      } finally {
        await dir.delete(recursive: true);
      }
    });

    test('bad magic refuses', () async {
      final dir = await Directory.systemTemp.createTemp('gguf_magic_');
      try {
        final file = await _writeTemp(
          dir,
          'model.gguf',
          _buildGguf(magic: [0x47, 0x47, 0x55, 0x47]),
        );
        expect(
          () => GgufHeader.parse(file),
          throwsA(
            isA<GgufIntegrityException>().having(
              (e) => e.message,
              'message',
              contains('magic'),
            ),
          ),
        );
      } finally {
        await dir.delete(recursive: true);
      }
    });

    test('versions 0, 1, and >3 refuse', () async {
      final dir = await Directory.systemTemp.createTemp('gguf_version_');
      try {
        for (final version in [0, 1, 4]) {
          final file = await _writeTemp(
            dir,
            'v$version.gguf',
            _buildGguf(versionBytes: _u32(version)),
          );
          expect(
            () => GgufHeader.parse(file),
            throwsA(isA<GgufIntegrityException>()),
            reason: 'version $version must be refused',
          );
        }
        final v1 = await _writeTemp(dir, 'v1msg.gguf', _buildGguf(versionBytes: _u32(1)));
        expect(
          () => GgufHeader.parse(v1),
          throwsA(
            isA<GgufIntegrityException>().having(
              (e) => e.message,
              'message',
              contains('no longer supported'),
            ),
          ),
        );
      } finally {
        await dir.delete(recursive: true);
      }
    });

    test('big-endian version field refuses with an endianness reason', () async {
      final dir = await Directory.systemTemp.createTemp('gguf_endian_');
      try {
        final file = await _writeTemp(
          dir,
          'model.gguf',
          _buildGguf(versionBytes: [0x00, 0x00, 0x00, 0x03]),
        );
        expect(
          () => GgufHeader.parse(file),
          throwsA(
            isA<GgufIntegrityException>().having(
              (e) => e.message,
              'message',
              contains('endianness'),
            ),
          ),
        );
      } finally {
        await dir.delete(recursive: true);
      }
    });

    test('duplicate and empty metadata keys refuse', () async {
      final dir = await Directory.systemTemp.createTemp('gguf_keys_');
      try {
        final dup = await _writeTemp(
          dir,
          'dup.gguf',
          _buildGguf(kv: [_kvString('general.name', 'a'), _kvString('general.name', 'b')]),
        );
        expect(() => GgufHeader.parse(dup), throwsA(isA<GgufIntegrityException>()));
        final empty = await _writeTemp(
          dir,
          'empty.gguf',
          _buildGguf(kv: [_kvString('', 'x')]),
        );
        expect(() => GgufHeader.parse(empty), throwsA(isA<GgufIntegrityException>()));
      } finally {
        await dir.delete(recursive: true);
      }
    });

    test('tensor name rules refuse: NUL, duplicate, over-long', () async {
      final dir = await Directory.systemTemp.createTemp('gguf_names_');
      try {
        final nul = await _writeTemp(
          dir,
          'nul.gguf',
          _validGguf(
            tensors: [
              _TensorSpec(name: 'a\x00b', dims: [256, 8], type: 8, data: _q80Payload()),
            ],
          ),
        );
        expect(() => GgufHeader.parse(nul), throwsA(isA<GgufIntegrityException>()));
        final payload = _q80Payload();
        final dup = await _writeTemp(
          dir,
          'dup.gguf',
          _validGguf(
            tensors: [
              _TensorSpec(name: 'w', dims: [256, 8], type: 8, data: payload),
              _TensorSpec(name: 'w', dims: [256, 8], type: 8, data: payload),
            ],
          ),
        );
        expect(() => GgufHeader.parse(dup), throwsA(isA<GgufIntegrityException>()));
        final long = await _writeTemp(
          dir,
          'long.gguf',
          _validGguf(
            tensors: [
              _TensorSpec(
                name: 'x' * 65,
                dims: [256, 8],
                type: 8,
                data: payload,
              ),
            ],
          ),
        );
        expect(() => GgufHeader.parse(long), throwsA(isA<GgufIntegrityException>()));
      } finally {
        await dir.delete(recursive: true);
      }
    });

    test('dimension rules refuse: n_dims 0, n_dims 5, ne[0] not a block multiple', () async {
      final dir = await Directory.systemTemp.createTemp('gguf_dims_');
      try {
        final zero = await _writeTemp(
          dir,
          'zero.gguf',
          _validGguf(
            tensors: [const _TensorSpec(name: 'w', dims: [], type: 8, data: [])],
          ),
        );
        expect(() => GgufHeader.parse(zero), throwsA(isA<GgufIntegrityException>()));
        final five = await _writeTemp(
          dir,
          'five.gguf',
          _validGguf(
            tensors: [
              const _TensorSpec(name: 'w', dims: [256, 8, 8, 8, 8], type: 8, data: []),
            ],
          ),
        );
        expect(() => GgufHeader.parse(five), throwsA(isA<GgufIntegrityException>()));
        final ragged = await _writeTemp(
          dir,
          'ragged.gguf',
          _validGguf(
            tensors: [
              _TensorSpec(
                name: 'w',
                dims: [100, 8],
                type: 8,
                data: List<int>.filled(850, 0),
              ),
            ],
          ),
        );
        expect(
          () => GgufHeader.parse(ragged),
          throwsA(
            isA<GgufIntegrityException>().having(
              (e) => e.message,
              'message',
              contains('block size'),
            ),
          ),
        );
      } finally {
        await dir.delete(recursive: true);
      }
    });

    test('unknown and removed ggml types refuse', () async {
      final dir = await Directory.systemTemp.createTemp('gguf_types_');
      try {
        for (final type in [44, 4, 31]) {
          final file = await _writeTemp(
            dir,
            't$type.gguf',
            _validGguf(
              tensors: [
                _TensorSpec(
                  name: 'w',
                  dims: [256, 8],
                  type: type,
                  data: _q80Payload(),
                ),
              ],
            ),
          );
          expect(
            () => GgufHeader.parse(file),
            throwsA(isA<GgufIntegrityException>()),
            reason: 'ggml type $type must be refused',
          );
        }
      } finally {
        await dir.delete(recursive: true);
      }
    });

    test('non-contiguous tensor offsets refuse', () async {
      final dir = await Directory.systemTemp.createTemp('gguf_offsets_');
      try {
        final file = await _writeTemp(
          dir,
          'model.gguf',
          _validGguf(
            tensors: [
              _TensorSpec(
                name: 'w',
                dims: [256, 8],
                type: 8,
                data: _q80Payload(),
                offsetOverride: 100,
              ),
            ],
          ),
        );
        expect(
          () => GgufHeader.parse(file),
          throwsA(
            isA<GgufIntegrityException>().having(
              (e) => e.message,
              'message',
              contains('contiguous'),
            ),
          ),
        );
      } finally {
        await dir.delete(recursive: true);
      }
    });

    test('non-power-of-two alignment refuses', () async {
      final dir = await Directory.systemTemp.createTemp('gguf_align_');
      try {
        final file = await _writeTemp(
          dir,
          'model.gguf',
          _buildGguf(
            kv: [_kvU32('general.alignment', 24)],
            tensors: [
              _TensorSpec(name: 'w', dims: [256, 8], type: 8, data: _q80Payload()),
            ],
          ),
        );
        expect(() => GgufHeader.parse(file), throwsA(isA<GgufIntegrityException>()));
      } finally {
        await dir.delete(recursive: true);
      }
    });

    test('truncated tensor data refuses', () async {
      final dir = await Directory.systemTemp.createTemp('gguf_trunc_');
      try {
        final bytes = _validGguf();
        final header = GgufHeader.parse(await _writeTemp(dir, 'full.gguf', bytes));
        final cut = await _writeTemp(
          dir,
          'cut.gguf',
          bytes.sublist(0, header.dataOffset),
        );
        expect(() => GgufHeader.parse(cut), throwsA(isA<GgufIntegrityException>()));
      } finally {
        await dir.delete(recursive: true);
      }
    });
  });

  group('whole-file SHA-256 verification (TG-1 floor)', () {
    test('correct hash and byte count pass; wrong hash, wrong size, and missing hash refuse',
        () async {
      final dir = await Directory.systemTemp.createTemp('gguf_whole_');
      try {
        final bytes = _validGguf();
        final file = await _writeTemp(dir, 'model.gguf', bytes);
        final digest = sha256.convert(bytes).toString();
        await GgufIntegrity.verifyWholeFile(
          file,
          bytes: bytes.length,
          sha256Hex: digest,
        );
        await expectLater(
          GgufIntegrity.verifyWholeFile(
            file,
            bytes: bytes.length,
            sha256Hex: '0' * 64,
          ),
          throwsA(isA<GgufIntegrityException>()),
        );
        await expectLater(
          GgufIntegrity.verifyWholeFile(
            file,
            bytes: bytes.length + 1,
            sha256Hex: digest,
          ),
          throwsA(isA<GgufIntegrityException>()),
        );
        await expectLater(
          GgufIntegrity.verifyWholeFile(file, bytes: bytes.length, sha256Hex: ''),
          throwsA(
            isA<GgufIntegrityException>().having(
              (e) => e.message,
              'message',
              contains('No published SHA-256'),
            ),
          ),
        );
      } finally {
        await dir.delete(recursive: true);
      }
    });
  });

  group('per-tensor manifest (llama-gguf-hash shape)', () {
    test('compute hashes over payloads only; manifest verifies; one flipped byte names the tensor',
        () async {
      final dir = await Directory.systemTemp.createTemp('gguf_tensor_');
      try {
        final payload = _q80Payload();
        final bytes = _validGguf();
        final file = await _writeTemp(dir, 'model.gguf', bytes);
        final hashes = await GgufIntegrity.computeTensorHashes(file);
        expect(hashes, hasLength(1));
        expect(hashes['blk.0.attn_q.weight'], sha256.convert(payload).toString());

        await GgufIntegrity.verifyTensorManifest(file, hashes);

        final header = GgufHeader.parse(file);
        final raw = await file.readAsBytes();
        raw[header.dataOffset + 10] ^= 0xFF;
        await file.writeAsBytes(raw, flush: true);
        await expectLater(
          GgufIntegrity.verifyTensorManifest(file, hashes),
          throwsA(
            isA<GgufIntegrityException>().having(
              (e) => e.message,
              'message',
              contains('blk.0.attn_q.weight'),
            ),
          ),
        );
      } finally {
        await dir.delete(recursive: true);
      }
    });

    test('empty manifest refuses; missing and unexpected tensors refuse', () async {
      final dir = await Directory.systemTemp.createTemp('gguf_manifest_');
      try {
        final file = await _writeTemp(dir, 'model.gguf', _validGguf());
        await expectLater(
          GgufIntegrity.verifyTensorManifest(file, const {}),
          throwsA(isA<GgufIntegrityException>()),
        );
        await expectLater(
          GgufIntegrity.verifyTensorManifest(
            file,
            {'no.such.tensor': '0' * 64},
          ),
          throwsA(
            isA<GgufIntegrityException>().having(
              (e) => e.message,
              'message',
              contains('missing from file'),
            ),
          ),
        );
        final hashes = await GgufIntegrity.computeTensorHashes(file);
        await expectLater(
          GgufIntegrity.verifyTensorManifest(
            file,
            {...hashes, 'extra.tensor': '0' * 64},
          ),
          throwsA(
            isA<GgufIntegrityException>().having(
              (e) => e.message,
              'message',
              contains('missing from file'),
            ),
          ),
        );
      } finally {
        await dir.delete(recursive: true);
      }
    });

    test('metadata-only change keeps per-tensor hashes but changes the whole-file hash',
        () async {
      final dir = await Directory.systemTemp.createTemp('gguf_meta_');
      try {
        final fileA = await _writeTemp(dir, 'a.gguf', _validGguf(modelName: 'a'));
        final fileB = await _writeTemp(
          dir,
          'b.gguf',
          _validGguf(modelName: 'a-much-longer-model-name'),
        );
        final hashesA = await GgufIntegrity.computeTensorHashes(fileA);
        final hashesB = await GgufIntegrity.computeTensorHashes(fileB);
        expect(hashesA, hashesB);
        final wholeA = sha256.convert(await fileA.readAsBytes()).toString();
        final wholeB = sha256.convert(await fileB.readAsBytes()).toString();
        expect(wholeA, isNot(wholeB));
      } finally {
        await dir.delete(recursive: true);
      }
    });
  });

  group('split-file sets (F20 atomic unit)', () {
    test('contiguous two-shard set validates; missing shard and bad names refuse', () async {
      final dir = await Directory.systemTemp.createTemp('gguf_split_');
      try {
        final bytes = _validGguf();
        final shard1 = await _writeTemp(dir, 'model-00001-of-00002.gguf', bytes);
        final shard2 = await _writeTemp(dir, 'model-00002-of-00002.gguf', bytes);
        final headers = GgufIntegrity.validateSplitSet([shard1, shard2]);
        expect(headers, hasLength(2));
        expect(
          () => GgufIntegrity.validateSplitSet([shard1]),
          throwsA(isA<GgufIntegrityException>()),
        );
        expect(
          () => GgufIntegrity.validateSplitSet([]),
          throwsA(isA<GgufIntegrityException>()),
        );
        final badName = await _writeTemp(dir, 'model-1-of-2.gguf', bytes);
        expect(
          () => GgufIntegrity.validateSplitSet([badName, shard2]),
          throwsA(isA<GgufIntegrityException>()),
        );
        final wrongTotal = await _writeTemp(dir, 'model-00002-of-00003.gguf', bytes);
        expect(
          () => GgufIntegrity.validateSplitSet([shard1, wrongTotal]),
          throwsA(isA<GgufIntegrityException>()),
        );
      } finally {
        await dir.delete(recursive: true);
      }
    });
  });

  group('quantization defaults (Moto G 2025)', () {
    test('Q4_K_M is the documented default', () {
      expect(GgufQuantization.defaultFileType, 15);
      expect(GgufQuantization.defaultFileTypeName, 'Q4_K_M');
      expect(GgufQuantization.defaultMixedBitsPerWeight, 4.85);
      expect(GgufQuantization.tightRamFileTypeName, 'IQ4_XS');
      expect(GgufQuantization.qualityFirstFileTypeName, 'Q6_K');
      expect(GgufQuantization.bitsPerWeightForType(12), 4.5);
      expect(GgufQuantization.bitsPerWeightForType(8), 8.5);
      expect(GgufQuantization.bitsPerWeightForType(44), isNull);
    });

    test('n_ctx trap is recorded in the API contract', () {
      expect(GgufContextContract.llamaDefaultNCtx, 512);
      expect(GgufContextContract.recommendedNCtxMin, 4096);
      expect(GgufContextContract.recommendedNCtxMax, 8192);
      expect(GgufContextContract.llamaCheckTensorsDefault, isFalse);
    });
  });

  group('EmbeddingGemma published pins (TG-1)', () {
    test('pinned bytes and hashes match the published ModelScope values', () {
      expect(EmbeddingModel.expectedModelBytes, 179131736);
      expect(
        EmbeddingModel.expectedModelSha256,
        '37115ef7bff76cd37dd86abe503ff511b1032bf85fc624a85c49c84899e92bc5',
      );
      expect(EmbeddingModel.expectedTokenizerBytes, 4683319);
      expect(
        EmbeddingModel.expectedTokenizerSha256,
        'd6daa52d93d7aad10e8388bd526c4e501d914b47177398d1d9621f1fe48438c7',
      );
      for (final hash in [
        EmbeddingModel.expectedModelSha256,
        EmbeddingModel.expectedTokenizerSha256,
      ]) {
        expect(hash.length, 64);
        expect(hash, equals(hash.toLowerCase()));
        expect(RegExp(r'^[0-9a-f]{64}$').hasMatch(hash), isTrue);
      }
    });
  });
}
