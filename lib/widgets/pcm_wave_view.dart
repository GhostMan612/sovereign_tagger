// ============================================================
// As Above, So Below. As Within, So Without.
// The Future Dictates the Past and the Past is Always Present.
// ============================================================

import 'package:flutter/material.dart';
import 'pcm_wave_painter.dart';

class PcmWaveView extends StatelessWidget {
  final ValueNotifier<List<double>> bars;
  const PcmWaveView(this.bars, {super.key});

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        size: Size(MediaQuery.of(context).size.width - 52, 88),
        painter: PcmWavePainter(bars),
      ),
    );
  }
}
