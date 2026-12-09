// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================
// SPDX-FileCopyrightText: 2020 The Calyx Institute
// SPDX-License-Identifier: Apache-2.0
//
// Vault key derivation: HKDF-SHA256 (RFC 5869) with per-purpose
// labels, plus the Seedvault seed split, adapted from Seedvault
// (seedvault-app/seedvault, Apache-2.0): crypto/Crypto.kt:174-200
// (per-purpose subkeys derived from the main key with HKDF and
// distinct labels — "app data key", "app backup stream key", ...),
// core/.../crypto/CoreCrypto.kt + Hkdf.kt (HKDF-expand feeding the
// streaming AEAD construction), and crypto/KeyManager.kt:78-94
// (one seed split: first 32 bytes become the AES backup key, the
// next 32 bytes the HMAC-SHA256 main key).
//
// This is an ADDITIVE derivation layer. It does not touch Tagger's
// vault KDF: the `.sov2` envelope still uses PBKDF2 with 600,000
// iterations via the native `StorageBridge`, and no iteration count
// is lowered anywhere here. A master key derived by whatever
// mechanism the vault already uses (or a BIP39 seed — see
// `bip39_mnemonic.dart`) is fed in; this file only ever derives
// subkeys from it, one distinct label per vault store, so no key
// is ever reused across purposes.
// Third-party notice: see LICENSES.md section 2.

import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// HKDF label for the Sentinel index store subkey.
const String vaultSubkeyLabelSentinel = 'sentinel index key';

/// HKDF label for the vector index store subkey.
const String vaultSubkeyLabelVectors = 'vector index key';

/// HKDF label for the play-history store subkey.
const String vaultSubkeyLabelMemory = 'play history key';

/// HKDF label for the playlists store subkey.
const String vaultSubkeyLabelLibrary = 'playlist key';

/// HKDF label for the backup-manifest subkey (digests / metadata).
const String vaultSubkeyLabelManifest = 'manifest key';

/// All HKDF labels, one per vault store plus the manifest. Two
/// different labels must never derive the same key.
const List<String> vaultSubkeyLabels = <String>[
  vaultSubkeyLabelSentinel,
  vaultSubkeyLabelVectors,
  vaultSubkeyLabelMemory,
  vaultSubkeyLabelLibrary,
  vaultSubkeyLabelManifest,
];

/// HKDF-Extract (RFC 5869 §2.2): PRK = HMAC-Hash(salt, IKM).
/// An empty salt is replaced with 32 zero bytes, per the RFC.
List<int> hkdfExtract({
  required List<int> salt,
  required List<int> inputKeyMaterial,
}) {
  final effectiveSalt =
      salt.isEmpty ? List<int>.filled(32, 0) : salt;
  final hmac = Hmac(sha256, effectiveSalt);
  return hmac.convert(inputKeyMaterial).bytes;
}

/// HKDF-Expand (RFC 5869 §2.3): OKM of [length] bytes from [prk]
/// and [info]. [length] must be 1..255 * 32.
List<int> hkdfExpand({
  required List<int> prk,
  required List<int> info,
  required int length,
}) {
  if (length < 1 || length > 255 * 32) {
    throw ArgumentError.value(length, 'length', 'Must be 1..8160');
  }
  final hmac = Hmac(sha256, prk);
  final output = <int>[];
  var previous = <int>[];
  var counter = 1;
  while (output.length < length) {
    final block = hmac
        .convert(<int>[...previous, ...info, counter]).bytes;
    output.addAll(block);
    previous = block;
    counter++;
  }
  return output.sublist(0, length);
}

/// Full HKDF-SHA256 (RFC 5869 §2): extract then expand.
/// [salt] defaults to 32 zero bytes and [info] to empty when omitted.
List<int> hkdfSha256({
  required List<int> inputKeyMaterial,
  List<int>? salt,
  List<int>? info,
  required int length,
}) {
  final prk = hkdfExtract(
    salt: salt ?? const <int>[],
    inputKeyMaterial: inputKeyMaterial,
  );
  return hkdfExpand(prk: prk, info: info ?? const <int>[], length: length);
}

/// Derives a 32-byte subkey for one vault purpose from [masterKey].
///
/// The domain separator is `tagger-vault-v1:<label>`: the version
/// prefix means a future derivation change cannot silently collide
/// with keys derived today. [label] must be one of
/// [vaultSubkeyLabels]; anything else is rejected so a typo cannot
/// mint an unlabelled key.
List<int> deriveVaultSubkey(List<int> masterKey, String label) {
  if (!vaultSubkeyLabels.contains(label)) {
    throw ArgumentError.value(label, 'label', 'Unknown vault subkey label');
  }
  if (masterKey.isEmpty) {
    throw ArgumentError.value(masterKey, 'masterKey', 'Must not be empty');
  }
  return hkdfSha256(
    inputKeyMaterial: masterKey,
    info: utf8.encode('tagger-vault-v1:$label'),
    length: 32,
  );
}

/// A 64-byte seed split into its two Seedvault keys.
class SplitVaultKeys {
  const SplitVaultKeys({required this.backupKey, required this.mainKey});

  /// First 32 bytes: the AES backup (encryption) key.
  final List<int> backupKey;

  /// Next 32 bytes: the HMAC-SHA256 main (authentication) key.
  final List<int> mainKey;
}

/// Splits a 64-byte seed into the backup key and the main key,
/// mirroring Seedvault `KeyManager`: first 32 bytes become the
/// AES backup key, the next 32 bytes the HMAC-SHA256 main key.
/// The seed itself is never stored; the two keys are used for
/// different purposes and must never be interchanged.
SplitVaultKeys splitSeedKeys(List<int> seed) {
  if (seed.length != 64) {
    throw ArgumentError.value(seed, 'seed', 'Must be exactly 64 bytes');
  }
  return SplitVaultKeys(
    backupKey: Uint8List.fromList(seed.sublist(0, 32)),
    mainKey: Uint8List.fromList(seed.sublist(32, 64)),
  );
}
