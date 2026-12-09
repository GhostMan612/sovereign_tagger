// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================
// SPDX-FileCopyrightText: 2020 The Calyx Institute
// SPDX-License-Identifier: Apache-2.0
//
// BIP39 mnemonic: 12-word recovery code from 128-bit entropy,
// checksum-validated, with seed derivation — adapted from
// Seedvault (seedvault-app/seedvault, Apache-2.0):
// ui/recoverycode/RecoveryCodeViewModel.kt (WORD_NUM = 12; new
// code generated from 128-bit entropy using its own SecureRandom,
// explicitly not trusting the library's RNG; validateCode enforces
// word count + BIP39 checksum) and crypto/KeyManager.kt (the seed
// is split into the AES backup key and the HMAC main key — see
// `splitSeedKeys` in `vault_key_derivation.dart`).
//
// The 2048-word list itself is BIP39 specification data
// (`bip39_wordlist.dart`, CC0). The seed KDF is PBKDF2-HMAC-SHA512
// with 2048 iterations — that number is the BIP39 standard and
// applies ONLY to deriving a seed from a mnemonic. It does not
// replace or lower Tagger's vault KDF: the `.sov2` envelope still
// uses PBKDF2 with 600,000 iterations via the native
// `StorageBridge`. The mnemonic is an additional key-backup shape
// (the recovery code); wiring it into the vault UI — generate /
// display / verify / rotate — is a follow-up spec, not this file.
// Third-party notice: see LICENSES.md section 2.

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:sovereign_tagger/core/bip39_wordlist.dart';

/// Number of words in a Tagger recovery code. Seedvault uses 12
/// words from 128-bit entropy; Tagger adopts the same shape.
const int bip39MnemonicWordCount = 12;

/// PBKDF2 iteration count for mnemonic-to-seed derivation. This is
/// the BIP39 standard value and applies only here — it is not
/// Tagger's vault KDF (600,000 iterations, unchanged).
const int bip39SeedPbkdf2Iterations = 2048;

int _wordIndex(String word) {
  final index = bip39EnglishWords.indexOf(word);
  if (index < 0) {
    throw FormatException('Mnemonic contains an unknown word: "$word"');
  }
  return index;
}

List<int> _checksumBits(List<int> entropy) {
  final hash = sha256.convert(entropy).bytes;
  final checksumLength = entropy.length * 8 ~/ 32;
  final bits = <int>[];
  for (var i = 0; i < checksumLength; i++) {
    bits.add((hash[i ~/ 8] >> (7 - (i % 8))) & 1);
  }
  return bits;
}

/// Encodes [entropy] as a BIP39 mnemonic.
///
/// [entropy] must be 16, 20, 24, 28 or 32 bytes (128–256 bits,
/// multiple of 32 bits); 16 bytes yields the 12-word recovery
/// code Tagger uses. The checksum is the first ENT/32 bits of
/// SHA-256(entropy), per BIP39.
List<String> mnemonicFromEntropy(List<int> entropy) {
  final entropyBits = entropy.length * 8;
  if (entropy.length < 16 ||
      entropy.length > 32 ||
      entropyBits % 32 != 0) {
    throw ArgumentError.value(
      entropy,
      'entropy',
      'Must be 16, 20, 24, 28 or 32 bytes',
    );
  }
  final bits = <int>[];
  for (final byte in entropy) {
    for (var i = 7; i >= 0; i--) {
      bits.add((byte >> i) & 1);
    }
  }
  bits.addAll(_checksumBits(entropy));
  final words = <String>[];
  for (var i = 0; i < bits.length; i += 11) {
    var index = 0;
    for (var j = 0; j < 11; j++) {
      index = (index << 1) | bits[i + j];
    }
    words.add(bip39EnglishWords[index]);
  }
  return words;
}

/// Decodes and validates a BIP39 mnemonic, returning the entropy.
///
/// Throws [FormatException] when the word count is wrong, a word
/// is not in the BIP39 list, or the checksum does not match.
List<int> mnemonicToEntropy(List<String> words) {
  if (words.length < 12 ||
      words.length > 24 ||
      words.length % 3 != 0) {
    throw FormatException(
      'Mnemonic must have 12, 15, 18, 21 or 24 words, '
      'got ${words.length}',
    );
  }
  final indices = words.map(_wordIndex).toList();
  final bits = <int>[];
  for (final index in indices) {
    for (var i = 10; i >= 0; i--) {
      bits.add((index >> i) & 1);
    }
  }
  final totalBits = bits.length;
  final checksumLength = totalBits ~/ 33;
  final entropyLength = (totalBits - checksumLength) ~/ 8;
  final entropy = Uint8List(entropyLength);
  for (var i = 0; i < entropyLength; i++) {
    var byte = 0;
    for (var j = 0; j < 8; j++) {
      byte = (byte << 1) | bits[i * 8 + j];
    }
    entropy[i] = byte;
  }
  final expected = _checksumBits(entropy);
  for (var i = 0; i < checksumLength; i++) {
    if (bits[entropyLength * 8 + i] != expected[i]) {
      throw const FormatException('Mnemonic checksum mismatch');
    }
  }
  return entropy;
}

/// Validates a mnemonic without revealing anything about it:
/// word count, every word in the list, and the checksum.
bool isValidMnemonic(List<String> words) {
  try {
    mnemonicToEntropy(words);
    return true;
  } on FormatException {
    return false;
  } on ArgumentError {
    return false;
  }
}

/// Generates a fresh 12-word recovery code from 128-bit entropy.
///
/// Entropy comes from [Random.secure] unless [random] is given
/// (tests only) — mirroring Seedvault's choice to generate entropy
/// from its own SecureRandom rather than trusting a library RNG.
List<String> generateMnemonic({Random? random}) {
  final secure = random ?? Random.secure();
  final entropy = List<int>.generate(16, (_) => secure.nextInt(256));
  return mnemonicFromEntropy(entropy);
}

List<int> _pbkdf2HmacSha512(
  List<int> password,
  List<int> salt,
  int iterations,
  int keyLength,
) {
  final hmac = Hmac(sha512, password);
  final derived = <int>[];
  var blockIndex = 1;
  while (derived.length < keyLength) {
    final blockNumber = Uint8List(4)
      ..buffer.asByteData().setUint32(0, blockIndex, Endian.big);
    var u = hmac.convert(<int>[...salt, ...blockNumber]).bytes;
    final block = List<int>.of(u);
    for (var i = 1; i < iterations; i++) {
      u = hmac.convert(u).bytes;
      for (var j = 0; j < block.length; j++) {
        block[j] ^= u[j];
      }
    }
    derived.addAll(block);
    blockIndex++;
  }
  return derived.sublist(0, keyLength);
}

/// Derives the 64-byte BIP39 seed from a [mnemonic] (words joined
/// with single spaces) and an optional [passphrase].
///
/// PBKDF2-HMAC-SHA512, 2048 iterations, salt `"mnemonic" +
/// passphrase`, per the BIP39 standard. The passphrase is the
/// BIP39 "25th word": an empty passphrase is the standard default.
/// Feed the result to [splitSeedKeys] (see
/// `vault_key_derivation.dart`) to get the backup + main keys.
List<int> seedFromMnemonic(
  String mnemonic, {
  String passphrase = '',
}) {
  final words = mnemonic
      .split(' ')
      .where((word) => word.isNotEmpty)
      .toList();
  if (words.isEmpty) {
    throw const FormatException('Mnemonic is empty');
  }
  mnemonicToEntropy(words);
  return _pbkdf2HmacSha512(
    utf8.encode(mnemonic),
    utf8.encode('mnemonic$passphrase'),
    bip39SeedPbkdf2Iterations,
    64,
  );
}
