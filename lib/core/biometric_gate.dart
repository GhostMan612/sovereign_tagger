// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'package:flutter/services.dart';

class BiometricGate {
  static const MethodChannel _channel = MethodChannel('com.sovereign.tagger/biometric');

  static Future<bool> isAvailable() async {
    try {
      return await _channel.invokeMethod<bool>('canAuthenticate') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> authenticate({String reason = 'UNLOCK SOVEREIGN VAULT'}) async {
    try {
      return await _channel.invokeMethod<bool>('authenticate', {'reason': reason}) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> authorize(String reason) async {
    if (!await isAvailable()) return true;
    return authenticate(reason: reason);
  }
}
