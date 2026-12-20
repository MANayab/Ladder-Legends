import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../services/app_state.dart';
import '../../theme/game_theme.dart';

/// Fade + gentle slide transition used for every screen change.
Route<T> fadeSlideRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 320),
    reverseTransitionDuration: const Duration(milliseconds: 240),
    pageBuilder: (context, animation, secondaryAnimation) => page,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = animation.drive(CurveTween(curve: Curves.easeOutCubic));
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: curved.drive(Tween<Offset>(begin: const Offset(0, 0.05), end: Offset.zero)),
          child: child,
        ),
      );
    },
  );
}

/// Theme gradient with soft decorative bubbles.
class ThemedBackground extends StatelessWidget {
  const ThemedBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).theme;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: t.background),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(painter: _BubblesPainter(t)),
          child,
        ],
      ),
    );
  }
}

class _BubblesPainter extends CustomPainter {
  _BubblesPainter(this.theme);

  final GameTheme theme;

  @override
  void paint(Canvas canvas, Size size) {
    final rng = math.Random(3);
    for (var i = 0; i < 26; i++) {
      final center = Offset(rng.nextDouble() * size.width, rng.nextDouble() * size.height);
      final radius = 6 + rng.nextDouble() * 28;
      final color = (i.isEven ? theme.border : kGold).withValues(alpha: 0.07);
      canvas.drawCircle(center, radius, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_BubblesPainter old) => old.theme.id != theme.id;
}

/// Centers content, limits its width on tablets and scrolls on small phones.
class ResponsiveBody extends StatelessWidget {
  const ResponsiveBody({
    super.key,
    required this.child,
    this.maxWidth = 520,
    this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 16),
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final minHeight = math.max(0.0, constraints.maxHeight - padding.vertical);
        return SingleChildScrollView(
          padding: padding,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Rounded translucent card.
class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(14), this.highlight = false});

  final Widget child;
  final EdgeInsets padding;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).theme;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: t.panel,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: highlight ? kGold : t.border.withValues(alpha: 0.35),
          width: highlight ? 2.5 : 1.2,
        ),
      ),
      child: child,
    );
  }
}

/// Back button + title row for sub screens.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({super.key, required this.title, this.onBack});

  final String title;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 60,
      child: Row(
        children: [
          IconButton(
            iconSize: 30,
            constraints: const BoxConstraints(minWidth: 52, minHeight: 52),
            icon: const Icon(Icons.arrow_back_rounded),
            tooltip: 'Back',
            onPressed: onBack ?? () => Navigator.of(context).maybePop(),
          ),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }
}

enum ButtonKind { primary, gold, teal, ghost }

/// Large, rounded, gradient button with a 56 dp touch target.
class GameButton extends StatelessWidget {
  const GameButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.kind = ButtonKind.primary,
    this.height = 56,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final ButtonKind kind;
  final double height;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final panel = AppScope.of(context).theme.panel;
    final (colors, fg) = switch (kind) {
      ButtonKind.primary => (<Color>[kPurpleLight, kPurple], Colors.white),
      ButtonKind.gold => (<Color>[const Color(0xFFFFE082), kGold], const Color(0xFF3B2A00)),
      ButtonKind.teal => (<Color>[kTeal, kTealDark], const Color(0xFF00251F)),
      ButtonKind.ghost => (<Color>[panel, panel], scheme.onSurface),
    };
    final enabled = onPressed != null;
    final radius = BorderRadius.circular(height / 2);
    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: colors, begin: Alignment.topCenter, end: Alignment.bottomCenter),
          borderRadius: radius,
          border: Border.all(color: Colors.white.withValues(alpha: 0.35), width: 1.5),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 8, offset: const Offset(0, 4)),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: onPressed,
            child: SizedBox(
              height: height,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[
                          Icon(icon, color: fg, size: 26),
                          const SizedBox(width: 8),
                        ],
                        Text(
                          label,
                          style: TextStyle(color: fg, fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: 0.4),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
