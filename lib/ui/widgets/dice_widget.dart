import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/game_theme.dart';
import '../painters/dice_painter.dart';

/// A die that tumbles in 3D while [rolling] is true and settles on [value].
class DiceWidget extends StatefulWidget {
  const DiceWidget({
    super.key,
    required this.value,
    required this.rolling,
    required this.style,
    this.size = 80,
  });

  final int value;
  final bool rolling;
  final DiceStyle style;
  final double size;

  @override
  State<DiceWidget> createState() => _DiceWidgetState();
}

class _DiceWidgetState extends State<DiceWidget> with TickerProviderStateMixin {
  late final AnimationController _roll =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
  late final AnimationController _settle =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 500), value: 1);
  final math.Random _rng = math.Random();
  int _shown = 1;
  int _lastStep = -1;

  @override
  void initState() {
    super.initState();
    _shown = widget.value;
    _roll.addListener(_tick);
    if (widget.rolling) _roll.repeat();
  }

  void _tick() {
    final step = (_roll.value * 9).floor();
    if (step != _lastStep) {
      _lastStep = step;
      _shown = _rng.nextInt(6) + 1;
    }
  }

  @override
  void didUpdateWidget(DiceWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.rolling && !oldWidget.rolling) {
      _roll.repeat();
    } else if (!widget.rolling && oldWidget.rolling) {
      _roll.stop();
      _shown = widget.value;
      _settle.forward(from: 0);
    } else if (!widget.rolling) {
      _shown = widget.value;
    }
  }

  @override
  void dispose() {
    _roll.dispose();
    _settle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return SizedBox(
      width: s + 12,
      height: s + 12,
      child: AnimatedBuilder(
        animation: Listenable.merge([_roll, _settle]),
        builder: (context, _) {
          final m = Matrix4.identity()..setEntry(3, 2, 0.0015);
          var scale = 1.0;
          var dy = 0.0;
          if (widget.rolling) {
            final t = _roll.value;
            m.rotateX(t * 4 * math.pi);
            m.rotateY(t * 3 * math.pi);
            dy = -math.sin(t * 2 * math.pi).abs() * s * 0.22;
            scale = 1.05;
          } else {
            final k = Curves.elasticOut.transform(_settle.value);
            scale = 0.8 + 0.2 * k;
            m.rotateZ((1 - _settle.value) * 0.5 * math.sin(_settle.value * 12));
          }
          return Center(
            child: Transform.translate(
              offset: Offset(0, dy),
              child: Transform.scale(
                scale: scale,
                child: Transform(
                  alignment: Alignment.center,
                  transform: m,
                  child: CustomPaint(
                    size: Size(s, s),
                    painter: DiceFacePainter(value: _shown, style: widget.style),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
