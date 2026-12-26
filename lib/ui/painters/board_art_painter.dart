import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../logic/board_geometry.dart';
import '../../logic/adventure_rules.dart';
import '../../models/board_layout.dart';
import '../../theme/game_theme.dart';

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
  static List<Offset> build(
    int head,
    int tail,
    int index, {
    int samples = 36,
    double cellW = 1,
    double cellH = 1,
  }) {
    final aCell = centerOf(head);
    final bCell = centerOf(tail);
    final a = Offset(aCell.dx * cellW, aCell.dy * cellH);
    final b = Offset(bCell.dx * cellW, bCell.dy * cellH);
    final d = b - a;
    final len = d.distance;
    final n = len == 0 ? Offset.zero : Offset(-d.dy / len, d.dx / len);
    final waves = math.max(2, (len / math.min(cellW, cellH) * 0.55).round());
    final sign = index.isEven ? 1.0 : -1.0;
    final unit = math.min(cellW, cellH);
    final pts = <Offset>[];
    for (var i = 0; i <= samples; i++) {
      final t = i / samples;
      final env = math.sqrt(math.sin(math.pi * t));
      final off = math.sin(t * waves * math.pi) * unit * 0.32 * env * sign;
      final point = a + d * t + n * off;
      pts.add(Offset(point.dx / cellW, point.dy / cellH));
    }
    return pts;
  }

  static Offset pointAt(List<Offset> pts, double t) {
    final f = (t < 0 ? 0.0 : (t > 1 ? 1.0 : t)) * (pts.length - 1);
    final i = f.floor();
    if (i >= pts.length - 1) return pts.last;
    return Offset.lerp(pts[i], pts[i + 1], f - i)!;
  }

  /// Slim, head-to-tail taper shared by the painter and regression tests.
  static double bodyWidth(double unit, int sampleIndex, int sampleCount) {
    if (sampleCount < 2) return unit * 0.18;
    final t = (sampleIndex / (sampleCount - 1)).clamp(0.0, 1.0);
    return unit * 0.18 * (1 - 0.7 * t);
  }

  /// Evenly spaced positions for the transverse bands on every snake species.
  static List<int> bandSampleIndices(int sampleCount) => [
        for (var i = 4; i < sampleCount - 2; i += 4) i,
      ];
}

/// Ladder geometry shared by the shadow pass and the drawing pass (pixels).
class _LadderGeo {
  _LadderGeo(int base, int top, double cellW, double cellH) {
    final ac = SnakeGeometry.centerOf(base);
    final bc = SnakeGeometry.centerOf(top);
    final a0 = Offset(ac.dx * cellW, ac.dy * cellH);
    final b0 = Offset(bc.dx * cellW, bc.dy * cellH);
    final unit = math.min(cellW, cellH);
    final d0 = b0 - a0;
    final l0 = d0.distance;
    u = l0 == 0 ? const Offset(0, -1) : d0 / l0;
    n = Offset(-u.dy, u.dx);
    a = a0 - u * (unit * 0.1);
    b = b0 + u * (unit * 0.1);
    len = (b - a).distance;
    half = unit * 0.12;
  }

  late final Offset u;
  late final Offset n;
  late final Offset a;
  late final Offset b;
  late final double len;
  late final double half;

  int rungCount(double unit) => math.max(2, (len / (unit * 0.42)).floor());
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

/// Slim, tapering body: widest at the head, fine at the tail.
double _snakeWidth(double unit, int i, int n) => SnakeGeometry.bodyWidth(unit, i, n);

/// Layer 2: ladders and snakes with soft cast shadows. Numbers are drawn above this layer.
class BoardArtPainter extends CustomPainter {
  BoardArtPainter({required this.theme, required this.layout, this.adventure});

  final GameTheme theme;
  final BoardLayout layout;
  final AdventureBoard? adventure;

  @override
  void paint(Canvas canvas, Size size) {
    final cellW = size.width / 10;
    final cellH = size.height / 10;
    final unit = math.min(cellW, cellH);
    final snakes = snakeSpecsFor(layout);
    _castShadows(canvas, snakes, cellW, cellH, unit);
    layout.ladders.forEach((base, top) => _ladder(canvas, base, top, cellW, cellH, unit));
    for (final s in snakes) {
      _snake(canvas, s, cellW, cellH, unit);
    }
    if (adventure != null) _adventureMarkers(canvas, adventure!, cellW, cellH, unit);
  }

  void _adventureMarkers(Canvas canvas, AdventureBoard board, double cellW, double cellH, double unit) {
    final portalEntries = board.portals.entries.toList()..sort((a, b) => a.key.compareTo(b.key));
    final portalColors = <int, Color>{};
    for (var i = 0; i < portalEntries.length; i++) {
      final color = i.isEven ? const Color(0xFF8B5CF6) : const Color(0xFF38BDF8);
      portalColors[portalEntries[i].key] = color;
      portalColors[portalEntries[i].value] = color;
    }
    for (var square = 1; square <= 100; square++) {
      final type = board.typeAt(square);
      if (type == null) continue;
      final cell = BoardGeometry.cellOf(square);
      final center = Offset((cell.col + 0.78) * cellW, ((9 - cell.row) + 0.25) * cellH);
      final color = switch (type) {
        AdventureSquareType.checkpoint => const Color(0xFFF2B84B),
        AdventureSquareType.treasure => const Color(0xFF22A06B),
        AdventureSquareType.trap => const Color(0xFFDC5260),
        AdventureSquareType.portal => portalColors[square] ?? const Color(0xFF8B5CF6),
      };
      final glyph = switch (type) {
        AdventureSquareType.checkpoint => '⚑',
        AdventureSquareType.treasure => '◉',
        AdventureSquareType.trap => '!',
        AdventureSquareType.portal => board.portals.containsKey(square) ? 'A' : 'B',
      };
      canvas.drawCircle(center, unit * 0.17, Paint()..color = color.withValues(alpha: 0.18));
      if (type == AdventureSquareType.portal) {
        canvas.drawCircle(center, unit * 0.125, Paint()..style = PaintingStyle.stroke..strokeWidth = unit * 0.045..color = color);
        canvas.drawCircle(center, unit * 0.075, Paint()..style = PaintingStyle.stroke..strokeWidth = unit * 0.025..color = color.withValues(alpha: 0.85));
      } else {
        canvas.drawCircle(center, unit * 0.125, Paint()..color = color.withValues(alpha: 0.95));
      }
      final tp = TextPainter(
        text: TextSpan(text: glyph, style: TextStyle(color: Colors.white, fontSize: unit * 0.19, fontWeight: FontWeight.w900, height: 1)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
    }
  }

  void _castShadows(Canvas canvas, List<SnakeSpec> snakes, double cellW, double cellH, double unit) {
    final shift = Offset(unit * 0.04, unit * 0.07);
    canvas.saveLayer(
      Rect.fromLTWH(0, 0, cellW * 10, cellH * 10).inflate(unit),
      Paint()
        ..color = Color(theme.isDark ? 0x80000000 : 0x4D000000)
        ..imageFilter = ImageFilter.blur(sigmaX: unit * 0.045, sigmaY: unit * 0.045),
    );
    const ink = Color(0xFF000000);
    layout.ladders.forEach((base, top) {
      final g = _LadderGeo(base, top, cellW, cellH);
      for (final side in const [1.0, -1.0]) {
        _seg(canvas, g.a + g.n * g.half * side + shift, g.b + g.n * g.half * side + shift, ink, unit * 0.08);
      }
      final count = g.rungCount(unit);
      for (var i = 1; i <= count; i++) {
        final p = g.a + (g.b - g.a) * (i / (count + 1)) + shift;
        _seg(canvas, p + g.n * g.half, p - g.n * g.half, ink, unit * 0.055);
      }
    });
    for (final s in snakes) {
      final pts = [for (final p in SnakeGeometry.build(s.head, s.tail, s.index, samples: 40, cellW: cellW, cellH: cellH)) Offset(p.dx * cellW, p.dy * cellH) + shift];
      for (var i = pts.length - 1; i > 0; i--) {
        _seg(canvas, pts[i], pts[i - 1], ink, _snakeWidth(unit, i, pts.length) + unit * 0.04);
      }
    }
    canvas.restore();
  }

  void _ladder(Canvas canvas, int base, int top, double cellW, double cellH, double unit) {
    final g = _LadderGeo(base, top, cellW, cellH);
    final rail = theme.ladderRail;
    final rung = theme.ladderRung;
    final accent = theme.ladderAccent;
    final railDark = Color.lerp(rail, Colors.black, 0.5)!;
    final railMid = Color.lerp(rail, Colors.black, 0.22)!;
    final railLight = Color.lerp(rail, Colors.white, 0.42)!;
    final rungDark = Color.lerp(rung, Colors.black, 0.5)!;
    final rungLight = Color.lerp(rung, Colors.white, 0.45)!;
    final railW = unit * 0.062;
    final rungW = unit * 0.042;
    final lift = Offset(-unit * 0.01, -unit * 0.014);
    final count = g.rungCount(unit);

    // Rungs first so the rails overlap their ends.
    for (var i = 1; i <= count; i++) {
      final p = g.a + (g.b - g.a) * (i / (count + 1));
      final p1 = p + g.n * g.half;
      final p2 = p - g.n * g.half;
      if (theme.ladderStyle == LadderStyle.teak) {
        // Braided rope rungs have a small natural sag and a highlighted twist.
        final control = p + Offset(0, unit * 0.035);
        final rope = Path()
          ..moveTo(p1.dx, p1.dy)
          ..quadraticBezierTo(control.dx, control.dy, p2.dx, p2.dy);
        canvas.drawPath(rope, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = rungW * 1.8
          ..strokeCap = StrokeCap.round
          ..color = rungDark);
        canvas.drawPath(rope, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = rungW
          ..strokeCap = StrokeCap.round
          ..color = rung);
        final ropeHighlight = Path()
          ..moveTo(p1.dx, p1.dy - rungW * 0.22)
          ..quadraticBezierTo(control.dx, control.dy - rungW * 0.22, p2.dx, p2.dy - rungW * 0.22);
        canvas.drawPath(ropeHighlight, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = rungW * 0.24
          ..strokeCap = StrokeCap.round
          ..color = rungLight);
      } else {
        _seg(canvas, p1, p2, rungDark, rungW * 1.5);
        _seg(canvas, p1, p2, rung, rungW);
        _seg(canvas, p1 + lift, p2 + lift, rungLight, rungW * 0.3);
      }
    }
    for (final side in const [1.0, -1.0]) {
      final s = g.a + g.n * g.half * side;
      final e = g.b + g.n * g.half * side;
      _seg(canvas, s, e, railDark, railW * 1.35);
      _seg(canvas, s, e, rail, railW);
      _seg(canvas, s + lift, e + lift, railLight, railW * 0.3);
      if (theme.ladderStyle == LadderStyle.steel) {
        // Brushed-metal banding.
        _seg(canvas, s - lift * 0.8, e - lift * 0.8, railMid, railW * 0.2);
      } else {
        // Wood grain.
        _seg(canvas, s + g.n * railW * 0.18, e + g.n * railW * 0.18, railMid, railW * 0.08);
        _seg(canvas, s - g.n * railW * 0.2, e - g.n * railW * 0.2, railMid, railW * 0.06);
      }
    }

    // Fittings: brass pegs (oak), rivets (steel) or rope lashing with bronze caps (teak).
    for (var i = 1; i <= count; i++) {
      final p = g.a + (g.b - g.a) * (i / (count + 1));
      for (final side in const [1.0, -1.0]) {
        final c = p + g.n * g.half * side;
        switch (theme.ladderStyle) {
          case LadderStyle.oak:
          case LadderStyle.steel:
            canvas.drawCircle(c, railW * 0.3, Paint()..color = Color.lerp(accent, Colors.black, 0.45)!);
            canvas.drawCircle(c, railW * 0.22, Paint()..color = accent);
            canvas.drawCircle(c + lift * 0.5, railW * 0.07, Paint()..color = Color.lerp(accent, Colors.white, 0.7)!);
          case LadderStyle.teak:
            for (var k = -1; k <= 1; k++) {
              final o = g.u * (railW * 0.28 * k);
              _seg(canvas, c + o - g.n * railW * 0.55, c + o + g.n * railW * 0.55, accent, railW * 0.2);
            }
            canvas.drawCircle(c, railW * 0.12, Paint()..color = theme.inlay);
        }
      }
    }
  }

  void _snake(Canvas canvas, SnakeSpec s, double cellW, double cellH, double unit) {
    final pts = [for (final p in SnakeGeometry.build(s.head, s.tail, s.index, samples: 40, cellW: cellW, cellH: cellH)) Offset(p.dx * cellW, p.dy * cellH)];
    final n = pts.length;
    final pal = theme.snakes[s.index % theme.snakes.length];
    final base = pal.body;
    final outlineC = Color.lerp(base, Colors.black, 0.6)!;
    final shadeC = Color.lerp(base, Colors.black, 0.22)!;
    final lightC = Color.lerp(base, Colors.white, 0.2)!;
    final glintC = Color.lerp(base, Colors.white, 0.6)!;
    final patternC = pal.pattern;
    final lift = Offset(-unit * 0.014, -unit * 0.018);

    void pass(Color color, {double scale = 1, double extra = 0, Offset shift = Offset.zero}) {
      final paint = Paint()
        ..color = color
        ..strokeCap = StrokeCap.round;
      for (var i = n - 1; i > 0; i--) {
        paint.strokeWidth = _snakeWidth(unit, i, n) * scale + extra;
        canvas.drawLine(pts[i] + shift, pts[i - 1] + shift, paint);
      }
    }

    pass(outlineC, extra: unit * 0.035);
    pass(shadeC);
    pass(lightC, scale: 0.66, shift: lift * 0.5);

    // All four species share clear transverse bands; the subtle species marks
    // below remain as secondary identity details.
    for (final i in SnakeGeometry.bandSampleIndices(n)) {
      final direction = pts[i - 1] - pts[i + 1];
      final forward = direction.distance == 0 ? const Offset(0, -1) : direction / direction.distance;
      final normal = Offset(-forward.dy, forward.dx);
      final width = SnakeGeometry.bodyWidth(unit, i, n);
      _seg(canvas, pts[i] + normal * width * 0.46,
          pts[i] - normal * width * 0.46, patternC, unit * 0.028);
    }

    // Direction towards the head at sample i.
    Offset forward(int i) {
      final d = pts[i - 1] - pts[i + 1];
      return d.distance == 0 ? const Offset(0, -1) : d / d.distance;
    }

    switch (s.species) {
      case SnakeSpecies.zig:
        // Fine engraved rings.
        for (var i = 4; i < n - 2; i += 4) {
          final nn = Offset(-forward(i).dy, forward(i).dx);
          final w = _snakeWidth(unit, i, n);
          _seg(canvas, pts[i] + nn * w * 0.42, pts[i] - nn * w * 0.42, patternC, unit * 0.026);
        }
      case SnakeSpecies.zap:
        // Diamond-back.
        for (var i = 4; i < n - 2; i += 5) {
          final r = _snakeWidth(unit, i, n) * 0.36;
          final c = pts[i];
          final f = forward(i);
          final nn = Offset(-f.dy, f.dx);
          final diamond = Path()
            ..moveTo(c.dx + f.dx * r * 1.3, c.dy + f.dy * r * 1.3)
            ..lineTo(c.dx + nn.dx * r, c.dy + nn.dy * r)
            ..lineTo(c.dx - f.dx * r * 1.3, c.dy - f.dy * r * 1.3)
            ..lineTo(c.dx - nn.dx * r, c.dy - nn.dy * r)
            ..close();
          canvas.drawPath(diamond, Paint()..color = patternC);
          canvas.drawPath(
            diamond,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = unit * 0.012
              ..color = lightC,
          );
        }
      case SnakeSpecies.mellow:
        // Dorsal stripe with flanking dots.
        pass(patternC, scale: 0.14);
        for (var i = 4; i < n - 2; i += 4) {
          final f = forward(i);
          final nn = Offset(-f.dy, f.dx);
          final w = _snakeWidth(unit, i, n);
          canvas.drawCircle(pts[i] + nn * w * 0.3, w * 0.06, Paint()..color = patternC);
          canvas.drawCircle(pts[i] - nn * w * 0.3, w * 0.06, Paint()..color = patternC);
        }
      case SnakeSpecies.gloom:
        // Chevrons pointing towards the head.
        for (var i = 4; i < n - 2; i += 4) {
          final f = forward(i);
          final nn = Offset(-f.dy, f.dx);
          final w = _snakeWidth(unit, i, n);
          final chevron = Path()
            ..moveTo(pts[i].dx + nn.dx * w * 0.38 - f.dx * w * 0.2, pts[i].dy + nn.dy * w * 0.38 - f.dy * w * 0.2)
            ..lineTo(pts[i].dx + f.dx * w * 0.22, pts[i].dy + f.dy * w * 0.22)
            ..lineTo(pts[i].dx - nn.dx * w * 0.38 - f.dx * w * 0.2, pts[i].dy - nn.dy * w * 0.38 - f.dy * w * 0.2);
          canvas.drawPath(
            chevron,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = unit * 0.026
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round
              ..color = patternC,
          );
        }
    }

    pass(glintC, scale: 0.09, shift: lift * 1.2);

    // Head: a refined tapered wedge with small almond eyes.
    final dir = pts[0] - pts[1];
    final angle = math.atan2(dir.dy, dir.dx);
    // The head stays centred on the danger square and is deliberately larger
    // than the body so the trigger cell reads clearly at phone size.
    final hr = unit * 0.20;
    final hl = hr * 2.1;
    final hw = hr * 1.05;
    final head = Path()
      ..moveTo(hl * 0.95, 0)
      ..cubicTo(hl * 0.75, -hw * 0.75, hl * 0.25, -hw, -hr * 0.4, -hw * 0.8)
      ..lineTo(-hr * 0.4, hw * 0.8)
      ..cubicTo(hl * 0.25, hw, hl * 0.75, hw * 0.75, hl * 0.95, 0)
      ..close();
    canvas.save();
    canvas.translate(pts[0].dx, pts[0].dy);
    canvas.rotate(angle);
    canvas.drawPath(head, Paint()..color = shadeC);
    canvas.drawPath(
      head,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = unit * 0.05
        ..strokeJoin = StrokeJoin.round
        ..color = outlineC,
    );
    canvas.save();
    canvas.translate(hl * 0.02, -hw * 0.12);
    canvas.scale(0.88, 0.7);
    canvas.drawPath(head, Paint()..color = lightC);
    canvas.restore();

    for (final side in const [-1.0, 1.0]) {
      final e = Offset(hl * 0.34, side * hw * 0.5);
      final ex = hr * 0.34;
      final ey = hr * 0.17;
      canvas.save();
      canvas.translate(e.dx, e.dy);
      canvas.rotate(side * 0.35);
      final almond = Path()
        ..moveTo(-ex, 0)
        ..quadraticBezierTo(0, -ey * 2, ex, 0)
        ..quadraticBezierTo(0, ey * 2, -ex, 0)
        ..close();
      canvas.drawPath(almond, Paint()..color = const Color(0xFFD9B45A));
      canvas.drawPath(
        almond,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = unit * 0.012
          ..color = outlineC,
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: ex * 0.28, height: ey * 1.7),
        Paint()..color = const Color(0xFF1A1410),
      );
      canvas.drawCircle(Offset(-ex * 0.3, -ey * 0.5), ex * 0.12, Paint()..color = Colors.white);
      canvas.restore();
      canvas.drawCircle(Offset(hl * 0.82, side * hw * 0.16), hr * 0.05, Paint()..color = outlineC);
    }
    // A visible curved mouth and nostril dots make the head distinct from
    // the body even when the snake crosses busy artwork.
    final mouth = Path()
      ..moveTo(hl * 0.48, -hw * 0.24)
      ..quadraticBezierTo(hl * 0.86, 0, hl * 0.48, hw * 0.24);
    canvas.drawPath(
      mouth,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = unit * 0.022
        ..strokeCap = StrokeCap.round
        ..color = outlineC,
    );
    for (final side in const [-1.0, 1.0]) {
      canvas.drawCircle(
        Offset(hl * 0.62, side * hw * 0.18),
        unit * 0.014,
        Paint()..color = outlineC,
      );
    }
    canvas.restore();

    canvas.drawCircle(pts[n - 1], _snakeWidth(unit, n - 1, n) * 0.55, Paint()..color = patternC);
  }

  @override
  bool shouldRepaint(BoardArtPainter old) => old.theme.id != theme.id || !identical(old.layout, layout) || !identical(old.adventure, adventure);
}
