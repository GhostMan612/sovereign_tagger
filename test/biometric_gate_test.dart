// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/core/biometric_gate.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.sovereign.tagger/biometric');

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
  });

  test('authorize stays open when the device offers no authenticator', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'canAuthenticate') return false;
      throw StateError('should not prompt');
    });
    expect(await BiometricGate.authorize('AUTHORIZE'), isTrue);
  });

  test('authorize returns the prompt result when an authenticator exists', () async {
    var prompted = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'canAuthenticate') return true;
      if (call.method == 'authenticate') {
        prompted++;
        return false;
      }
      return null;
    });
    expect(await BiometricGate.authorize('AUTHORIZE'), isFalse);
    expect(prompted, 1);
  });

  test('explicit authenticate fails closed without the native channel', () async {
    expect(await BiometricGate.authenticate(), isFalse);
  });
}
