import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Illustrations drawn by [LandscapePainter].
enum Landscape {
  /// An alpine lake with pines on both shores.
  lake,

  /// A desert valley at sunset.
  valley,

  /// A snow-covered peak.
  peak,
}

/// Vector scenery keeps the postcards sharp at any preview scale.
class LandscapePainter extends CustomPainter {
  /// Creates a painter for a single [Landscape].
  const LandscapePainter(this.scene);

  /// The [Landscape] to paint on the postcard.
  final Landscape scene;

  @override
  void paint(Canvas canvas, Size size) {
    final lake = scene == Landscape.lake;
    final valley = scene == Landscape.valley;
    final sky = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: lake
          ? const [Color(0xff70c9d6), Color(0xfffff1cb)]
          : valley
              ? const [Color(0xffff9971), Color(0xffffde9b)]
              : const [Color(0xff9691da), Color(0xffffc3b0)],
    );
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..shader = sky.createShader(rect));

    // Extend the edges of a 100 × 100 illustration for wide or tall cards
    // without stretching the mountain peaks or the sun.
    final width = math.min(size.width, size.height * 2.5);
    final height = math.min(size.height, size.width * 1.6);
    Offset point(double x, double y) => Offset(
          x == 0 ? 0 : size.width - width + x * width / 100,
          y == 100 ? size.height : size.height / 2 + (y - 50) * height / 100,
        );
    canvas.drawCircle(point(valley ? 35 : 72, 25), size.shortestSide * .105,
        Paint()..color = const Color(0xfffff4d0));

    void layer(int color, List<double> xy) {
      final path = Path()
        ..addPolygon([
          for (int i = 0; i < xy.length; i += 2) point(xy[i], xy[i + 1]),
        ], true);
      canvas.drawPath(path, Paint()..color = Color(color));
    }

    switch (scene) {
      case Landscape.lake:
        layer(0xff73a4ac,
            [0, 40, 20, 23, 45, 50, 89, 19, 100, 26, 100, 70, 0, 70]);
        layer(0xff38748a,
            [0, 53, 26, 28, 29, 29, 41, 12, 49, 24, 53, 23, 82, 57, 0, 65]);
        layer(0xff5898a7, [41, 12, 49, 24, 53, 23, 82, 57, 65, 53, 45, 34]);
        layer(0xfffff8e7,
            [16, 38, 26, 28, 29, 29, 41, 12, 37, 24, 28, 36, 27, 32]);
        layer(0xfffff8e7,
            [36, 24, 41, 12, 49, 24, 53, 23, 60, 32, 52, 27, 49, 30, 42, 20]);
        layer(0xff246072, [0, 40, 38, 58, 65, 53, 100, 32, 100, 75, 0, 75]);
        layer(0xff2eafab, [0, 57, 100, 57, 100, 100, 0, 100]);
        layer(0xff8cd7c9, [5, 58, 94, 58, 41, 60, 76, 62, 33, 63, 54, 60]);
        layer(0xff15515a, [100, 48, 77, 59, 71, 66, 100, 65]);
        layer(0xff0f4048, [0, 50, 14, 63, 35, 67, 52, 74, 0, 77]);
        for (final x in [9.0, 16.0, 21.0, 29.0, 84.0, 90.0, 94.0]) {
          final y = x < 50 ? 64 + x / 5 : 63.0;
          layer(0xff0f4048, [x - 3, y, x, y - 10 - x % 8, x + 3, y]);
        }
        break;
      case Landscape.valley:
        layer(0xffe78756,
            [0, 46, 26, 49, 28, 40, 39, 40, 42, 50, 100, 47, 100, 90, 0, 90]);
        layer(
            0xffc65339, [0, 20, 13, 20, 14, 26, 19, 26, 21, 43, 36, 61, 0, 74]);
        layer(0xffc65339, [0, 62, 100, 57, 100, 100, 0, 100]);
        layer(0xffc65339, [49, 62, 64, 42, 65, 19, 77, 19, 78, 35, 100, 74]);
        layer(0xffc65339,
            [75, 40, 81, 33, 82, 27, 84, 27, 85, 43, 100, 56, 100, 77]);
        layer(0xff903738, [65, 19, 70, 24, 69, 43, 76, 59, 51, 61, 64, 42]);
        layer(0xffffaf69,
            [26, 65, 97, 63, 62, 69, 78, 80, 31, 100, 0, 91, 63, 79, 54, 68]);
        layer(0xff802f34, [0, 41, 10, 54, 44, 71, 23, 80, 0, 87]);
        layer(0xff652e38, [100, 50, 84, 65, 61, 72, 100, 92]);
        break;
      case Landscape.peak:
        layer(0xffb185b5,
            [0, 36, 23, 49, 45, 56, 85, 39, 100, 41, 100, 100, 0, 100]);
        layer(0xff5d5ba0,
            [0, 68, 28, 39, 43, 16, 53, 16, 70, 42, 100, 67, 100, 100, 0, 100]);
        layer(0xff8476bc, [53, 16, 70, 42, 100, 67, 66, 61, 51, 30]);
        layer(0xffffe7e0,
            [28, 39, 43, 16, 53, 16, 48, 24, 46, 36, 44, 28, 33, 43, 37, 32]);
        layer(0xffffe7e0, [47, 23, 53, 16, 69, 41, 56, 29, 54, 33]);
        layer(0xff48447f,
            [0, 44, 32, 60, 46, 63, 77, 53, 100, 51, 100, 100, 0, 100]);
        layer(0xff373566, [0, 56, 39, 72, 73, 66, 100, 47, 100, 100, 0, 100]);
        break;
    }
  }

  @override
  bool shouldRepaint(LandscapePainter oldDelegate) =>
      oldDelegate.scene != scene;
}
