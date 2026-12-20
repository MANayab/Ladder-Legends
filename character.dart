import 'dart:ui' show Color;

/// The six original, code-drawn characters.
enum GameCharacter {
  emberFox('Ember Fox', 'Quick, fiery and fearless.', Color(0xFFFF8A3D), Color(0xFFFFD54F)),
  lunaOwl('Luna Owl', 'Night flyer with a moon mark.', Color(0xFF4A90E2), Color(0xFFFFE082)),
  mossyTurtle('Mossy Turtle', 'Slow, steady and surprisingly lucky.', Color(0xFF5BBF6A), Color(0xFFA5D6A7)),
  coralAxolotl('Coral Axolotl', 'Feathery gills and a huge smile.', Color(0xFFFF8FB1), Color(0xFFFF5C8A)),
  boltRobot('Bolt Robot', 'Beep boop! Fully charged.', Color(0xFF9EA7B3), Color(0xFFFFD600)),
  maplePanda('Maple Panda', 'Cuddly red panda with a maple patch.', Color(0xFFD2552B), Color(0xFFE53935));

  const GameCharacter(this.displayName, this.blurb, this.primary, this.accent);

  final String displayName;
  final String blurb;
  final Color primary;
  final Color accent;
}
