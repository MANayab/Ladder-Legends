import 'package:flutter/material.dart';

import '../../logic/board_generator.dart';
import '../../services/app_state.dart';
import '../../theme/game_theme.dart';
import '../painters/board_art_painter.dart';
import '../painters/board_painter.dart';
import '../widgets/common.dart';

class ThemeScreen extends StatelessWidget {
  const ThemeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      body: ThemedBackground(
        child: SafeArea(
          child: Column(
            children: [
              const ScreenHeader(title: 'Theme'),
              Expanded(
                child: ResponsiveBody(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < kThemes.length; i++) ...[
                        _ThemeCard(
                          theme: kThemes[i],
                          selected: app.themeIndex == i,
                          onTap: () => app.setTheme(i),
                        ),
                        const SizedBox(height: 14),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThemeCard extends StatelessWidget {
  const _ThemeCard({required this.theme, required this.selected, required this.onTap});

  final GameTheme theme;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const textColor = Color(0xFFF6EDC9);
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF80502D), Color(0xFF684126), Color(0xFF432819)],
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: selected ? kGold : theme.border.withValues(alpha: 0.5), width: selected ? 3.5 : 1.5),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 110,
              height: 110,
              child: Stack(
                children: [
                  Positioned.fill(child: CustomPaint(painter: BoardPainter(theme))),
                  Positioned.fill(
                    child: CustomPaint(painter: BoardArtPainter(theme: theme, layout: BoardPresets.easy)),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(theme.name, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: textColor)),
                  const SizedBox(height: 4),
                  Text(theme.tagline, style: TextStyle(fontSize: 14, color: textColor)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(selected ? Icons.check_circle_rounded : Icons.circle_outlined,
                          color: selected ? kGold : textColor.withValues(alpha: 0.6)),
                      const SizedBox(width: 6),
                      Text(selected ? 'Selected' : 'Tap to use',
                          style: TextStyle(fontWeight: FontWeight.w700, color: textColor)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
