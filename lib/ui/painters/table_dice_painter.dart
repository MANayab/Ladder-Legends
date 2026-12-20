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

  static const _vertices = <Offset>[
    Offset(-1, -1), Offset(1, -1), Offset(1, 1), Offset(-1, 1),
    Offset(-1, -1), Offset(1, -1), Offset(1, 1), Offset(-1, 1),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height) * 0.37;
    final center = Offset(size.width * 0.5, size.height * 0.43);
    final depth = s * 0.62;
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
    _face(canvas, left, Color.lerp(theme.tileA, theme.frameB, 0.12)!, theme.numberFg, _opposite(value));
    _face(canvas, right, Color.lerp(theme.tileA, theme.frameB, 0.30)!, theme.numberFg, _adjacent(value));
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

  int _opposite(int n) => 7 - n;
  int _adjacent(int n) => n == 6 ? 2 : (n == 1 ? 5 : 6);

  void _face(Canvas canvas, List<Offset> points, Color color, Color pipColor, int pips) {
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) { path.lineTo(p.dx, p.dy); }
    path.close();
    canvas.drawPath(path, Paint()..shader = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
      colors: [Color.lerp(color, Colors.white, 0.12)!, color, Color.lerp(color, Colors.black, 0.16)!])
      .createShader(path.getBounds()));
    final bounds = path.getBounds();
    final positions = <Offset>[
      Offset(bounds.left + bounds.width * 0.27, bounds.top + bounds.height * 0.27),
      Offset(bounds.center.dx, bounds.center.dy),
      Offset(bounds.right - bounds.width * 0.27, bounds.bottom - bounds.height * 0.27),
      Offset(bounds.right - bounds.width * 0.27, bounds.top + bounds.height * 0.27),
      Offset(bounds.left + bounds.width * 0.27, bounds.bottom - bounds.height * 0.27),
      Offset(bounds.center.dx, bounds.top + bounds.height * 0.27),
      Offset(bounds.center.dx, bounds.bottom - bounds.height * 0.27),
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
