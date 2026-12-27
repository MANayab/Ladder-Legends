import 'package:flutter/material.dart';

import '../../models/character.dart';
import '../../services/app_state.dart';
import '../../theme/game_theme.dart';
import '../widgets/character_avatar.dart';
import '../widgets/common.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  Future<void> _confirmReset(BuildContext context, AppState app) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset statistics?'),
        content: const Text('All wins and totals will be erased from this device.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Reset')),
        ],
      ),
    );
    if (ok == true) app.resetStats();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.stats;
    Widget stat(IconData icon, String label, int value) {
      return Panel(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: kPurpleLight, size: 28),
            const SizedBox(height: 4),
            Text('$value', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
            Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          ],
        ),
      );
    }

    return Scaffold(
      body: ThemedBackground(
        child: SafeArea(
          child: Column(
            children: [
              const ScreenHeader(title: 'Stats'),
              Expanded(
                child: ResponsiveBody(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(child: stat(Icons.sports_esports_rounded, 'Games played', s.games)),
                          const SizedBox(width: 10),
                          Expanded(child: stat(Icons.person_rounded, 'Human wins', s.humanWins)),
                          const SizedBox(width: 10),
                          Expanded(child: stat(Icons.smart_toy_rounded, 'CPU wins', s.cpuWins)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(child: stat(Icons.waves_rounded, 'Snakes met', s.snakesHit)),
                          const SizedBox(width: 10),
                          Expanded(child: stat(Icons.stairs_rounded, 'Ladders climbed', s.laddersClimbed)),
                          const SizedBox(width: 10),
                          Expanded(child: stat(Icons.casino_rounded, 'Sixes rolled', s.sixes)),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Panel(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        child: const Align(
                          alignment: Alignment.centerLeft,
                          child: Text('Wins by character',
                            style: TextStyle(color: Color(0xFFF6EDC9), fontSize: 18, fontWeight: FontWeight.w900)),
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final c in GameCharacter.values) ...[
                        Panel(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          child: Row(
                            children: [
                              CharacterAvatar(character: c, size: 48, animate: false),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(c.displayName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                              ),
                              Text('${s.winsByCharacter[c.index]}',
                                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      const SizedBox(height: 8),
                      GameButton(
                        label: 'Reset stats',
                        icon: Icons.delete_outline_rounded,
                        kind: ButtonKind.ghost,
                        onPressed: () => _confirmReset(context, app),
                      ),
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
