import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../models/character.dart';
import '../painters/character_painter.dart';

/// A character with a gentle idle bob. Set [hop] for a celebration hop.
class CharacterAvatar extends StatefulWidget {
  const CharacterAvatar({
    super.key,
    required this.character,
    this.size = 64,
    this.mood = Mood.idle,
    this.animate = true,
    this.hop = false,
    this.dimmed = false,
  });

  final GameCharacter character;
  final double size;
  final Mood mood;
  final bool animate;
  final bool hop;
  final bool dimmed;

  @override
  State<CharacterAvatar> createState() => _CharacterAvatarState();
}

class _CharacterAvatarState extends State<CharacterAvatar> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));

  @override
  void initState() {
    super.initState();
    if (widget.animate) _controller.repeat();
  }

  @override
  void didUpdateWidget(CharacterAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.animate && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: widget.dimmed ? 0.35 : 1,
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final t = _controller.value;
            final lift = widget.hop ? math.sin(t * 2 * math.pi).abs() : 0.0;
            return CustomPaint(
              painter: CharacterPainter(
                character: widget.character,
                phase: t,
                lift: lift * 0.6,
                squash: widget.hop ? (lift < 0.1 ? 0.5 : -0.15) : 0,
                mood: widget.mood,
              ),
            );
          },
        ),
      ),
    );
  }
}
