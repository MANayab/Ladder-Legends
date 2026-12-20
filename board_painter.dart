import 'package:flutter/material.dart';

import '../../logic/board_geometry.dart';
import '../../theme/game_theme.dart';
import 'shapes.dart';

void paintCenteredText(Canvas canvas, String text, Offset center, double fontSize, Color color,
    {FontWeight weight = FontWeight.w700}) {
  final tp = TextPainter(
    text: TextSpan(text: text, style: TextStyle(fontSize: fontSize, fontWeight: weight, color: color)),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
}

/// The static 10 x 10 tile grid with square numbers.
class BoardPainter extends CustomPainter {
  BoardPainter(this.theme);

  final GameTheme theme;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 10;
    final outline = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(cell * 0.3));
    canvas.save();
    canvas.clipRRect(outline);
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = theme.border.withValues(alpha: 0.18);
    for (var sq = 1; sq <= 100; sq++) {
      final c = BoardGeometry.cellOf(sq);
      final rect = Rect.fromLTWH(c.col * cell, (9 - c.row) * cell, cell, cell);
      var color = (c.col + c.row).isEven ? theme.tileA : theme.tileB;
      if (sq == 1) color = theme.tileStart;
      if (sq == 100) color = theme.tileEnd;
      canvas.drawRect(rect, Paint()..color = color);
      canvas.drawRect(rect.deflate(0.5), edge);
      final tp = TextPainter(
        text: TextSpan(
          text: '$sq',
          style: TextStyle(
            fontSize: cell * 0.25,
            fontWeight: FontWeight.w700,
            color: theme.numberColor.withValues(alpha: 0.85),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(rect.left + cell * 0.07, rect.top + cell * 0.04));
    }
    // START label and finish star.
    paintCenteredText(canvas, 'START', Offset(cell * 0.5, 9 * cell + cell * 0.78), cell * 0.16, theme.numberColor);
    final star = starPath(Offset(cell * 0.5, cell * 0.58), cell * 0.28, cell * 0.12);
    canvas.drawPath(star, Paint()..color = kGold);
    canvas.drawPath(
      star,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xFFB8860B),
    );
    canvas.restore();
    canvas.drawRRect(
      outline.deflate(1.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = theme.border,
    );
  }

  @override
  bool shouldRepaint(BoardPainter old) => old.theme.id != theme.id;
}
