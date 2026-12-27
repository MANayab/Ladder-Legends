import 'dart:math' as math;

import 'package:flutter/material.dart';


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

/// Layered Jungle Temple backdrop with a rope-ladder perimeter and canopy.
class ThemedBackground extends StatelessWidget {
  const ThemedBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    const cream = Color(0xFFF6EDC9);
    const gold = Color(0xFFFFD36A);
    const wood = Color(0xFF684126);
    final base = Theme.of(context);
    final jungleScheme = ColorScheme.fromSeed(
      seedColor: gold,
      brightness: Brightness.dark,
    ).copyWith(
      primary: gold,
      onPrimary: cream,
      secondary: gold,
      onSecondary: cream,
      surface: wood,
      onSurface: cream,
      onSurfaceVariant: cream,
    );
    final jungleTheme = base.copyWith(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: Colors.transparent,
      colorScheme: jungleScheme,
      textTheme: base.textTheme.apply(bodyColor: cream, displayColor: cream),
      primaryTextTheme: base.primaryTextTheme.apply(bodyColor: cream, displayColor: cream),
      iconTheme: const IconThemeData(color: cream),
      inputDecorationTheme: InputDecorationTheme(
        labelStyle: const TextStyle(color: cream),
        hintStyle: const TextStyle(color: cream),
        counterStyle: const TextStyle(color: cream),
        filled: true,
        fillColor: const Color(0xFF56351F),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: gold.withValues(alpha: 0.75)),
          borderRadius: BorderRadius.all(Radius.circular(14)),
        ),
        focusedBorder: const OutlineInputBorder(
          borderSide: BorderSide(color: gold, width: 2),
          borderRadius: BorderRadius.all(Radius.circular(14)),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          foregroundColor: const WidgetStatePropertyAll(cream),
          backgroundColor: const WidgetStatePropertyAll(wood),
          side: const WidgetStatePropertyAll(BorderSide(color: gold, width: 1.2)),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: wood,
        selectedColor: const Color(0xFF80502D),
        labelStyle: const TextStyle(color: cream),
        secondaryLabelStyle: const TextStyle(color: cream),
        side: const BorderSide(color: gold, width: 1),
      ),
    );
    return CustomPaint(
      painter: _JungleBackdropPainter(),
      child: Theme(
        data: jungleTheme,
        child: DefaultTextStyle(
          style: const TextStyle(color: cream),
          child: child,
        ),
      ),
    );
  }
}

class _JungleBackdropPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF102F26), Color(0xFF1E4934), Color(0xFF342D1D)],
        stops: [0, 0.58, 1],
      ).createShader(Offset.zero & size));
    // Distant temple silhouettes and layered jungle floor.
    final temple = Path()
      ..moveTo(size.width * 0.18, size.height * 0.32)
      ..lineTo(size.width * 0.18, size.height * 0.20)
      ..lineTo(size.width * 0.28, size.height * 0.12)
      ..lineTo(size.width * 0.38, size.height * 0.20)
      ..lineTo(size.width * 0.38, size.height * 0.32)
      ..close();
    canvas.drawPath(temple, Paint()..color = const Color(0xFF0A241D).withValues(alpha: 0.42));
    final floor = Path()
      ..moveTo(0, size.height * 0.78)
      ..quadraticBezierTo(size.width * 0.25, size.height * 0.68, size.width * 0.48, size.height * 0.79)
      ..quadraticBezierTo(size.width * 0.76, size.height * 0.88, size.width, size.height * 0.73)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(floor, Paint()..color = const Color(0xFF142D20).withValues(alpha: 0.62));
    // Rope-ladder frame: twin twisted rails and evenly spaced rungs.
    final rope = Paint()..color = const Color(0xFFB58A52)..style = PaintingStyle.stroke..strokeWidth = 3;
    for (final x in [9.0, size.width - 9]) {
      final rail = Path()..moveTo(x, 0)..lineTo(x, size.height);
      canvas.drawPath(rail, rope);
      for (var y = 18.0; y < size.height; y += 44) {
        canvas.drawLine(Offset(x - 2, y), Offset(x + 2, y + 4), Paint()
          ..color = const Color(0xFFE0BD7C)..strokeWidth = 1);
      }
    }
    // Hanging vines and broad leaves in the outer margins.
    for (var side = 0; side < 2; side++) {
      final x = side == 0 ? 18.0 : size.width - 18;
      final vine = Path()
        ..moveTo(x, -8)
        ..cubicTo(x + (side == 0 ? 20 : -20), size.height * 0.12,
            x + (side == 0 ? -12 : 12), size.height * 0.24, x, size.height * 0.34);
      canvas.drawPath(vine, Paint()..color = const Color(0xFF6E9B54)..style = PaintingStyle.stroke..strokeWidth = 2.4);
      for (var i = 0; i < 4; i++) {
        final leaf = Offset(x + (side == 0 ? 1 : -1) * (i.isEven ? 9 : -8), size.height * (0.06 + i * 0.07));
        canvas.save();
        canvas.translate(leaf.dx, leaf.dy);
        canvas.rotate((side == 0 ? 1 : -1) * 0.55);
        canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 18, height: 8),
            Paint()..color = i.isEven ? const Color(0xFF79A85C) : const Color(0xFF456F43));
        canvas.restore();
      }
    }
    // Canopy leaves across the top edge.
    for (var i = 0; i < 12; i++) {
      final x = size.width * i / 11;
      canvas.drawOval(Rect.fromCenter(center: Offset(x, 3 + (i.isEven ? 5 : 0)),
          width: size.width * 0.12, height: 22),
          Paint()..color = const Color(0xFF315F3B).withValues(alpha: 0.9));
    }
  }

  @override
  bool shouldRepaint(covariant _JungleBackdropPainter oldDelegate) => false;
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
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF80502D), Color(0xFF684126), Color(0xFF432819)],
          stops: [0, 0.48, 1],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: highlight ? const Color(0xFFFFD66E) : const Color(0xFFD0A56A),
          width: highlight ? 2.5 : 1.4,
        ),
        boxShadow: const [
          BoxShadow(color: Color(0x88000000), blurRadius: 10, offset: Offset(0, 5)),
          BoxShadow(color: Color(0x66E5BD7A), blurRadius: 0, spreadRadius: 1),
        ],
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
      height: 72,
      child: CustomPaint(
        painter: _HangingWoodSignPainter(),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 9, 16, 4),
          child: Row(
            children: [
              IconButton(
                iconSize: 28,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                color: const Color(0xFFF6EDC9),
                icon: const Icon(Icons.arrow_back_rounded),
                tooltip: 'Back',
                onPressed: onBack ?? () => Navigator.of(context).maybePop(),
              ),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900,
                    color: Color(0xFFF6EDC9), shadows: [Shadow(color: Color(0xAA241307), blurRadius: 3, offset: Offset(0, 2))]),
                ),
              ),
              const Icon(Icons.eco_rounded, color: Color(0xFF9BC46C), size: 25),
            ],
          ),
        ),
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
    final (colors, fg) = switch (kind) {
      ButtonKind.primary => (<Color>[const Color(0xFF80502D), const Color(0xFF59351F)], const Color(0xFFF6EDC9)),
      ButtonKind.gold => (<Color>[const Color(0xFF89552F), const Color(0xFF56351F)], const Color(0xFFF6EDC9)),
      ButtonKind.teal => (<Color>[const Color(0xFF536F3D), const Color(0xFF2F4B2D)], const Color(0xFFF6EDC9)),
      ButtonKind.ghost => (<Color>[const Color(0xFF80502D), const Color(0xFF59351F)], const Color(0xFFF6EDC9)),
    };
    final enabled = onPressed != null;
    final radius = BorderRadius.circular(12);
    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: colors, begin: Alignment.topCenter, end: Alignment.bottomCenter),
          borderRadius: radius,
          border: Border.all(color: const Color(0xFFE1B977), width: 2),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.38), blurRadius: 7, offset: const Offset(0, 5)),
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

/// Rope-suspended carved plank used for every section header.
class _HangingWoodSignPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rope = Paint()..color = const Color(0xFFC6A16A)..style = PaintingStyle.stroke..strokeWidth = 2.5;
    canvas.drawLine(const Offset(24, 0), const Offset(31, 18), rope);
    canvas.drawLine(Offset(size.width - 24, 0), Offset(size.width - 31, 18), rope);
    final rect = Rect.fromLTRB(5, 16, size.width - 5, size.height - 3);
    final plank = RRect.fromRectAndRadius(rect, const Radius.circular(10));
    canvas.drawRRect(plank, Paint()..shader = const LinearGradient(
      begin: Alignment.topCenter, end: Alignment.bottomCenter,
      colors: [Color(0xFF80502D), Color(0xFF684126), Color(0xFF432819)],
    ).createShader(rect));
    canvas.drawRRect(plank, Paint()..style = PaintingStyle.stroke..strokeWidth = 2
      ..color = const Color(0xFFE0B777));
    for (var i = 0; i < 4; i++) {
      final y = 25.0 + i * 9;
      canvas.drawLine(Offset(18, y), Offset(size.width - 18, y - 1.5),
        Paint()..color = const Color(0xFF4D2B19).withValues(alpha: 0.18)..strokeWidth = 1);
    }
    for (final x in [15.0, size.width - 15]) {
      canvas.drawCircle(Offset(x, size.height - 13), 2.3, Paint()..color = const Color(0xFFE9C98E));
    }
  }

  @override
  bool shouldRepaint(covariant _HangingWoodSignPainter oldDelegate) => false;
}
