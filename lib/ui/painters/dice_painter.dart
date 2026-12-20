import 'package:flutter/material.dart';

import '../../theme/game_theme.dart';

/// A rounded 3D-style die face. The theme decides the material.
class DiceFacePainter extends CustomPainter {
  DiceFacePainter({required this.value, required this.style});

  final int value;
  final DiceStyle style;

  static const Map<int, List<Offset>> _pips = {
    1: [Offset(0.5, 0.5)],
    2: [Offset(0.27, 0.27), Offset(0.73, 0.73)],
    3: [Offset(0.27, 0.27), Offset(0.5, 0.5), Offset(0.73, 0.73)],
    4: [Offset(0.27, 0.27), Offset(0.73, 0.27), Offset(0.27, 0.73), Offset(0.73, 0.73)],
    5: [Offset(0.27, 0.27), Offset(0.73, 0.27), Offset(0.5, 0.5), Offset(0.27, 0.73), Offset(0.73, 0.73)],
    6: [
      Offset(0.27, 0.25),
      Offset(0.73, 0.25),
      Offset(0.27, 0.5),
      Offset(0.73, 0.5),
      Offset(0.27, 0.75),
      Offset(0.73, 0.75),
    ],
  };

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(s * 0.5, s * 0.95), width: s * 0.8, height: s * 0.1),
      Paint()..color = const Color(0x33000000),
    );
    final face = Rect.fromLTWH(s * 0.04, s * 0.02, s * 0.92, s * 0.86);
    final radius = Radius.circular(s * 0.2);
    final side = RRect.fromRectAndRadius(face.shift(Offset(0, s * 0.06)), radius);
    final top = RRect.fromRectAndRadius(face, radius);

    late Color sideColor;
    late Gradient gradient;
    late Color pip;
    Color? edge;
    switch (style) {
      case DiceStyle.candy:
        sideColor = const Color(0xFFE48DB0);
        gradient = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFFFFF), Color(0xFFFFE0EE)],
        );
        pip = const Color(0xFFFF5C9A);
      case DiceStyle.neon:
        sideColor = const Color(0xFF0A1F3A);
        gradient = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1B1450), Color(0xFF0D0A2C)],
        );
        pip = const Color(0xFF00E5FF);
        edge = const Color(0xFF00E5FF);
      case DiceStyle.stone:
        sideColor = const Color(0xFF8E7B52);
        gradient = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFE2D3A6), Color(0xFFB9A67A)],
        );
        pip = const Color(0xFF4E3B1F);
    }

    if (edge != null) {
      canvas.drawRRect(
        top,
        Paint()
          ..color = edge.withValues(alpha: 0.6)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.06),
      );
    }
    canvas.drawRRect(side, Paint()..color = sideColor);
    canvas.drawRRect(top, Paint()..shader = gradient.createShader(face));
    canvas.drawRRect(
      top,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.025
        ..color = edge ?? Colors.black.withValues(alpha: 0.18),
    );

    final r = s * 0.075;
    for (final p in _pips[value.clamp(1, 6).toInt()]!) {
      final c = Offset(face.left + p.dx * face.width, face.top + p.dy * face.height);
      if (style == DiceStyle.neon) {
        canvas.drawCircle(
          c,
          r * 1.5,
          Paint()
            ..color = pip.withValues(alpha: 0.7)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.04),
        );
      }
      canvas.drawCircle(c, r, Paint()..color = pip);
      if (style == DiceStyle.stone) {
        canvas.drawCircle(c.translate(-r * 0.25, -r * 0.25), r * 0.45, Paint()..color = const Color(0x33000000));
      } else if (style == DiceStyle.candy) {
        canvas.drawCircle(c.translate(-r * 0.3, -r * 0.3), r * 0.3, Paint()..color = const Color(0x66FFFFFF));
      }
    }
  }

  @override
  bool shouldRepaint(DiceFacePainter old) => old.value != value || old.style != style;
}
