import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../models/character.dart';
import 'shapes.dart';

enum Mood { idle, happy, sad }

Paint _fill(Color c) => Paint()..color = c;

Paint _stroke(Color c, double w, {StrokeCap cap = StrokeCap.butt}) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = cap;

/// Draws one of the six characters inside a 100 x 100 design box.
///
/// [phase] 0..1 drives the idle bob, [lift] 0..1 is the height of a hop,
/// [squash] -1..1 stretches/squashes the body, [mood] changes eyes and mouth.
class CharacterPainter extends CustomPainter {
  CharacterPainter({
    required this.character,
    this.phase = 0,
    this.lift = 0,
    this.squash = 0,
    this.mood = Mood.idle,
    this.shadow = true,
    this.ring,
    this.ringT = 0,
  });

  final GameCharacter character;
  final double phase;
  final double lift;
  final double squash;
  final Mood mood;
  final bool shadow;
  final Color? ring;
  final double ringT;

  static const Color _ink = Color(0xFF2B1B3D);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    final ringColor = ring;
    if (ringColor != null) {
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(50, 93), width: 74, height: 18),
        _fill(ringColor.withValues(alpha: 0.30 + 0.30 * ringT)),
      );
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(50, 93), width: 74, height: 18),
        _stroke(ringColor.withValues(alpha: 0.9), 2.2),
      );
    }
    if (shadow) {
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(50, 94), width: 54 * (1 - lift * 0.35), height: 11),
        _fill(Colors.black.withValues(alpha: 0.26 * (1 - lift * 0.5))),
      );
    }
    final bob = math.sin(phase * 2 * math.pi);
    canvas.translate(0, -bob * 1.6 - lift * 38);
    canvas.translate(50, 92);
    canvas.scale(1 + 0.12 * squash, 1 - 0.12 * squash);
    canvas.translate(-50, -92);
    switch (character) {
      case GameCharacter.emberFox:
        _fox(canvas);
      case GameCharacter.lunaOwl:
        _owl(canvas);
      case GameCharacter.mossyTurtle:
        _turtle(canvas);
      case GameCharacter.coralAxolotl:
        _axolotl(canvas);
      case GameCharacter.boltRobot:
        _robot(canvas);
      case GameCharacter.maplePanda:
        _panda(canvas);
    }
    canvas.restore();
  }

  // ---------- helpers ----------

  void _oval(Canvas c, double cx, double cy, double rx, double ry, Color col) {
    c.drawOval(Rect.fromCenter(center: Offset(cx, cy), width: rx * 2, height: ry * 2), _fill(col));
  }

  void _rrect(Canvas c, double x, double y, double w, double h, double r, Color col) {
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)), _fill(col));
  }

  void _tri(Canvas c, Offset a, Offset b, Offset d, Color col) {
    final p = Path()
      ..moveTo(a.dx, a.dy)
      ..lineTo(b.dx, b.dy)
      ..lineTo(d.dx, d.dy)
      ..close();
    c.drawPath(p, _fill(col));
  }

  void _tear(Canvas c, double x, double y) {
    c.drawOval(Rect.fromCenter(center: Offset(x, y), width: 3.2, height: 5), _fill(const Color(0xFF64B5F6)));
  }

  void _eye(Canvas c, double cx, double cy, double r, {required bool left}) {
    switch (mood) {
      case Mood.happy:
        c.drawArc(
          Rect.fromCircle(center: Offset(cx, cy + r * 0.35), radius: r * 0.95),
          math.pi,
          math.pi,
          false,
          _stroke(_ink, r * 0.6, cap: StrokeCap.round),
        );
      case Mood.sad:
        c.drawCircle(Offset(cx, cy), r, _fill(Colors.white));
        c.drawCircle(Offset(cx, cy + r * 0.3), r * 0.58, _fill(_ink));
        c.drawCircle(Offset(cx - r * 0.15, cy + r * 0.1), r * 0.2, _fill(Colors.white));
        final dir = left ? 1.0 : -1.0;
        c.drawLine(
          Offset(cx - r * dir, cy - r * 1.05),
          Offset(cx + r * dir, cy - r * 1.7),
          _stroke(_ink, r * 0.4, cap: StrokeCap.round),
        );
        _tear(c, cx + (left ? -r * 0.6 : r * 0.6), cy + r * 1.6);
      case Mood.idle:
        c.drawCircle(Offset(cx, cy), r, _fill(Colors.white));
        c.drawCircle(Offset(cx, cy + r * 0.05), r * 0.6, _fill(_ink));
        c.drawCircle(Offset(cx - r * 0.2, cy - r * 0.22), r * 0.2, _fill(Colors.white));
    }
  }

  void _mouth(Canvas c, double cx, double cy, double w) {
    switch (mood) {
      case Mood.happy:
        final p = Path()
          ..moveTo(cx - w, cy)
          ..quadraticBezierTo(cx, cy + w * 1.7, cx + w, cy)
          ..close();
        c.drawPath(p, _fill(const Color(0xFF3A2236)));
      case Mood.sad:
        final p = Path()
          ..moveTo(cx - w * 0.8, cy + w * 0.5)
          ..quadraticBezierTo(cx, cy - w * 0.6, cx + w * 0.8, cy + w * 0.5);
        c.drawPath(p, _stroke(const Color(0xFF3A2236), 1.6, cap: StrokeCap.round));
      case Mood.idle:
        final p = Path()
          ..moveTo(cx - w * 0.7, cy)
          ..quadraticBezierTo(cx, cy + w * 0.8, cx + w * 0.7, cy);
        c.drawPath(p, _stroke(const Color(0xFF3A2236), 1.6, cap: StrokeCap.round));
    }
  }

  void _blush(Canvas c, double lx, double rx, double y, double r) {
    final col = const Color(0xFFFF6F91).withValues(alpha: 0.35);
    c.drawCircle(Offset(lx, y), r, _fill(col));
    c.drawCircle(Offset(rx, y), r, _fill(col));
  }

  // ---------- characters ----------

  void _fox(Canvas c) {
    const orange = Color(0xFFFF8A3D);
    const dark = Color(0xFFC4561C);
    const cream = Color(0xFFFFF1DC);
    final flick = math.sin(phase * 4 * math.pi) * 1.6;
    final tail = Path()
      ..moveTo(64, 82)
      ..cubicTo(90, 90, 104, 62, 90, 42)
      ..cubicTo(88, 58, 76, 66, 60, 68)
      ..close();
    c.drawPath(tail, _fill(orange));
    final flame = Path()
      ..moveTo(84, 52)
      ..quadraticBezierTo(80, 38 + flick, 91, 27 + flick)
      ..quadraticBezierTo(99, 40, 93, 54)
      ..close();
    c.drawPath(flame, _fill(const Color(0xFFFFB300)));
    final inner = Path()
      ..moveTo(87, 51)
      ..quadraticBezierTo(85, 43 + flick, 91, 35 + flick)
      ..quadraticBezierTo(95, 44, 92, 52)
      ..close();
    c.drawPath(inner, _fill(const Color(0xFFE53935)));
    _oval(c, 50, 74, 20, 17, orange);
    _oval(c, 50, 78, 11, 11, cream);
    _oval(c, 38, 90, 8, 4.5, dark);
    _oval(c, 62, 90, 8, 4.5, dark);
    _tri(c, const Offset(28, 36), const Offset(32, 8), const Offset(48, 26), orange);
    _tri(c, const Offset(72, 36), const Offset(68, 8), const Offset(52, 26), orange);
    _tri(c, const Offset(31, 21), const Offset(32, 8), const Offset(39, 16), dark);
    _tri(c, const Offset(69, 21), const Offset(68, 8), const Offset(61, 16), dark);
    _oval(c, 50, 46, 25, 22, orange);
    _oval(c, 36, 55, 13, 9, cream);
    _oval(c, 64, 55, 13, 9, cream);
    _oval(c, 50, 54, 8, 6, cream);
    c.drawCircle(const Offset(50, 52), 3, _fill(const Color(0xFF3A2236)));
    _eye(c, 40, 43, 4.6, left: true);
    _eye(c, 60, 43, 4.6, left: false);
    _mouth(c, 50, 58.5, 5);
  }

  void _owl(Canvas c) {
    const body = Color(0xFF4A90E2);
    const dark = Color(0xFF2F6DB5);
    const belly = Color(0xFFBBDEFB);
    const gold = Color(0xFFFFE082);
    const beak = Color(0xFFFF9800);
    _tri(c, const Offset(26, 38), const Offset(31, 10), const Offset(46, 27), dark);
    _tri(c, const Offset(74, 38), const Offset(69, 10), const Offset(54, 27), dark);
    _oval(c, 22, 66, 8, 20, dark);
    _oval(c, 78, 66, 8, 20, dark);
    _oval(c, 50, 56, 30, 34, body);
    _oval(c, 50, 68, 18, 20, belly);
    for (var row = 0; row < 3; row++) {
      for (final x in const [43.0, 50.0, 57.0]) {
        c.drawArc(
          Rect.fromCenter(center: Offset(x, 60 + row * 8.0), width: 9, height: 8),
          0,
          math.pi,
          false,
          _stroke(const Color(0xFF90CAF9), 1.6),
        );
      }
    }
    c.drawCircle(const Offset(39, 44), 11, _fill(gold));
    c.drawCircle(const Offset(61, 44), 11, _fill(gold));
    _eye(c, 39, 44, 7, left: true);
    _eye(c, 61, 44, 7, left: false);
    _tri(c, const Offset(45, 52), const Offset(55, 52), const Offset(50, 61), beak);
    final moon = Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: const Offset(50, 28), radius: 6)),
      Path()..addOval(Rect.fromCircle(center: const Offset(52.8, 26.8), radius: 5.2)),
    );
    c.drawPath(moon, _fill(gold));
    _oval(c, 42, 91, 6, 3, beak);
    _oval(c, 58, 91, 6, 3, beak);
  }

  void _turtle(Canvas c) {
    const shell = Color(0xFF2E8B57);
    const shellLight = Color(0xFF66BB6A);
    const skin = Color(0xFF8BD17C);
    const dark = Color(0xFF1F6B42);
    _oval(c, 24, 84, 9, 7, skin);
    _oval(c, 76, 84, 9, 7, skin);
    _oval(c, 38, 92, 9, 4.5, skin);
    _oval(c, 62, 92, 9, 4.5, skin);
    final dome = Path()
      ..moveTo(12, 78)
      ..cubicTo(12, 4, 88, 4, 88, 78)
      ..close();
    c.drawPath(dome, _fill(shell));
    c.drawPath(dome, _stroke(dark, 2));
    final leaf = Path()
      ..moveTo(50, 25)
      ..cubicTo(63, 31, 63, 43, 50, 49)
      ..cubicTo(37, 43, 37, 31, 50, 25)
      ..close();
    c.drawPath(leaf, _fill(shellLight));
    c.drawLine(const Offset(50, 26), const Offset(50, 48), _stroke(shell, 1.4));
    for (final y in const [31.0, 37.0, 43.0]) {
      c.drawLine(Offset(50, y), Offset(57, y - 3.5), _stroke(shell, 1.1));
      c.drawLine(Offset(50, y), Offset(43, y - 3.5), _stroke(shell, 1.1));
    }
    c.drawOval(
      Rect.fromCenter(center: const Offset(24, 60), width: 16, height: 14),
      _stroke(dark.withValues(alpha: 0.6), 1.5),
    );
    c.drawOval(
      Rect.fromCenter(center: const Offset(76, 60), width: 16, height: 14),
      _stroke(dark.withValues(alpha: 0.6), 1.5),
    );
    _oval(c, 50, 66, 21, 18, skin);
    _blush(c, 37, 63, 69, 3.4);
    _eye(c, 42, 62, 4.2, left: true);
    _eye(c, 58, 62, 4.2, left: false);
    _mouth(c, 50, 72, 5);
  }

  void _axolotl(Canvas c) {
    const pink = Color(0xFFFF8FB1);
    const deep = Color(0xFFFF5C8A);
    const light = Color(0xFFFFD1E0);
    final tail = Path()
      ..moveTo(66, 84)
      ..quadraticBezierTo(92, 94, 95, 70)
      ..quadraticBezierTo(82, 82, 64, 76)
      ..close();
    c.drawPath(tail, _fill(pink));
    _oval(c, 50, 74, 22, 18, pink);
    _oval(c, 50, 78, 12, 11, light);
    _oval(c, 34, 90, 7, 4, pink);
    _oval(c, 66, 90, 7, 4, pink);
    for (var i = 0; i < 3; i++) {
      final y = 40.0 + i * 8;
      final len = 19.0 - i * 2;
      final wob = math.sin(phase * 2 * math.pi + i) * 1.5;
      final tipY = y - 7 + i * 3 + wob;
      c.drawLine(Offset(30, y + 4), Offset(30 - len, tipY), _stroke(deep, 4.6, cap: StrokeCap.round));
      c.drawLine(Offset(70, y + 4), Offset(70 + len, tipY), _stroke(deep, 4.6, cap: StrokeCap.round));
      c.drawCircle(Offset(30 - len, tipY), 3, _fill(deep));
      c.drawCircle(Offset(70 + len, tipY), 3, _fill(deep));
    }
    _oval(c, 50, 52, 29, 24, pink);
    _blush(c, 30, 70, 59, 4.2);
    _eye(c, 38, 50, 4.2, left: true);
    _eye(c, 62, 50, 4.2, left: false);
    _mouth(c, 50, 60, 7);
  }

  void _robot(Canvas c) {
    const grey = Color(0xFF9EA7B3);
    const greyDark = Color(0xFF5F6B7A);
    const yellow = Color(0xFFFFD600);
    const visor = Color(0xFF263238);
    _rrect(c, 32, 84, 16, 9, 3, greyDark);
    _rrect(c, 52, 84, 16, 9, 3, greyDark);
    _oval(c, 22, 70, 6, 6, yellow);
    _oval(c, 78, 70, 6, 6, yellow);
    _rrect(c, 28, 58, 44, 30, 8, grey);
    _rrect(c, 38, 64, 24, 14, 4, visor);
    final glow = 0.5 + 0.5 * math.sin(phase * 2 * math.pi);
    c.drawCircle(const Offset(50, 71), 3.6, _fill(yellow.withValues(alpha: 0.55 + 0.45 * glow)));
    _rrect(c, 15, 34, 8, 14, 3, yellow);
    _rrect(c, 77, 34, 8, 14, 3, yellow);
    c.drawLine(const Offset(50, 24), const Offset(50, 12), _stroke(greyDark, 2.5, cap: StrokeCap.round));
    c.drawCircle(const Offset(50, 9), 5.5, _fill(yellow.withValues(alpha: 0.5 + 0.5 * glow)));
    _rrect(c, 22, 22, 56, 40, 12, grey);
    _rrect(c, 28, 30, 44, 24, 9, visor);
    c.drawCircle(const Offset(26, 26), 1.7, _fill(greyDark));
    c.drawCircle(const Offset(74, 26), 1.7, _fill(greyDark));
    switch (mood) {
      case Mood.happy:
        for (final x in const [41.0, 59.0]) {
          c.drawArc(
            Rect.fromCenter(center: Offset(x, 44), width: 10, height: 10),
            math.pi,
            math.pi,
            false,
            _stroke(yellow, 3, cap: StrokeCap.round),
          );
        }
      case Mood.sad:
        c.drawCircle(const Offset(41, 43), 3.4, _fill(yellow));
        c.drawCircle(const Offset(59, 43), 3.4, _fill(yellow));
        c.drawLine(const Offset(36, 36), const Offset(46, 39), _stroke(yellow, 1.8, cap: StrokeCap.round));
        c.drawLine(const Offset(64, 36), const Offset(54, 39), _stroke(yellow, 1.8, cap: StrokeCap.round));
        _tear(c, 41, 51);
      case Mood.idle:
        c.drawCircle(const Offset(41, 42), 4.8, _fill(yellow));
        c.drawCircle(const Offset(59, 42), 4.8, _fill(yellow));
        c.drawCircle(const Offset(39.6, 40.6), 1.4, _fill(Colors.white));
        c.drawCircle(const Offset(57.6, 40.6), 1.4, _fill(Colors.white));
    }
    switch (mood) {
      case Mood.happy:
        c.drawArc(
          Rect.fromCenter(center: const Offset(50, 56), width: 12, height: 8),
          0,
          math.pi,
          false,
          _stroke(visor, 2, cap: StrokeCap.round),
        );
      case Mood.sad:
        c.drawArc(
          Rect.fromCenter(center: const Offset(50, 58), width: 12, height: 8),
          math.pi,
          math.pi,
          false,
          _stroke(visor, 2, cap: StrokeCap.round),
        );
      case Mood.idle:
        c.drawLine(const Offset(44, 57), const Offset(56, 57), _stroke(visor, 2, cap: StrokeCap.round));
    }
  }

  void _panda(Canvas c) {
    const red = Color(0xFFD2552B);
    const dark = Color(0xFF5A2A18);
    const cream = Color(0xFFFFF3E0);
    final tailPath = Path()
      ..moveTo(64, 84)
      ..cubicTo(92, 90, 100, 64, 88, 44);
    c.drawPath(tailPath, _stroke(red, 13, cap: StrokeCap.round));
    final metric = tailPath.computeMetrics().first;
    for (var t = 0.28; t < 0.95; t += 0.22) {
      final tan = metric.getTangentForOffset(metric.length * t);
      if (tan == null) continue;
      final normal = Offset(-tan.vector.dy, tan.vector.dx);
      c.drawLine(tan.position - normal * 6.2, tan.position + normal * 6.2, _stroke(cream, 3.4));
    }
    _oval(c, 50, 76, 20, 17, dark);
    _oval(c, 37, 91, 8, 4, dark);
    _oval(c, 63, 91, 8, 4, dark);
    c.drawCircle(const Offset(28, 28), 10, _fill(red));
    c.drawCircle(const Offset(72, 28), 10, _fill(red));
    c.drawCircle(const Offset(28, 28), 5, _fill(cream));
    c.drawCircle(const Offset(72, 28), 5, _fill(cream));
    _oval(c, 50, 47, 27, 22, red);
    _oval(c, 34, 55, 11, 9, cream);
    _oval(c, 66, 55, 11, 9, cream);
    _oval(c, 50, 56, 9, 7, cream);
    _oval(c, 40, 38, 5, 2.6, cream);
    _oval(c, 60, 38, 5, 2.6, cream);
    _oval(c, 39, 46, 6.4, 5.8, dark);
    _oval(c, 61, 46, 6.4, 5.8, dark);
    _eye(c, 39, 46, 3.6, left: true);
    _eye(c, 61, 46, 3.6, left: false);
    _oval(c, 50, 53, 4, 3, dark);
    _mouth(c, 50, 59, 4.5);
    // Maple-leaf patch on the forehead.
    final leaf = starPath(const Offset(50, 31), 7, 3.4);
    c.drawPath(leaf, _stroke(cream, 1.6));
    c.drawPath(leaf, _fill(const Color(0xFFC62828)));
    c.drawLine(const Offset(50, 34), const Offset(50, 40), _stroke(const Color(0xFFC62828), 1.4, cap: StrokeCap.round));
  }

  @override
  bool shouldRepaint(CharacterPainter old) =>
      old.character != character ||
      old.phase != phase ||
      old.lift != lift ||
      old.squash != squash ||
      old.mood != mood ||
      old.shadow != shadow ||
      old.ring != ring ||
      old.ringT != ringT;
}
