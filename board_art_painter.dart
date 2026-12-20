import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../logic/board_geometry.dart';
import '../../models/board_layout.dart';
import '../../theme/game_theme.dart';
import 'shapes.dart';

/// One snake of a layout. [index] decides its species, colours and wiggle.
class SnakeSpec {
  const SnakeSpec({required this.head, required this.tail, required this.index});

  final int head;
  final int tail;
  final int index;

  SnakeSpecies get species => SnakeSpecies.values[index % SnakeSpecies.values.length];
}

/// Snakes sorted by head square, so painters and animations agree on indexes.
List<SnakeSpec> snakeSpecsFor(BoardLayout layout) {
  final heads = layout.snakes.keys.toList()..sort();
  return [
    for (var i = 0; i < heads.length; i++) SnakeSpec(head: heads[i], tail: layout.snakes[heads[i]]!, index: i),
  ];
}

/// Geometry in "cell units" (1.0 = one square), x to the right, y downwards.
class SnakeGeometry {
  SnakeGeometry._();

  static Offset centerOf(int square) {
    final c = BoardGeometry.cellOf(square);
    return Offset(c.col + 0.5, 9 - c.row + 0.5);
  }

  /// Points from the head (index 0) to the tail (last) along a smooth wave.
  static List<Offset> build(int head, int tail, int index, {int samples = 36}) {
    final a = centerOf(head);
    final b = centerOf(tail);
    final d = b - a;
    final len = d.distance;
    final n = len == 0 ? Offset.zero : Offset(-d.dy / len, d.dx / len);
    final waves = math.max(2, (len * 0.55).round());
    final sign = index.isEven ? 1.0 : -1.0;
    final pts = <Offset>[];
    for (var i = 0; i <= samples; i++) {
      final t = i / samples;
      final env = math.sqrt(math.sin(math.pi * t));
      final off = math.sin(t * waves * math.pi) * 0.32 * env * sign;
      pts.add(a + d * t + n * off);
    }
    return pts;
  }

  static Offset pointAt(List<Offset> pts, double t) {
    final f = (t < 0 ? 0.0 : (t > 1 ? 1.0 : t)) * (pts.length - 1);
    final i = f.floor();
    if (i >= pts.length - 1) return pts.last;
    return Offset.lerp(pts[i], pts[i + 1], f - i)!;
  }
}

/// Ladders and snakes drawn over the tile grid.
class BoardArtPainter extends CustomPainter {
  BoardArtPainter({required this.theme, required this.layout});

  final GameTheme theme;
  final BoardLayout layout;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 10;
    layout.ladders.forEach((base, top) => _ladder(canvas, base, top, cell));
    for (final s in snakeSpecsFor(layout)) {
      _snake(canvas, s, cell);
    }
  }

  void _ladder(Canvas canvas, int base, int top, double cell) {
    final a = SnakeGeometry.centerOf(base) * cell;
    final b = SnakeGeometry.centerOf(top) * cell;
    final d = b - a;
    final len = d.distance;
    if (len < 1) return;
    final u = d / len;
    final n = Offset(-u.dy, u.dx);
    final half = cell * 0.17;
    final railW = cell * 0.075;
    final style = theme.ladderStyle;

    final shadow = Paint()
      ..color = const Color(0x33000000)
      ..strokeWidth = railW * 1.2
      ..strokeCap = StrokeCap.round;
    final so = Offset(cell * 0.03, cell * 0.05);
    canvas.drawLine(a + n * half + so, b + n * half + so, shadow);
    canvas.drawLine(a - n * half + so, b - n * half + so, shadow);

    if (style == LadderStyle.crystal) {
      final glow = Paint()
        ..color = theme.ladderRail.withValues(alpha: 0.55)
        ..strokeWidth = railW * 2.4
        ..strokeCap = StrokeCap.round
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, cell * 0.09);
      canvas.drawLine(a + n * half, b + n * half, glow);
      canvas.drawLine(a - n * half, b - n * half, glow);
    }

    final rung = Paint()
      ..color = theme.ladderRung
      ..strokeWidth = railW * 0.8
      ..strokeCap = StrokeCap.round;
    final count = math.max(2, (len / (cell * 0.42)).floor());
    for (var i = 1; i <= count; i++) {
      final p = a + d * (i / (count + 1));
      canvas.drawLine(p + n * half, p - n * half, rung);
    }
    final rail = Paint()
      ..color = theme.ladderRail
      ..strokeWidth = railW
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(a + n * half, b + n * half, rail);
    canvas.drawLine(a - n * half, b - n * half, rail);

    switch (style) {
      case LadderStyle.wood:
        final hi = Paint()
          ..color = const Color(0x55FFFFFF)
          ..strokeWidth = railW * 0.25
          ..strokeCap = StrokeCap.round;
        final shift = n * (railW * 0.2);
        canvas.drawLine(a + n * half - shift, b + n * half - shift, hi);
        canvas.drawLine(a - n * half - shift, b - n * half - shift, hi);
        final nail = Paint()..color = const Color(0x66000000);
        for (var i = 1; i <= count; i++) {
          final p = a + d * (i / (count + 1));
          canvas.drawCircle(p + n * half, railW * 0.18, nail);
          canvas.drawCircle(p - n * half, railW * 0.18, nail);
        }
      case LadderStyle.vine:
        final leaf = Paint()..color = theme.ladderAccent;
        final angle = math.atan2(u.dy, u.dx);
        for (var i = 0; i <= count * 2; i++) {
          final p = a + d * (i / (count * 2));
          final side = i.isEven ? 1.0 : -1.0;
          canvas.save();
          canvas.translate(p.dx + n.dx * side * (half + railW * 0.5), p.dy + n.dy * side * (half + railW * 0.5));
          canvas.rotate(angle + side * 0.9);
          canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: cell * 0.2, height: cell * 0.09), leaf);
          canvas.restore();
        }
      case LadderStyle.crystal:
        for (var i = 1; i <= 3; i++) {
          final p = a + d * (i / 4) + n * (half * (i.isEven ? 1.0 : -1.0));
          canvas.drawPath(starPath(p, cell * 0.08, cell * 0.025, points: 4), Paint()..color = theme.ladderAccent);
        }
    }
  }

  void _snake(Canvas canvas, SnakeSpec s, double cell) {
    final unit = SnakeGeometry.build(s.head, s.tail, s.index);
    final pts = [for (final p in unit) p * cell];
    final pal = theme.snakes[s.index % theme.snakes.length];
    double widthAt(int i) => cell * 0.34 * (1 - 0.68 * (i / (pts.length - 1)));

    if (theme.glow) {
      final glow = Paint()
        ..color = pal.body.withValues(alpha: 0.5)
        ..strokeCap = StrokeCap.round
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, cell * 0.12);
      for (var i = pts.length - 1; i > 0; i--) {
        glow.strokeWidth = widthAt(i) * 1.5;
        canvas.drawLine(pts[i], pts[i - 1], glow);
      }
    }

    final outline = Paint()
      ..color = const Color(0x66000000)
      ..strokeCap = StrokeCap.round;
    for (var i = pts.length - 1; i > 0; i--) {
      outline.strokeWidth = widthAt(i) + cell * 0.05;
      canvas.drawLine(pts[i], pts[i - 1], outline);
    }
    final body = Paint()
      ..color = pal.body
      ..strokeCap = StrokeCap.round;
    for (var i = pts.length - 1; i > 0; i--) {
      body.strokeWidth = widthAt(i);
      canvas.drawLine(pts[i], pts[i - 1], body);
    }

    // Pattern depends on the snake's species.
    final pattern = Paint()
      ..color = pal.pattern
      ..strokeCap = StrokeCap.round;
    switch (s.species) {
      case SnakeSpecies.zig:
        for (var i = pts.length - 1; i > 2; i--) {
          if ((i ~/ 3).isOdd) {
            pattern.strokeWidth = widthAt(i) * 0.9;
            canvas.drawLine(pts[i], pts[i - 1], pattern);
          }
        }
      case SnakeSpecies.zap:
        for (var i = 3; i < pts.length - 1; i += 4) {
          canvas.drawCircle(pts[i], widthAt(i) * 0.3, pattern);
        }
      case SnakeSpecies.mellow:
        for (var i = 3; i < pts.length - 1; i += 4) {
          final r = widthAt(i) * 0.34;
          final c = pts[i];
          final diamond = Path()
            ..moveTo(c.dx, c.dy - r)
            ..lineTo(c.dx + r, c.dy)
            ..lineTo(c.dx, c.dy + r)
            ..lineTo(c.dx - r, c.dy)
            ..close();
          canvas.drawPath(diamond, pattern);
        }
      case SnakeSpecies.gloom:
        final ring = Paint()
          ..color = pal.pattern.withValues(alpha: 0.75)
          ..strokeCap = StrokeCap.round;
        for (var i = 3; i < pts.length - 1; i += 3) {
          final dir = pts[i - 1] - pts[i + 1];
          if (dir.distance == 0) continue;
          final u = dir / dir.distance;
          final nn = Offset(-u.dy, u.dx);
          ring.strokeWidth = cell * 0.045;
          canvas.drawLine(pts[i] + nn * widthAt(i) * 0.42, pts[i] - nn * widthAt(i) * 0.42, ring);
        }
    }

    final shine = Paint()
      ..color = const Color(0x26FFFFFF)
      ..strokeCap = StrokeCap.round;
    for (var i = pts.length - 1; i > 0; i--) {
      shine.strokeWidth = widthAt(i) * 0.3;
      canvas.drawLine(pts[i], pts[i - 1], shine);
    }

    // Friendly head: big eyes and a forked tongue.
    final headPos = pts[0];
    final dir = pts[0] - pts[1];
    final dirN = dir.distance == 0 ? const Offset(0, 1) : dir / dir.distance;
    final perp = Offset(-dirN.dy, dirN.dx);
    final hr = cell * 0.2;
    final tongueBase = headPos + dirN * hr * 0.9;
    final tongue = Paint()
      ..color = const Color(0xFFE53935)
      ..strokeWidth = hr * 0.14
      ..strokeCap = StrokeCap.round;
    final tip = tongueBase + dirN * hr * 0.8;
    canvas.drawLine(tongueBase, tip, tongue);
    canvas.drawLine(tip, tip + dirN * hr * 0.3 + perp * hr * 0.28, tongue);
    canvas.drawLine(tip, tip + dirN * hr * 0.3 - perp * hr * 0.28, tongue);
    canvas.drawCircle(headPos + dirN * hr * 0.1, hr * 1.06, Paint()..color = const Color(0x66000000));
    canvas.drawCircle(headPos + dirN * hr * 0.1, hr, Paint()..color = pal.body);
    for (final side in const [-1.0, 1.0]) {
      final e = headPos + dirN * hr * 0.3 + perp * (side * hr * 0.52);
      canvas.drawCircle(e, hr * 0.4, Paint()..color = Colors.white);
      canvas.drawCircle(e + dirN * hr * 0.07, hr * 0.21, Paint()..color = const Color(0xFF2B1B3D));
      canvas.drawCircle(e + dirN * hr * 0.02 - perp * side * hr * 0.06, hr * 0.07, Paint()..color = Colors.white);
    }
    final cheek = Paint()..color = const Color(0x55FF6F91);
    canvas.drawCircle(headPos - dirN * hr * 0.2 + perp * hr * 0.8, hr * 0.18, cheek);
    canvas.drawCircle(headPos - dirN * hr * 0.2 - perp * hr * 0.8, hr * 0.18, cheek);
  }

  @override
  bool shouldRepaint(BoardArtPainter old) => old.theme.id != theme.id || !identical(old.layout, layout);
}
