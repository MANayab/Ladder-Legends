import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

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

/// Ladder geometry shared by the shadow pass and the drawing pass (pixels).
class _LadderGeo {
  _LadderGeo(int base, int top, double cell) {
    final a0 = SnakeGeometry.centerOf(base) * cell;
    final b0 = SnakeGeometry.centerOf(top) * cell;
    final d0 = b0 - a0;
    final l0 = d0.distance;
    u = l0 == 0 ? const Offset(0, -1) : d0 / l0;
    n = Offset(-u.dy, u.dx);
    a = a0 - u * (cell * 0.12);
    b = b0 + u * (cell * 0.12);
    len = (b - a).distance;
    half = cell * 0.14;
  }

  late final Offset u;
  late final Offset n;
  late final Offset a;
  late final Offset b;
  late final double len;
  late final double half;

  int rungCount(double cell) => math.max(2, (len / (cell * 0.38)).floor());
}

void _seg(Canvas canvas, Offset p, Offset q, Color color, double width) {
  canvas.drawLine(
    p,
    q,
    Paint()
      ..color = color
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round,
  );
}

double _snakeWidth(double cell, int i, int n) => cell * 0.30 * (1 - 0.72 * (i / (n - 1)));

/// Layer 2: ladders and snakes with soft cast shadows. Numbers are drawn above this layer.
class BoardArtPainter extends CustomPainter {
  BoardArtPainter({required this.theme, required this.layout});

  final GameTheme theme;
  final BoardLayout layout;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 10;
    final snakes = snakeSpecsFor(layout);
    _castShadows(canvas, snakes, cell);
    layout.ladders.forEach((base, top) => _ladder(canvas, base, top, cell));
    for (final s in snakes) {
      _snake(canvas, s, cell);
    }
  }

  void _castShadows(Canvas canvas, List<SnakeSpec> snakes, double cell) {
    final shift = Offset(cell * 0.05, cell * 0.08);
    canvas.saveLayer(
      Rect.fromLTWH(0, 0, cell * 10, cell * 10).inflate(cell),
      Paint()
        ..color = const Color(0x59000000)
        ..imageFilter = ImageFilter.blur(sigmaX: cell * 0.05, sigmaY: cell * 0.05),
    );
    const ink = Color(0xFF000000);
    layout.ladders.forEach((base, top) {
      final g = _LadderGeo(base, top, cell);
      for (final side in const [1.0, -1.0]) {
        _seg(canvas, g.a + g.n * g.half * side + shift, g.b + g.n * g.half * side + shift, ink, cell * 0.1);
      }
      final count = g.rungCount(cell);
      for (var i = 1; i <= count; i++) {
        final p = g.a + (g.b - g.a) * (i / (count + 1)) + shift;
        _seg(canvas, p + g.n * g.half, p - g.n * g.half, ink, cell * 0.065);
      }
    });
    for (final s in snakes) {
      final pts = [for (final p in SnakeGeometry.build(s.head, s.tail, s.index, samples: 40)) p * cell + shift];
      for (var i = pts.length - 1; i > 0; i--) {
        _seg(canvas, pts[i], pts[i - 1], ink, _snakeWidth(cell, i, pts.length) + cell * 0.05);
      }
    }
    canvas.restore();
  }

  void _ladder(Canvas canvas, int base, int top, double cell) {
    final g = _LadderGeo(base, top, cell);
    final style = theme.ladderStyle;
    final rail = theme.ladderRail;
    final rung = theme.ladderRung;
    final railDark = Color.lerp(rail, Colors.black, 0.5)!;
    final railLight = Color.lerp(rail, Colors.white, 0.4)!;
    final rungDark = Color.lerp(rung, Colors.black, 0.5)!;
    final rungLight = Color.lerp(rung, Colors.white, 0.45)!;
    final railW = cell * 0.075;
    final rungW = cell * 0.052;
    final lift = Offset(-cell * 0.012, -cell * 0.016);
    final count = g.rungCount(cell);

    if (style == LadderStyle.crystal) {
      final glow = Paint()
        ..color = rail.withValues(alpha: 0.5)
        ..strokeCap = StrokeCap.round
        ..strokeWidth = railW * 2.6
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, cell * 0.09);
      for (final side in const [1.0, -1.0]) {
        canvas.drawLine(g.a + g.n * g.half * side, g.b + g.n * g.half * side, glow);
      }
    }

    // Rungs first, so the rails overlap their ends and give some depth.
    for (var i = 1; i <= count; i++) {
      final p = g.a + (g.b - g.a) * (i / (count + 1));
      final p1 = p + g.n * g.half;
      final p2 = p - g.n * g.half;
      _seg(canvas, p1, p2, rungDark, rungW * 1.5);
      _seg(canvas, p1, p2, rung, rungW);
      _seg(canvas, p1 + lift, p2 + lift, rungLight, rungW * 0.32);
    }
    for (final side in const [1.0, -1.0]) {
      final s = g.a + g.n * g.half * side;
      final e = g.b + g.n * g.half * side;
      _seg(canvas, s, e, railDark, railW * 1.35);
      _seg(canvas, s, e, rail, railW);
      _seg(canvas, s + lift, e + lift, railLight, railW * 0.32);
    }

    switch (style) {
      case LadderStyle.wood:
        final peg = Paint()..color = const Color(0xFFB4BCC6);
        final pegEdge = Paint()..color = const Color(0xFF4A4F57);
        for (var i = 1; i <= count; i++) {
          final p = g.a + (g.b - g.a) * (i / (count + 1));
          for (final side in const [1.0, -1.0]) {
            final c = p + g.n * g.half * side;
            canvas.drawCircle(c, railW * 0.26, pegEdge);
            canvas.drawCircle(c, railW * 0.18, peg);
          }
        }
        for (final side in const [1.0, -1.0]) {
          for (final t in const [0.22, 0.58, 0.83]) {
            final c = g.a + (g.b - g.a) * t + g.n * g.half * side;
            canvas.drawCircle(c, railW * 0.13, Paint()..color = railDark);
          }
        }
      case LadderStyle.vine:
        final leaf = Paint()..color = theme.ladderAccent;
        final leafEdge = Paint()..color = Color.lerp(theme.ladderAccent, Colors.black, 0.45)!;
        final angle = math.atan2(g.u.dy, g.u.dx);
        for (var i = 0; i <= count * 2; i++) {
          final p = g.a + (g.b - g.a) * (i / (count * 2));
          final side = i.isEven ? 1.0 : -1.0;
          final c = p + g.n * side * (g.half + railW * 0.5);
          canvas.save();
          canvas.translate(c.dx, c.dy);
          canvas.rotate(angle + side * 0.9);
          final r = Rect.fromCenter(center: Offset.zero, width: cell * 0.2, height: cell * 0.09);
          canvas.drawOval(r.inflate(cell * 0.01), leafEdge);
          canvas.drawOval(r, leaf);
          canvas.restore();
        }
        for (var i = 1; i <= count; i++) {
          final p = g.a + (g.b - g.a) * (i / (count + 1));
          for (final side in const [1.0, -1.0]) {
            final c = p + g.n * g.half * side;
            _seg(canvas, c - g.u * railW * 0.45, c + g.u * railW * 0.45, theme.ladderAccent, railW * 0.55);
          }
        }
      case LadderStyle.crystal:
        for (var i = 1; i <= 3; i++) {
          final p = g.a + (g.b - g.a) * (i / 4) + g.n * (g.half * (i.isEven ? 1.0 : -1.0));
          canvas.drawPath(starPath(p, cell * 0.09, cell * 0.028, points: 4), Paint()..color = theme.ladderAccent);
        }
    }
  }

  void _snake(Canvas canvas, SnakeSpec s, double cell) {
    final pts = [for (final p in SnakeGeometry.build(s.head, s.tail, s.index, samples: 40)) p * cell];
    final n = pts.length;
    final pal = theme.snakes[s.index % theme.snakes.length];
    final base = pal.body;
    final outlineC = Color.lerp(base, Colors.black, 0.55)!;
    final shadeC = Color.lerp(base, Colors.black, 0.18)!;
    final lightC = Color.lerp(base, Colors.white, 0.22)!;
    final glintC = Color.lerp(base, Colors.white, 0.75)!;
    final patternC = Color.lerp(pal.pattern, Colors.black, 0.05)!;
    final lift = Offset(-cell * 0.018, -cell * 0.024);

    void pass(Color color, {double scale = 1, double extra = 0, Offset shift = Offset.zero, MaskFilter? blur}) {
      final paint = Paint()
        ..color = color
        ..strokeCap = StrokeCap.round
        ..maskFilter = blur;
      for (var i = n - 1; i > 0; i--) {
        paint.strokeWidth = _snakeWidth(cell, i, n) * scale + extra;
        canvas.drawLine(pts[i] + shift, pts[i - 1] + shift, paint);
      }
    }

    if (theme.glow) {
      pass(base.withValues(alpha: 0.45), extra: cell * 0.12, blur: MaskFilter.blur(BlurStyle.normal, cell * 0.1));
    }
    pass(outlineC, extra: cell * 0.045);
    pass(shadeC);
    pass(lightC, scale: 0.74, shift: lift * 0.6);

    switch (s.species) {
      case SnakeSpecies.zig:
        for (var i = n - 1; i > 2; i--) {
          if ((i ~/ 3).isOdd) {
            _seg(canvas, pts[i], pts[i - 1], patternC, _snakeWidth(cell, i, n) * 0.8);
          }
        }
      case SnakeSpecies.zap:
        for (var i = 3; i < n - 2; i += 4) {
          final w = _snakeWidth(cell, i, n);
          canvas.drawCircle(pts[i], w * 0.27, Paint()..color = patternC);
          canvas.drawCircle(pts[i] + lift * 0.3, w * 0.12, Paint()..color = Color.lerp(patternC, Colors.white, 0.5)!);
        }
      case SnakeSpecies.mellow:
        for (var i = 3; i < n - 2; i += 4) {
          final r = _snakeWidth(cell, i, n) * 0.36;
          final c = pts[i];
          final diamond = Path()
            ..moveTo(c.dx, c.dy - r)
            ..lineTo(c.dx + r, c.dy)
            ..lineTo(c.dx, c.dy + r)
            ..lineTo(c.dx - r, c.dy)
            ..close();
          canvas.drawPath(diamond, Paint()..color = patternC);
        }
      case SnakeSpecies.gloom:
        for (var i = 3; i < n - 2; i += 3) {
          final dir = pts[i - 1] - pts[i + 1];
          if (dir.distance == 0) continue;
          final u = dir / dir.distance;
          final nn = Offset(-u.dy, u.dx);
          final w = _snakeWidth(cell, i, n);
          _seg(canvas, pts[i] + nn * w * 0.4, pts[i] - nn * w * 0.4, patternC, cell * 0.04);
        }
    }

    pass(glintC, scale: 0.12, shift: lift * 1.3);

    // Friendly head, drawn facing the direction of travel.
    final dir = pts[0] - pts[1];
    final angle = math.atan2(dir.dy, dir.dx);
    final hr = cell * 0.19;
    canvas.save();
    canvas.translate(pts[0].dx, pts[0].dy);
    canvas.rotate(angle);

    const tongueColor = Color(0xFFE53935);
    final tipX = hr * 1.95;
    _seg(canvas, Offset(hr * 0.9, 0), Offset(tipX, 0), tongueColor, hr * 0.15);
    _seg(canvas, Offset(tipX, 0), Offset(tipX + hr * 0.3, hr * 0.28), tongueColor, hr * 0.12);
    _seg(canvas, Offset(tipX, 0), Offset(tipX + hr * 0.3, -hr * 0.28), tongueColor, hr * 0.12);

    final headRect = Rect.fromCenter(center: Offset(hr * 0.15, 0), width: hr * 2.5, height: hr * 2.0);
    canvas.drawOval(headRect.inflate(cell * 0.022), Paint()..color = outlineC);
    canvas.drawOval(headRect, Paint()..color = shadeC);
    canvas.drawOval(headRect.deflate(hr * 0.12).shift(Offset(-hr * 0.06, -hr * 0.1)), Paint()..color = lightC);

    for (final side in const [-1.0, 1.0]) {
      final e = Offset(hr * 0.38, side * hr * 0.52);
      canvas.drawCircle(e, hr * 0.46, Paint()..color = outlineC);
      canvas.drawCircle(e, hr * 0.39, Paint()..color = Colors.white);
      canvas.drawCircle(e + Offset(hr * 0.09, 0), hr * 0.21, Paint()..color = const Color(0xFF2B1B3D));
      canvas.drawCircle(e + Offset(hr * 0.02, -hr * 0.09), hr * 0.07, Paint()..color = Colors.white);
      canvas.drawCircle(
        Offset(-hr * 0.15, side * hr * 0.82),
        hr * 0.15,
        Paint()..color = const Color(0xFFFF8FA3),
      );
    }
    for (final side in const [-1.0, 1.0]) {
      canvas.drawCircle(Offset(hr * 1.05, side * hr * 0.2), hr * 0.06, Paint()..color = outlineC);
    }
    canvas.restore();

    // Tiny tail tip.
    canvas.drawCircle(pts[n - 1], _snakeWidth(cell, n - 1, n) * 0.6, Paint()..color = patternC);
  }

  @override
  bool shouldRepaint(BoardArtPainter old) => old.theme.id != theme.id || !identical(old.layout, layout);
}
