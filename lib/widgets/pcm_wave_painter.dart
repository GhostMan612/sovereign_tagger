// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'package:flutter/material.dart';

class PcmWavePainter extends CustomPainter {
  final ValueNotifier<List<double>> bars;
  PcmWavePainter(this.bars) : super(repaint: bars);

  static const int _maxBars = 48;

  @override
  void paint(Canvas canvas, Size size) {
    final peaks = bars.value;
    final live = Paint()..color = Colors.redAccent..style = PaintingStyle.fill;
    final idle = Paint()..color = Colors.redAccent.withValues(alpha: 0.15);
    final mid = size.height / 2;
    final barW = size.width / _maxBars;
    for (int i = 0; i < _maxBars; i++) {
      final hasData = i < peaks.length;
      final p = hasData ? peaks[i].clamp(0.02, 1.0) : 0.03;
      final h = (p * (size.height - 10)).clamp(3.0, size.height - 10);
      final rect = Rect.fromLTWH(i * barW + barW * 0.22, mid - h / 2, barW * 0.56, h);
      canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(2)), hasData ? live : idle);
    }
    canvas.drawLine(Offset(0, mid), Offset(size.width, mid), Paint()..color = Colors.redAccent.withValues(alpha: 0.25)..strokeWidth = 1);
  }

  @override
  bool shouldRepaint(PcmWavePainter oldDelegate) => false;
}
