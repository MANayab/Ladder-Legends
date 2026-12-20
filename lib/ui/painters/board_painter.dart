import 'package:flutter/material.dart';

import '../../logic/board_geometry.dart';
import '../../theme/game_theme.dart';
import 'shapes.dart';

void paintCenteredText(Canvas canvas, String text, Offset center, double fontSize, Color color,
    {FontWeight weight = FontWeight.w700}) {
  final tp = TextPainter(
    text: TextSpan(text: text, style: TextStyle(fontSize: fontSize, fontWeight: weight, color: color, height: 1.0)),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
}

/// Where the number chip of every square sits. Pure maths, so it is unit-tested.
/// The chip is always in the top-left corner of its square.
class NumberChip {
  NumberChip._();

  static double fontSize(double cell) => cell * 0.36;

  static Rect rect(int square, double cell) {
    final c = BoardGeometry.cellOf(square);
    final digits = '$square'.length;
    final w = cell * (digits >= 3 ? 0.74 : (digits == 2 ? 0.58 : 0.44));
    final h = cell * 0.44;
    return Rect.fromLTWH(c.col * cell + cell * 0.05, (9 - c.row) * cell + cell * 0.05, w, h);
  }
}

/// Layer 1: tiles, grout, START and FINISH. Numbers are a separate top layer.
class BoardPainter extends CustomPainter {
  BoardPainter(this.theme);

  final GameTheme theme;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 10;
    final board = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(cell * 0.22));
    canvas.save();
    canvas.clipRRect(board);
    canvas.drawRect(Offset.zero & size, Paint()..color = theme.grout);

    final gap = cell * 0.035;
    final radius = Radius.circular(cell * 0.1);
    for (var sq = 1; sq <= 100; sq++) {
      final c = BoardGeometry.cellOf(sq);
      final rect = Rect.fromLTWH(c.col * cell, (9 - c.row) * cell, cell, cell).deflate(gap);
      final rr = RRect.fromRectAndRadius(rect, radius);
      var base = (c.col + c.row).isEven ? theme.tileA : theme.tileB;
      if (sq == 1) base = theme.tileStart;
      if (sq == 100) base = theme.tileEnd;
      final light = Color.lerp(base, Colors.white, theme.isDark ? 0.10 : 0.35)!;
      final dark = Color.lerp(base, Colors.black, theme.isDark ? 0.24 : 0.10)!;
      canvas.drawRRect(
        rr,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [light, base, dark],
            stops: const [0.0, 0.55, 1.0],
          ).createShader(rect),
      );
      canvas.drawRRect(
        rr.deflate(cell * 0.012),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = cell * 0.025
          ..color = Colors.white.withValues(alpha: theme.isDark ? 0.08 : 0.4),
      );
    }

    _start(canvas, cell);
    _finish(canvas, cell);
    canvas.restore();

    canvas.drawRRect(
      board.deflate(cell * 0.02),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = cell * 0.04
        ..color = theme.border.withValues(alpha: 0.9),
    );
  }

  void _pill(Canvas canvas, Rect cellRect, String label, double cell) {
    final pill = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cellRect.center.dx, cellRect.bottom - cell * 0.17),
        width: cell * 0.86,
        height: cell * 0.26,
      ),
      Radius.circular(cell * 0.13),
    );
    canvas.drawRRect(pill, Paint()..color = theme.numberBg);
    paintCenteredText(canvas, label, pill.center, cell * 0.17, theme.numberFg, weight: FontWeight.w900);
  }

  void _start(Canvas canvas, double cell) {
    final r = Rect.fromLTWH(0, 9 * cell, cell, cell);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = cell * 0.075
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = Colors.white.withValues(alpha: 0.7);
    for (var i = 0; i < 2; i++) {
      final x = r.left + cell * (0.58 + i * 0.16);
      final path = Path()
        ..moveTo(x, r.top + cell * 0.22)
        ..lineTo(x + cell * 0.1, r.top + cell * 0.34)
        ..lineTo(x, r.top + cell * 0.46);
      canvas.drawPath(path, p);
    }
    _pill(canvas, r, 'START', cell);
  }

  void _finish(Canvas canvas, double cell) {
    final r = Rect.fromLTWH(0, 0, cell, cell);
    final c = Offset(r.left + cell * 0.64, r.top + cell * 0.5);
    final s = cell * 0.4;
    final crown = Path()
      ..moveTo(c.dx - s * 0.5, c.dy + s * 0.3)
      ..lineTo(c.dx - s * 0.5, c.dy - s * 0.25)
      ..lineTo(c.dx - s * 0.25, c.dy)
      ..lineTo(c.dx, c.dy - s * 0.35)
      ..lineTo(c.dx + s * 0.25, c.dy)
      ..lineTo(c.dx + s * 0.5, c.dy - s * 0.25)
      ..lineTo(c.dx + s * 0.5, c.dy + s * 0.3)
      ..close();
    canvas.drawPath(
      crown,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFE082), Color(0xFFFF9800)],
        ).createShader(Rect.fromCenter(center: c, width: s, height: s)),
    );
    canvas.drawPath(
      crown,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = cell * 0.02
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xFF8D5A00),
    );
    for (final p in [
      Offset(c.dx - s * 0.5, c.dy - s * 0.25),
      Offset(c.dx, c.dy - s * 0.35),
      Offset(c.dx + s * 0.5, c.dy - s * 0.25),
    ]) {
      canvas.drawCircle(p, cell * 0.035, Paint()..color = Colors.white);
    }
    canvas.drawPath(
      starPath(Offset(c.dx, c.dy + s * 0.05), s * 0.14, s * 0.06),
      Paint()..color = const Color(0xFFFFF8E1),
    );
    _pill(canvas, r, 'FINISH', cell);
  }

  @override
  bool shouldRepaint(BoardPainter old) => old.theme.id != theme.id;
}

/// Layer 3 (above snakes and ladders): all 100 numbers, always readable.
class BoardNumbersPainter extends CustomPainter {
  BoardNumbersPainter(this.theme);

  final GameTheme theme;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 10;
    final chipFill = Paint()..color = theme.numberBg;
    final chipEdge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = cell * 0.018
      ..color = theme.numberFg.withValues(alpha: 0.35);
    for (var sq = 1; sq <= 100; sq++) {
      final rect = NumberChip.rect(sq, cell);
      final rr = RRect.fromRectAndRadius(rect, Radius.circular(cell * 0.13));
      canvas.drawRRect(rr, chipFill);
      canvas.drawRRect(rr, chipEdge);
      var fontSize = NumberChip.fontSize(cell);
      var tp = _layout('$sq', fontSize);
      if (tp.width > rect.width * 0.92) {
        fontSize *= rect.width * 0.92 / tp.width;
        tp = _layout('$sq', fontSize);
      }
      tp.paint(canvas, rect.center - Offset(tp.width / 2, tp.height / 2));
    }
  }

  TextPainter _layout(String text, double fontSize) {
    return TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w900, color: theme.numberFg, height: 1.0),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
  }

  @override
  bool shouldRepaint(BoardNumbersPainter old) => old.theme.id != theme.id;
}
