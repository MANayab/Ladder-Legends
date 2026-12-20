import 'package:flutter/material.dart';

import '../../models/character.dart';
import 'character_painter.dart';
import 'shapes.dart';

/// The Ladder Legends emblem: a golden ladder rising to a glowing crown,
/// with a little fox climbing it. Drawn in a 100 x 100 design box.
class LogoPainter extends CustomPainter {
  const LogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);

    canvas.drawCircle(
      const Offset(50, 46),
      46,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0x99FFD54F), Color(0x00FFD54F)],
        ).createShader(Rect.fromCircle(center: const Offset(50, 46), radius: 46)),
    );

    final gold = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFE082), Color(0xFFFFA000)],
      ).createShader(const Rect.fromLTWH(20, 20, 60, 75));

    final left = Path()
      ..moveTo(30, 94)
      ..lineTo(37, 94)
      ..lineTo(46, 38)
      ..lineTo(41, 38)
      ..close();
    final right = Path()
      ..moveTo(70, 94)
      ..lineTo(63, 94)
      ..lineTo(54, 38)
      ..lineTo(59, 38)
      ..close();
    canvas.drawPath(left, gold);
    canvas.drawPath(right, gold);
    for (final y in const [46.0, 56.0, 66.0, 76.0, 86.0]) {
      final k = (94 - y) / 56.0;
      final xl = 37 + (46 - 37) * k - 2;
      final xr = 63 - (63 - 54) * k + 2;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTRB(xl, y - 1.7, xr, y + 1.7), const Radius.circular(1.5)),
        Paint()..color = const Color(0xFFFFE9A8),
      );
    }

    // Crown with jewels.
    final crown = Path()
      ..moveTo(38, 40)
      ..lineTo(38, 22)
      ..lineTo(45, 29)
      ..lineTo(50, 16)
      ..lineTo(55, 29)
      ..lineTo(62, 22)
      ..lineTo(62, 40)
      ..close();
    canvas.drawPath(crown, gold);
    canvas.drawPath(
      crown,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0xFFB8860B),
    );
    for (final p in const [Offset(38, 22), Offset(50, 16), Offset(62, 22)]) {
      canvas.drawCircle(p, 2.3, Paint()..color = const Color(0xFF1DE9B6));
    }
    canvas.drawPath(starPath(const Offset(24, 24), 3.4, 1.3, points: 4), Paint()..color = const Color(0xFF1DE9B6));
    canvas.drawPath(starPath(const Offset(78, 18), 2.8, 1.1, points: 4), Paint()..color = const Color(0xFFFFF59D));
    canvas.drawPath(starPath(const Offset(82, 44), 2.2, 0.9, points: 4), Paint()..color = const Color(0xFF1DE9B6));

    // Fox climbing on the left rail.
    canvas.save();
    canvas.translate(14, 46);
    CharacterPainter(character: GameCharacter.emberFox, shadow: false).paint(canvas, const Size(34, 34));
    canvas.restore();

    canvas.restore();
  }

  @override
  bool shouldRepaint(LogoPainter oldDelegate) => false;
}
