import 'dart:math' as math;
import 'dart:ui';

/// A star (or maple-leaf-like) polygon.
Path starPath(Offset center, double outer, double inner, {int points = 5, double rotation = -math.pi / 2}) {
  final path = Path();
  for (var i = 0; i < points * 2; i++) {
    final r = i.isEven ? outer : inner;
    final a = rotation + i * math.pi / points;
    final x = center.dx + math.cos(a) * r;
    final y = center.dy + math.sin(a) * r;
    if (i == 0) {
      path.moveTo(x, y);
    } else {
      path.lineTo(x, y);
    }
  }
  path.close();
  return path;
}
