import 'package:flutter/material.dart';

import '../../theme/game_theme.dart';
import '../widgets/common.dart';

class HowToPlayScreen extends StatelessWidget {
  const HowToPlayScreen({super.key});

  static const List<(IconData, String, String)> _rules = [
    (Icons.flag_rounded, 'The goal', 'Be the first to reach square 100 at the top-left of the board.'),
    (Icons.casino_rounded, 'Roll and hop', 'Tap ROLL. Your token hops forward square by square. Everyone starts just off the board.'),
    (Icons.stairs_rounded, 'Ladders', 'Land on the bottom of a ladder and climb straight up to its top.'),
    (Icons.waves_rounded, 'Snakes', 'Land on a snake\'s head and slide down its body to the tail. Zig, Zap, Mellow and Gloom are friendly but slippery!'),
    (Icons.replay_rounded, 'Rolling a 6', 'With "Extra turn on a 6" switched on, a six lets you roll again.'),
    (Icons.check_circle_rounded, 'Exact finish', 'With "Exact roll to finish" switched on, you must hit 100 exactly. A roll that is too high keeps you where you are.'),
    (Icons.smart_toy_rounded, 'Computer players', 'Easy CPUs take whatever the die gives. Hard CPUs roll twice and keep the better result, so they are a little lucky.'),
    (Icons.groups_rounded, 'Modes', 'Pass & Play shares one phone. vs Computer adds CPU rivals. Quick Match uses a fresh random board every time.'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ThemedBackground(
        child: SafeArea(
          child: Column(
            children: [
              const ScreenHeader(title: 'How to Play'),
              Expanded(
                child: ResponsiveBody(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final rule in _rules) ...[
                        Panel(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(rule.$1, size: 30, color: kPurpleLight),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(rule.$2, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                                    const SizedBox(height: 3),
                                    Text(rule.$3, style: const TextStyle(fontSize: 15, height: 1.3)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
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
