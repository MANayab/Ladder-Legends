import 'package:flutter/material.dart';

import '../../models/player_config.dart';
import '../../theme/game_theme.dart';
import '../painters/character_painter.dart';
import '../widgets/character_avatar.dart';
import '../widgets/common.dart';
import '../widgets/confetti.dart';
import 'game_screen.dart';

/// One row of the final ranking.
class RankEntry {
  const RankEntry(this.player, this.position);

  final PlayerConfig player;
  final int position;
}

class WinnerScreen extends StatelessWidget {
  const WinnerScreen({super.key, required this.config, required this.ranking});

  final GameConfig config;
  final List<RankEntry> ranking;

  static const List<Color> _medals = [Color(0xFFFFC107), Color(0xFFB0BEC5), Color(0xFFCD7F32), Color(0xFF9575CD)];

  @override
  Widget build(BuildContext context) {
    final winner = ranking.first.player;
    return Scaffold(
      body: ThemedBackground(
        child: Stack(
          fit: StackFit.expand,
          children: [
            SafeArea(
              child: ResponsiveBody(
                maxWidth: 480,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.emoji_events_rounded, size: 56, color: kGold),
                    const SizedBox(height: 4),
                    CharacterAvatar(character: winner.character, size: 130, mood: Mood.happy, hop: true),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '${winner.name} wins!',
                        style: const TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w900,
                          shadows: [Shadow(color: Color(0x44000000), blurRadius: 6, offset: Offset(0, 3))],
                        ),
                      ),
                    ),
                    const Text('A true Ladder Legend!', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 18),
                    for (var i = 0; i < ranking.length; i++) ...[
                      Panel(
                        highlight: i == 0,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 16,
                              backgroundColor: _medals[i % _medals.length],
                              child: Text('${i + 1}',
                                  style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF2B1B3D))),
                            ),
                            const SizedBox(width: 10),
                            CharacterAvatar(
                              character: ranking[i].player.character,
                              size: 44,
                              animate: false,
                              mood: i == 0 ? Mood.happy : Mood.idle,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                ranking[i].player.isCpu ? '${ranking[i].player.name} (CPU)' : ranking[i].player.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                              ),
                            ),
                            Text(
                              ranking[i].position >= 100 ? 'Finished' : 'Square ${ranking[i].position}',
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    const SizedBox(height: 14),
                    GameButton(
                      label: 'Rematch',
                      icon: Icons.replay_rounded,
                      kind: ButtonKind.gold,
                      height: 60,
                      onPressed: () => Navigator.of(context).pushReplacement(
                        fadeSlideRoute<void>(GameScreen(config: config)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    GameButton(
                      label: 'Home',
                      icon: Icons.home_rounded,
                      onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
                    ),
                  ],
                ),
              ),
            ),
            const ConfettiOverlay(),
          ],
        ),
      ),
    );
  }
}
