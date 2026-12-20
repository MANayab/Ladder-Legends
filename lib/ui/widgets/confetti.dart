import 'dart:math' as math;

import 'package:flutter/material.dart';

class _Piece {
  _Piece(this.x, this.delay, this.speed, this.size, this.color, this.sway, this.spin);

  final double x;
  final double delay;
  final double speed;
  final double size;
  final Color color;
  final double sway;
  final double spin;
}

/// Falling confetti for the winner screen.
class ConfettiOverlay extends StatefulWidget {
  const ConfettiOverlay({super.key});

  @override
  State<ConfettiOverlay> createState() => _ConfettiOverlayState();
}

class _ConfettiOverlayState extends State<ConfettiOverlay> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();
  late final List<_Piece> _pieces = _make();

  static List<_Piece> _make() {
    final rng = math.Random(42);
    const colors = [
      Color(0xFFFFC107),
      Color(0xFF1DE9B6),
      Color(0xFF7E57C2),
      Color(0xFFFF5C8A),
      Color(0xFF64B5F6),
      Color(0xFFFF8A3D),
    ];
    return [
      for (var i = 0; i < 90; i++)
        _Piece(
          rng.nextDouble(),
          rng.nextDouble(),
          (1 + rng.nextInt(2)).toDouble(),
          6 + rng.nextDouble() * 8,
          colors[rng.nextInt(colors.length)],
          10 + rng.nextDouble() * 24,
          1 + rng.nextDouble() * 3,
        ),
    ];
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => CustomPaint(
          size: Size.infinite,
          painter: _ConfettiPainter(_pieces, _controller.value),
        ),
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.pieces, this.t);

  final List<_Piece> pieces;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in pieces) {
      final progress = (t * p.speed + p.delay) % 1.0;
      final y = progress * (size.height + 60) - 30;
      final x = p.x * size.width + math.sin((progress * 2 + p.delay) * math.pi * 2) * p.sway;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(progress * p.spin * math.pi * 2);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.55),
        Paint()..color = p.color,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}
