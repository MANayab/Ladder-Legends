import 'package:flutter/material.dart';

import '../../services/app_state.dart';
import '../widgets/common.dart';
import '../widgets/brand_footer.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    Widget tile(String title, String subtitle, IconData icon, bool value, ValueChanged<bool> onChanged) {
      return Material(
        type: MaterialType.transparency,
        child: SwitchListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          secondary: Icon(icon, size: 30, color: const Color(0xFFF6EDC9)),
          title: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          subtitle: Text(subtitle, style: const TextStyle(fontSize: 14)),
          value: value,
          onChanged: onChanged,
        ),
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
                              leading: Icon(Icons.flag_rounded, size: 30, color: Color(0xFFF6EDC9)),
                              title: Text('Exact roll to finish', style: TextStyle(fontWeight: FontWeight.w800)),
                              subtitle: Text('A player must land exactly on square 100 to win.', style: TextStyle(fontSize: 14)),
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
                              leading: const Icon(Icons.aspect_ratio_rounded, size: 30, color: Color(0xFFFFD36A)),
                              title: const Text('Board zoom / tilt', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                              subtitle: Text(switch (app.boardPresentation) {
                                1 => 'Full width · stronger tilt',
                                2 => 'Full width · flat',
                                _ => 'Full width · gentle tilt',
                              }, style: const TextStyle(fontSize: 14)),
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
                          children: const [BrandFooter()],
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
