import 'package:flutter/material.dart';

import '../../services/app_state.dart';
import '../widgets/common.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    Widget tile(String title, String subtitle, IconData icon, bool value, ValueChanged<bool> onChanged) {
      return SwitchListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        secondary: Icon(icon, size: 30),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Text(subtitle),
        value: value,
        onChanged: onChanged,
      );
    }

    return Scaffold(
      body: ThemedBackground(
        child: SafeArea(
          child: Column(
            children: [
              const ScreenHeader(title: 'Settings'),
              Expanded(
                child: ResponsiveBody(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Panel(
                        padding: const EdgeInsets.all(6),
                        child: Column(
                          children: [
                            tile('Extra turn on a 6', 'Roll again after throwing a six.', Icons.casino_rounded,
                                app.extraTurnOnSix, app.setExtraTurn),
                            const ListTile(
                              contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              leading: Icon(Icons.flag_rounded, size: 30),
                              title: Text('Exact roll to finish', style: TextStyle(fontWeight: FontWeight.w800)),
                              subtitle: Text('A player must land exactly on square 100 to win.'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Panel(
                        padding: const EdgeInsets.all(6),
                        child: Column(
                          children: [
                            tile('Sound effects', 'Dice, hops, snakes, ladders.', Icons.volume_up_rounded, app.sound,
                                app.setSound),
                            tile('Music', 'Calm background tune.', Icons.music_note_rounded, app.music, app.setMusic),
                            tile('Haptics', 'Vibrate on rolls and hops.', Icons.vibration_rounded, app.haptics,
                                app.setHaptics),
                            tile('Reduce effects', 'Use lighter board lighting and less visual depth.',
                                Icons.motion_photos_off_rounded, app.reduceEffects, app.setReduceEffects),
                            tile('Flat view', 'Turn off the board perspective tilt.', Icons.crop_square_rounded,
                                app.flatView, app.setFlatView),
                            ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              leading: const Icon(Icons.aspect_ratio_rounded, size: 30),
                              title: const Text('Board zoom / tilt', style: TextStyle(fontWeight: FontWeight.w800)),
                              subtitle: Text(switch (app.boardPresentation) {
                                1 => 'Full width · stronger tilt',
                                2 => 'Full width · flat',
                                _ => 'Full width · gentle tilt',
                              }),
                              trailing: DropdownButton<int>(
                                value: app.boardPresentation,
                                underline: const SizedBox.shrink(),
                                items: const [
                                  DropdownMenuItem(value: 0, child: Text('Gentle')),
                                  DropdownMenuItem(value: 1, child: Text('More tilt')),
                                  DropdownMenuItem(value: 2, child: Text('Flat')),
                                ],
                                onChanged: (value) {
                                  if (value != null) app.setBoardPresentation(value);
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Panel(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                        child: Column(
                          children: [
                            Text('NAYAB GAMES', style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w900, letterSpacing: 2.0)),
                            const SizedBox(height: 4),
                            Text('Developed by NAYAB GAMES', style: Theme.of(context).textTheme.bodyMedium),
                          ],
                        ),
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
