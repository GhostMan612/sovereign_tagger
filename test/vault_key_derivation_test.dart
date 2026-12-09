// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/bip39_mnemonic.dart';
import 'package:sovereign_tagger/core/bip39_wordlist.dart';
import 'package:sovereign_tagger/core/vault_key_derivation.dart';

List<int> hexBytes(String hex) {
  final out = <int>[];
  for (var i = 0; i < hex.length; i += 2) {
    out.add(int.parse(hex.substring(i, i + 2), radix: 16));
  }
  return out;
}

String hexOf(List<int> bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

void main() {
  group('HKDF-SHA256 (RFC 5869 test cases)', () {
    test('case 1: basic extract + expand', () {
      final okm = hkdfSha256(
        inputKeyMaterial: List<int>.filled(22, 0x0b),
        salt: hexBytes('000102030405060708090a0b0c'),
        info: hexBytes('f0f1f2f3f4f5f6f7f8f9'),
        length: 42,
      );
      expect(
        hexOf(okm),
        '3cb25f25faacd57a90434f64d0362f2a2d2d0a90cf1a5a4c5db02d56ecc4c5bf34007208d5b887185865',
      );
    });

    test('case 2: longer inputs and outputs', () {
      final okm = hkdfSha256(
        inputKeyMaterial: hexBytes(
          '000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f'
          '202122232425262728292a2b2c2d2e2f303132333435363738393a3b3c3d3e3f'
          '404142434445464748494a4b4c4d4e4f',
        ),
        salt: hexBytes(
          '606162636465666768696a6b6c6d6e6f707172737475767778797a7b7c7d7e7f'
          '808182838485868788898a8b8c8d8e8f909192939495969798999a9b9c9d9e9f'
          'a0a1a2a3a4a5a6a7a8a9aaabacadaeaf',
        ),
        info: hexBytes(
          'b0b1b2b3b4b5b6b7b8b9babbbcbdbebfc0c1c2c3c4c5c6c7c8c9cacbcccdcecf'
          'd0d1d2d3d4d5d6d7d8d9dadbdcdddedfe0e1e2e3e4e5e6e7e8e9eaebecedeeef'
          'f0f1f2f3f4f5f6f7f8f9fafbfcfdfeff',
        ),
        length: 82,
      );
      expect(
        hexOf(okm),
        'b11e398dc80327a1c8e7f78c596a49344f012eda2d4efad8a050cc4c19afa97c59'
        '045a99cac7827271cb41c65e590e09da3275600c2f09b8367793a9aca3db71cc30'
        'c58179ec3e87c14c01d5c1f3434f1d87',
      );
    });

    test('case 3: empty salt and info', () {
      final okm = hkdfSha256(
        inputKeyMaterial: List<int>.filled(22, 0x0b),
        length: 42,
      );
      expect(
        hexOf(okm),
        '8da4e775a563c18f715f802a063c5a31b8a11f5c5ee1879ec3454e5f3c738d2d9d201395faa4b61a96c8',
      );
    });

    test('hkdfExpand rejects out-of-range lengths', () {
      final prk = hkdfExtract(salt: <int>[1], inputKeyMaterial: <int>[2]);
      expect(
        () => hkdfExpand(prk: prk, info: const <int>[], length: 0),
        throwsArgumentError,
      );
      expect(
        () => hkdfExpand(prk: prk, info: const <int>[], length: 8161),
        throwsArgumentError,
      );
    });
  });

  group('deriveVaultSubkey', () {
    test('same label + key is deterministic; labels separate keys', () {
      final master = List<int>.generate(32, (i) => i);
      final sentinelA = deriveVaultSubkey(master, vaultSubkeyLabelSentinel);
      final sentinelB = deriveVaultSubkey(master, vaultSubkeyLabelSentinel);
      expect(sentinelA, sentinelB);
      expect(sentinelA, hasLength(32));
      final keys = vaultSubkeyLabels
          .map((label) => hexOf(deriveVaultSubkey(master, label)))
          .toSet();
      expect(keys, hasLength(vaultSubkeyLabels.length));
      expect(
        hexOf(deriveVaultSubkey(master, vaultSubkeyLabelSentinel)),
        isNot(hexOf(deriveVaultSubkey(master, vaultSubkeyLabelMemory))),
      );
    });

    test('rejects unknown labels and empty master keys', () {
      expect(
        () => deriveVaultSubkey(<int>[1, 2, 3], 'made-up label'),
        throwsArgumentError,
      );
      expect(
        () => deriveVaultSubkey(<int>[], vaultSubkeyLabelSentinel),
        throwsArgumentError,
      );
    });
  });

  group('splitSeedKeys', () {
    test('splits 64 bytes into backup + main keys', () {
      final seed = List<int>.generate(64, (i) => i);
      final split = splitSeedKeys(seed);
      expect(split.backupKey, List<int>.generate(32, (i) => i));
      expect(split.mainKey, List<int>.generate(32, (i) => i + 32));
    });

    test('rejects seeds that are not 64 bytes', () {
      expect(() => splitSeedKeys(List<int>.filled(32, 0)), throwsArgumentError);
      expect(() => splitSeedKeys(List<int>.filled(65, 0)), throwsArgumentError);
    });
  });

  group('BIP39 wordlist', () {
    test('has 2048 unique words in canonical order', () {
      expect(bip39EnglishWords, hasLength(2048));
      expect(bip39EnglishWords.toSet(), hasLength(2048));
      expect(bip39EnglishWords.first, 'abandon');
      expect(bip39EnglishWords.last, 'zoo');
      expect(bip39EnglishWords[3], 'about');
    });
  });

  group('mnemonicFromEntropy / mnemonicToEntropy', () {
    test('all-zero entropy gives abandon x11 + about', () {
      final words = mnemonicFromEntropy(List<int>.filled(16, 0));
      expect(
        words,
        <String>[
          'abandon',
          'abandon',
          'abandon',
          'abandon',
          'abandon',
          'abandon',
          'abandon',
          'abandon',
          'abandon',
          'abandon',
          'abandon',
          'about',
        ],
      );
      expect(mnemonicToEntropy(words), List<int>.filled(16, 0));
    });

    test('canonical vectors round-trip', () {
      expect(
        mnemonicFromEntropy(List<int>.filled(16, 0x7f)),
        'legal winner thank year wave sausage worth useful legal winner thank yellow'
            .split(' '),
      );
      expect(
        mnemonicFromEntropy(List<int>.filled(16, 0x80)),
        'letter advice cage absurd amount doctor acoustic avoid letter advice cage above'
            .split(' '),
      );
      expect(
        mnemonicFromEntropy(List<int>.filled(16, 0xff)),
        'zoo zoo zoo zoo zoo zoo zoo zoo zoo zoo zoo wrong'.split(' '),
      );
      expect(mnemonicFromEntropy(List<int>.filled(32, 0)).last, 'art');
      expect(mnemonicFromEntropy(List<int>.filled(32, 0)), hasLength(24));
    });

    test('rejects bad entropy sizes', () {
      expect(() => mnemonicFromEntropy(List<int>.filled(15, 0)),
          throwsArgumentError);
      expect(() => mnemonicFromEntropy(List<int>.filled(17, 0)),
          throwsArgumentError);
    });

    test('rejects unknown words, bad counts and bad checksums', () {
      expect(
        () => mnemonicToEntropy(
          <String>['abandon', 'notaword', 'abandon', 'abandon', 'abandon',
              'abandon', 'abandon', 'abandon', 'abandon', 'abandon',
              'abandon', 'about'],
        ),
        throwsFormatException,
      );
      expect(
        () => mnemonicToEntropy(List<String>.filled(11, 'abandon')),
        throwsFormatException,
      );
      // Valid words, wrong checksum: abandon x12 fails the check.
      expect(
        () => mnemonicToEntropy(List<String>.filled(12, 'abandon')),
        throwsFormatException,
      );
      expect(isValidMnemonic(List<String>.filled(12, 'abandon')), isFalse);
      expect(
        isValidMnemonic(
          mnemonicFromEntropy(List<int>.filled(16, 0)),
        ),
        isTrue,
      );
    });
  });

  group('generateMnemonic', () {
    test('generates distinct valid 12-word codes', () {
      final first = generateMnemonic();
      final second = generateMnemonic();
      expect(first, hasLength(12));
      expect(isValidMnemonic(first), isTrue);
      expect(isValidMnemonic(second), isTrue);
      expect(first.join(' '), isNot(second.join(' ')));
    });
  });

  group('seedFromMnemonic', () {
    test('abandon vector with TREZOR passphrase', () {
      final seed = seedFromMnemonic(
        'abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon about',
        passphrase: 'TREZOR',
      );
      expect(
        hexOf(seed),
        'c55257c360c07c72029aebc1b53c05ed0362ada38ead3e3e9efa3708e53495531f09a6987599d18264c1e1c92f2cf141630c7a3c4ab7c81b2f001698e7463b04',
      );
    });

    test('legal-winner vector with TREZOR passphrase', () {
      final seed = seedFromMnemonic(
        'legal winner thank year wave sausage worth useful legal winner thank yellow',
        passphrase: 'TREZOR',
      );
      expect(
        hexOf(seed),
        '2e8905819b8723fe2c1d161860e5ee1830318dbf49a83bd451cfb8440c28bd6fa457fe1296106559a3c80937a1c1069be3a3a5bd381ee6260e8d9739fce1f607',
      );
    });

    test('empty passphrase is deterministic and differs from TREZOR', () {
      const mnemonic =
          'abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon about';
      final seed = seedFromMnemonic(mnemonic);
      expect(
        hexOf(seed),
        '5eb00bbddcf069084889a8ab9155568165f5c453ccb85e70811aaed6f6da5fc19a5ac40b389cd370d086206dec8aa6c43daea6690f20ad3d8d48b2d2ce9e38e4',
      );
      expect(
        hexOf(seed),
        isNot(hexOf(seedFromMnemonic(mnemonic, passphrase: 'TREZOR'))),
      );
    });

    test('seed splits into backup + main keys', () {
      const mnemonic =
          'abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon abandon about';
      final split = splitSeedKeys(seedFromMnemonic(mnemonic));
      expect(split.backupKey, hasLength(32));
      expect(split.mainKey, hasLength(32));
      expect(split.backupKey, isNot(split.mainKey));
    });

    test('rejects empty and invalid mnemonics', () {
      expect(() => seedFromMnemonic(''), throwsFormatException);
      expect(
        () => seedFromMnemonic(List<String>.filled(12, 'abandon').join(' ')),
        throwsFormatException,
      );
    });
  });
}
