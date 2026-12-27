import 'package:flutter/material.dart';

import '../../constants/branding.dart';

import '../../models/player_config.dart';
import '../../theme/game_theme.dart';
import '../painters/logo_painter.dart';
import '../widgets/common.dart';
import '../widgets/brand_footer.dart';
import 'how_to_play_screen.dart';
import 'player_setup_screen.dart';
import 'settings_screen.dart';
import 'stats_screen.dart';
import 'theme_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _play(BuildContext context) async {
    final mode = await showModalBottomSheet<GameMode>(
      context: context,
      showDragHandle: true,
      builder: (context) => const _ModeSheet(),
    );
    if (mode != null && context.mounted) {
      Navigator.of(context).push(fadeSlideRoute<void>(PlayerSetupScreen(mode: mode)));
    }
  }

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(fadeSlideRoute<void>(page));
  }

  @override
  Widget build(BuildContext context) {
    const titleColor = Color(0xFFF6EDC9);
    return Scaffold(
      body: ThemedBackground(
        child: SafeArea(
          child: ResponsiveBody(
            maxWidth: 480,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 8),
                const SizedBox(width: 150, height: 150, child: CustomPaint(painter: LogoPainter())),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF80502D), Color(0xFF684126), Color(0xFF432819)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE0B777), width: 1.4),
                    boxShadow: const [
                      BoxShadow(color: Color(0x88000000), blurRadius: 8, offset: Offset(0, 4)),
                    ],
                  ),
                  child: Column(
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          kAppName,
                          style: TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.w900,
                            color: titleColor,
                            shadows: const [Shadow(color: Color(0x44000000), blurRadius: 6, offset: Offset(0, 3))],
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(kGameDescriptor, textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      const Text(
                        kGameTagline,
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 14, fontStyle: FontStyle.italic, color: Color(0xFFF6EDC9)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 26),
                GameButton(
                  label: 'PLAY',
                  icon: Icons.play_arrow_rounded,
                  kind: ButtonKind.gold,
                  height: 66,
                  onPressed: () => _play(context),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: GameButton(
                        label: 'Players',
                        icon: Icons.groups_rounded,
                        onPressed: () => _open(context, const PlayerSetupScreen(editOnly: true)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: GameButton(
                        label: 'Theme',
                        icon: Icons.palette_rounded,
                        onPressed: () => _open(context, const ThemeScreen()),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: GameButton(
                        label: 'Settings',
                        icon: Icons.settings_rounded,
                        kind: ButtonKind.teal,
                        onPressed: () => _open(context, const SettingsScreen()),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: GameButton(
                        label: 'How to Play',
                        icon: Icons.menu_book_rounded,
                        kind: ButtonKind.teal,
                        onPressed: () => _open(context, const HowToPlayScreen()),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                GameButton(
                  label: 'Stats',
                  icon: Icons.emoji_events_rounded,
                  kind: ButtonKind.ghost,
                  onPressed: () => _open(context, const StatsScreen()),
                ),
                const SizedBox(height: 18),
                const BrandFooter(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeSheet extends StatelessWidget {
  const _ModeSheet();

  @override
  Widget build(BuildContext context) {
    const icons = {
      GameMode.passAndPlay: Icons.people_alt_rounded,
      GameMode.vsComputer: Icons.smart_toy_rounded,
      GameMode.quickMatch: Icons.bolt_rounded,
    };
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Choose a mode', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            for (final mode in GameMode.values)
              ListTile(
                minVerticalPadding: 12,
                leading: Icon(icons[mode], size: 32, color: kPurpleLight),
                title: Text(mode.label, style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text(mode.description),
                onTap: () => Navigator.of(context).pop(mode),
              ),
          ],
        ),
      ),
    );
  }
}
