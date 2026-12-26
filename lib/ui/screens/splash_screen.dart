import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../constants/branding.dart';
import '../../services/app_state.dart';
import '../../theme/game_theme.dart';
import '../painters/logo_painter.dart';
import '../widgets/common.dart';
import 'home_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));

  @override
  void initState() {
    super.initState();
    _controller.forward().whenComplete(_go);
  }

  void _go() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(fadeSlideRoute<void>(const HomeScreen()));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).theme;
    final titleColor = t.isDark ? kGold : kPurple;
    final width = MediaQuery.of(context).size.width;
    final logo = math.min(width * 0.55, math.min(240.0, MediaQuery.of(context).size.height * 0.25));
    return Scaffold(
      body: ThemedBackground(
        child: Center(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final pop = Curves.elasticOut.transform(math.min(1.0, _controller.value * 1.6));
              final fade = Curves.easeIn.transform(((_controller.value - 0.35) / 0.4).clamp(0.0, 1.0).toDouble());
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Transform.scale(
                    scale: 0.4 + 0.6 * pop,
                    child: SizedBox(width: logo, height: logo, child: const CustomPaint(painter: LogoPainter())),
                  ),
                  const SizedBox(height: 12),
                  Opacity(
                    opacity: fade,
                    child: Column(
                      children: [
                        Text(
                          kAppName,
                          style: TextStyle(
                            fontSize: 38,
                            fontWeight: FontWeight.w900,
                            color: titleColor,
                            shadows: const [Shadow(color: Color(0x55000000), blurRadius: 6, offset: Offset(0, 3))],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(kStudioWordmark, textAlign: TextAlign.center, style: TextStyle(
                          fontSize: 22, fontWeight: FontWeight.w600, letterSpacing: 3.0,
                          color: t.isDark ? Colors.white.withValues(alpha: 0.90) : const Color(0xFF241C33),
                        )),
                        const SizedBox(height: 3),
                        Text(kSplashCreditLine, textAlign: TextAlign.center, style: TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600,
                          color: t.isDark ? Colors.white.withValues(alpha: 0.90) : const Color(0xFF241C33),
                        )),
                        const SizedBox(height: 5),
                        const Text(kGameDescriptor, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 10),
                        Text(
                          kGameTagline,
                          style: TextStyle(fontSize: 15, fontStyle: FontStyle.italic, color: t.isDark ? kTeal : kTealDark),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
