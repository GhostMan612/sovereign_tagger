// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sovereign_tagger/widgets/ghost_avatar.dart';

void main() {
  testWidgets('micLevel changes schedule a repaint of the avatar', (tester) async {
    final micLevel = ValueNotifier<double>(0.0);
    final accent = ValueNotifier<Color>(Colors.cyanAccent);
    await tester.pumpWidget(
      MaterialApp(
        home: TickerMode(
          enabled: false,
          child: Scaffold(
            body: GhostAvatar(accentColor: accent, micLevel: micLevel),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 10));
    final paint = tester.renderObject<RenderCustomPaint>(
      find.descendant(of: find.byType(GhostAvatar), matching: find.byType(CustomPaint)),
    );
    expect(paint.debugNeedsPaint, isFalse);
    micLevel.value = 0.8;
    expect(paint.debugNeedsPaint, isTrue);
    await tester.pump();
    expect(paint.debugNeedsPaint, isFalse);
    micLevel.value = 0.0;
    expect(paint.debugNeedsPaint, isTrue);
    await tester.pump();
    expect(paint.debugNeedsPaint, isFalse);
  });

  testWidgets('micLevel listener is removed when the avatar is disposed', (tester) async {
    final micLevel = ValueNotifier<double>(0.0);
    final accent = ValueNotifier<Color>(Colors.cyanAccent);
    await tester.pumpWidget(
      MaterialApp(
        home: TickerMode(
          enabled: false,
          child: Scaffold(
            body: GhostAvatar(accentColor: accent, micLevel: micLevel),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 10));
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    await tester.pump();
    expect(() => micLevel.value = 0.9, returnsNormally);
  });
}
