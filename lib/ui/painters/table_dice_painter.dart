import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../theme/game_theme.dart';

/// Static, perspective-projected six-sided die for the Phase 1 table composition.
/// It never rolls or selects a result; the game engine remains authoritative.
class TableDicePainter extends CustomPainter {
  const TableDicePainter({required this.theme, required this.value, required this.reduceEffects});

  final GameTheme theme;
  final int value;
  final bool reduceEffects;

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height) * 0.37;
    final center = Offset(size.width * 0.5, size.height * 0.43);
    final top = [Offset(center.dx - s, center.dy - s), Offset(center.dx, center.dy - s * 1.42),
      Offset(center.dx + s, center.dy - s), Offset(center.dx, center.dy - s * 0.58)];
    final left = [Offset(center.dx - s, center.dy - s), Offset(center.dx, center.dy - s * 0.58),
      Offset(center.dx, center.dy + s * 0.82), Offset(center.dx - s, center.dy + s * 0.22)];
    final right = [Offset(center.dx, center.dy - s * 0.58), Offset(center.dx + s, center.dy - s),
      Offset(center.dx + s, center.dy + s * 0.22), Offset(center.dx, center.dy + s * 0.82)];

    if (!reduceEffects) {
      canvas.drawOval(Rect.fromCenter(center: Offset(center.dx, center.dy + s * 1.05),
        width: s * 3.0, height: s * 0.62),
        Paint()..color = Colors.black.withValues(alpha: 0.30)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
    } else {
      canvas.drawOval(Rect.fromCenter(center: Offset(center.dx, center.dy + s * 1.05),
        width: s * 2.5, height: s * 0.38), Paint()..color = Colors.black.withValues(alpha: 0.22));
    }
    _face(canvas, top, Color.lerp(theme.tileA, Colors.white, 0.58)!, Colors.white, value);
    final sides = _visibleSides(value);
    _face(canvas, left, Color.lerp(theme.tileA, theme.frameB, 0.12)!, theme.numberFg, sides.$1);
    _face(canvas, right, Color.lerp(theme.tileA, theme.frameB, 0.30)!, theme.numberFg, sides.$2);
    final outline = Paint()..style = PaintingStyle.stroke..strokeWidth = math.max(1.0, s * 0.055)
      ..color = theme.inlay.withValues(alpha: 0.9)..strokeJoin = StrokeJoin.round;
    for (final face in [top, left, right]) {
      final path = Path()..moveTo(face.first.dx, face.first.dy);
      for (final p in face.skip(1)) { path.lineTo(p.dx, p.dy); }
      path.close();
      canvas.drawPath(path, outline);
    }
    // Brass glint on the upper edge.
    final glint = Paint()..color = Colors.white.withValues(alpha: 0.75)..strokeWidth = math.max(1.0, s * 0.035)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(top[0], top[1], glint);
  }

  (int, int) _visibleSides(int top) => switch (top) {
    1 => (2, 3), 2 => (1, 3), 3 => (1, 2),
    4 => (5, 6), 5 => (4, 6), _ => (4, 5),
  };

  void _face(Canvas canvas, List<Offset> points, Color color, Color pipColor, int pips) {
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) { path.lineTo(p.dx, p.dy); }
    path.close();
    canvas.drawPath(path, Paint()..shader = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
      colors: [Color.lerp(color, Colors.white, 0.12)!, color, Color.lerp(color, Colors.black, 0.16)!])
      .createShader(path.getBounds()));
    final bounds = path.getBounds();
    Offset project(double u, double v) =>
      points[0] * ((1 - u) * (1 - v)) +
      points[1] * (u * (1 - v)) +
      points[2] * (u * v) +
      points[3] * ((1 - u) * v);
    final positions = <Offset>[
      project(0.27, 0.27), project(0.50, 0.50), project(0.73, 0.73),
      project(0.73, 0.27), project(0.27, 0.73),
      project(0.50, 0.27), project(0.50, 0.73),
    ];
    final mapping = switch (pips) {
      1 => [1], 2 => [0, 2], 3 => [0, 1, 2], 4 => [0, 2, 3, 4],
      5 => [0, 1, 2, 3, 4], _ => [0, 1, 2, 3, 4, 5, 6],
    };
    final pip = Paint()..color = pipColor..style = PaintingStyle.fill;
    for (final index in mapping) {
      canvas.drawCircle(positions[index], math.max(1.3, bounds.width * 0.045), pip);
    }
  }

  @override
  bool shouldRepaint(TableDicePainter old) => old.theme.id != theme.id || old.value != value ||
    old.reduceEffects != reduceEffects;
}
