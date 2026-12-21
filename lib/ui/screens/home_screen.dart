import 'package:flutter/material.dart';

import '../../models/player_config.dart';
import '../../services/app_state.dart';
import '../../theme/game_theme.dart';
import '../painters/logo_painter.dart';
import '../widgets/common.dart';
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
    final t = AppScope.of(context).theme;
    final titleColor = t.isDark ? kGold : kPurple;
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
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'Ladder Legends',
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w900,
                      color: titleColor,
                      shadows: const [Shadow(color: Color(0x44000000), blurRadius: 6, offset: Offset(0, 3))],
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                const Text('Snake & Ladder Board Game', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(
                  'Roll. Climb. Become a Legend.',
                  style: TextStyle(fontSize: 14, fontStyle: FontStyle.italic, color: t.isDark ? kTeal : kTealDark),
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
                Text(
                  'NAYAB GAMES',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 3.0,
                    color: titleColor.withValues(alpha: 0.72),
                  ),
                ),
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
