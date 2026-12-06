// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SecretStore {
  SecretStore._();

  static const MethodChannel channel = MethodChannel('com.sovereign.tagger/secrets');

  static const List<String> migratedKeys = [
    'pcloud_token', 'genius_key', 'acr_key', 'acr_secret', 'hf_token',
  ];

  static void _checkKey(String key) {
    if (!migratedKeys.contains(key)) {
      throw ArgumentError.value(key, 'key', 'Not an approved credential key');
    }
  }

  static Future<String> read(SharedPreferences prefs, String key) async {
    _checkKey(key);
    final stored = await channel.invokeMethod<String>('get', {'name': key});
    if (stored != null) {
      if (prefs.containsKey(key) && !await prefs.remove(key)) {
        throw StateError('Legacy secret cleanup failed for $key');
      }
      return stored;
    }
    return '';
  }

  static const String bootSweepFailurePrefsKey =
      'secret_store_boot_sweep_failed_keys';

  static List<String> bootSweepFailures(SharedPreferences prefs) {
    return prefs.getStringList(bootSweepFailurePrefsKey) ?? const [];
  }

  static Future<void> recordBootSweepFailures(
    SharedPreferences prefs,
    List<String> failedKeys,
  ) async {
    if (failedKeys.isEmpty) {
      await prefs.remove(bootSweepFailurePrefsKey);
      return;
    }
    await prefs.setStringList(bootSweepFailurePrefsKey, failedKeys);
  }

  static Future<({List<String> migrated, Map<String, String> failed})>
      migrateLegacyTokens(SharedPreferences prefs) async {
    final migrated = <String>[];
    final failed = <String, String>{};
    for (final key in migratedKeys) {
      final legacy = prefs.getString(key) ?? '';
      if (legacy.isEmpty) continue;
      try {
        final stored = await channel.invokeMethod<String>('get', {'name': key});
        if (stored != null) {
          if (!await prefs.remove(key)) {
            throw StateError('Legacy secret cleanup failed for $key');
          }
          continue;
        }
        await write(prefs, key, legacy);
        migrated.add(key);
      } catch (e) {
        debugPrint('SecretStore: legacy migration failed for $key, plaintext left in place: $e');
        failed[key] = e.toString();
      }
    }
    return (migrated: migrated, failed: failed);
  }

  static Future<void> write(SharedPreferences prefs, String key, String value) async {
    _checkKey(key);
    if (value.isEmpty) {
      await delete(prefs, key);
      return;
    }
    final saved = await channel.invokeMethod<bool>('put', {'name': key, 'value': value});
    if (saved != true) throw StateError('Encrypted credential write failed for $key');
    final readback = await channel.invokeMethod<String>('get', {'name': key});
    if (readback != value) {
      throw StateError('Encrypted credential verification failed for $key');
    }
    if (prefs.containsKey(key) && !await prefs.remove(key)) {
      throw StateError('Legacy secret cleanup failed for $key');
    }
  }

  static Future<void> delete(SharedPreferences prefs, String key) async {
    _checkKey(key);
    final deleted = await channel.invokeMethod<bool>('delete', {'name': key});
    if (deleted != true) throw StateError('Encrypted credential deletion failed for $key');
    if (prefs.containsKey(key) && !await prefs.remove(key)) {
      throw StateError('Legacy secret cleanup failed for $key');
    }
  }
}
