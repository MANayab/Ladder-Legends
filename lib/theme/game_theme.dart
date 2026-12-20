import 'package:flutter/material.dart';

// Brand palette: deep purple, gold and teal.
const Color kPurple = Color(0xFF4527A0);
const Color kPurpleLight = Color(0xFF7E57C2);
const Color kGold = Color(0xFFFFC107);
const Color kTeal = Color(0xFF1DE9B6);
const Color kTealDark = Color(0xFF00897B);

enum LadderStyle { wood, vine, crystal }

enum DiceStyle { candy, neon, stone }

/// The four friendly snakes ("Slinkies").
enum SnakeSpecies {
  zig('Zig'),
  zap('Zap'),
  mellow('Mellow'),
  gloom('Gloom');

  const SnakeSpecies(this.label);
  final String label;
}

class SnakePalette {
  const SnakePalette(this.body, this.pattern);
  final Color body;
  final Color pattern;
}

class GameTheme {
  const GameTheme({
    required this.id,
    required this.name,
    required this.tagline,
    required this.brightness,
    required this.seed,
    required this.background,
    required this.tileA,
    required this.tileB,
    required this.tileStart,
    required this.tileEnd,
    required this.numberColor,
    required this.frameA,
    required this.frameB,
    required this.grout,
    required this.numberBg,
    required this.numberFg,
    required this.border,
    required this.panel,
    required this.ladderStyle,
    required this.ladderRail,
    required this.ladderRung,
    required this.ladderAccent,
    required this.diceStyle,
    required this.snakes,
    required this.glow,
  });

  final String id;
  final String name;
  final String tagline;
  final Brightness brightness;
  final Color seed;
  final List<Color> background;
  final Color tileA;
  final Color tileB;
  final Color tileStart;
  final Color tileEnd;
  final Color numberColor;
  final Color frameA;
  final Color frameB;
  final Color grout;
  final Color numberBg;
  final Color numberFg;
  final Color border;
  final Color panel;
  final LadderStyle ladderStyle;
  final Color ladderRail;
  final Color ladderRung;
  final Color ladderAccent;
  final DiceStyle diceStyle;
  final List<SnakePalette> snakes;
  final bool glow;

  bool get isDark => brightness == Brightness.dark;
}

const GameTheme kCandyMeadow = GameTheme(
  id: 'candy',
  name: 'Candy Meadow',
  tagline: 'Soft pastels and sweet vibes',
  brightness: Brightness.light,
  seed: Color(0xFF6A3DC8),
  background: [Color(0xFFFFE6F2), Color(0xFFEDE3FF), Color(0xFFDDF8F0)],
  tileA: Color(0xFFFFF0F6),
  tileB: Color(0xFFE3F4FF),
  tileStart: Color(0xFFBFF2D6),
  tileEnd: Color(0xFFFFE08A),
  numberColor: Color(0xFF6B4E8C),
  frameA: Color(0xFFFF9CC4),
  frameB: Color(0xFFB48CF2),
  grout: Color(0xFFE8B7D4),
  numberBg: Color(0xF2503A78),
  numberFg: Color(0xFFFFFFFF),
  border: Color(0xFFA77BD6),
  panel: Color(0xCCFFFFFF),
  ladderStyle: LadderStyle.wood,
  ladderRail: Color(0xFF9A5F2E),
  ladderRung: Color(0xFFC48A4A),
  ladderAccent: Color(0xFFFFE0B2),
  diceStyle: DiceStyle.candy,
  glow: false,
  snakes: [
    SnakePalette(Color(0xFF6FD6A0), Color(0xFF2FA86B)),
    SnakePalette(Color(0xFFFFB067), Color(0xFFFF7A1A)),
    SnakePalette(Color(0xFF9FA8FF), Color(0xFF5865E0)),
    SnakePalette(Color(0xFFD1A3E8), Color(0xFF8E4FB5)),
  ],
);

const GameTheme kNeonNight = GameTheme(
  id: 'neon',
  name: 'Neon Night',
  tagline: 'Dark board with glowing lights',
  brightness: Brightness.dark,
  seed: Color(0xFF7C4DFF),
  background: [Color(0xFF120A2B), Color(0xFF1E1052), Color(0xFF062A3A)],
  tileA: Color(0xFF1E1550),
  tileB: Color(0xFF2B1F75),
  tileStart: Color(0xFF0E5A55),
  tileEnd: Color(0xFF6B5410),
  numberColor: Color(0xFF8FEBFF),
  frameA: Color(0xFF00E5FF),
  frameB: Color(0xFF7C4DFF),
  grout: Color(0xFF090626),
  numberBg: Color(0xF2060321),
  numberFg: Color(0xFF7DF9FF),
  border: Color(0xFF00E5FF),
  panel: Color(0x66000000),
  ladderStyle: LadderStyle.crystal,
  ladderRail: Color(0xFF4DF3FF),
  ladderRung: Color(0xFFB2FFFF),
  ladderAccent: Color(0xFFFFFFFF),
  diceStyle: DiceStyle.neon,
  glow: true,
  snakes: [
    SnakePalette(Color(0xFF39FF88), Color(0xFF00B85C)),
    SnakePalette(Color(0xFFFFEA00), Color(0xFFFF9100)),
    SnakePalette(Color(0xFF00E5FF), Color(0xFF0091EA)),
    SnakePalette(Color(0xFFFF4DDA), Color(0xFFA100C2)),
  ],
);

const GameTheme kJungleRuins = GameTheme(
  id: 'jungle',
  name: 'Jungle Ruins',
  tagline: 'Mossy stones and tangled vines',
  brightness: Brightness.dark,
  seed: Color(0xFF2E7D32),
  background: [Color(0xFF12331F), Color(0xFF284A2A), Color(0xFF4A3A22)],
  tileA: Color(0xFF7E9266),
  tileB: Color(0xFF6C7F57),
  tileStart: Color(0xFF8FC27A),
  tileEnd: Color(0xFFD9B75A),
  numberColor: Color(0xFFF6EDC9),
  frameA: Color(0xFF9A6A35),
  frameB: Color(0xFF5A381B),
  grout: Color(0xFF3B4630),
  numberBg: Color(0xF22B2618),
  numberFg: Color(0xFFF6EDC9),
  border: Color(0xFFC9A25A),
  panel: Color(0x55000000),
  ladderStyle: LadderStyle.vine,
  ladderRail: Color(0xFF3E8E41),
  ladderRung: Color(0xFF8D6E3F),
  ladderAccent: Color(0xFF9CCC65),
  diceStyle: DiceStyle.stone,
  glow: false,
  snakes: [
    SnakePalette(Color(0xFF8BC34A), Color(0xFF558B2F)),
    SnakePalette(Color(0xFFFF9800), Color(0xFFE65100)),
    SnakePalette(Color(0xFF26A69A), Color(0xFF00796B)),
    SnakePalette(Color(0xFF8D6E63), Color(0xFF4E342E)),
  ],
);

const List<GameTheme> kThemes = [kCandyMeadow, kNeonNight, kJungleRuins];

ThemeData buildAppTheme(GameTheme t) {
  final scheme = ColorScheme.fromSeed(seedColor: t.seed, brightness: t.brightness);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: Colors.transparent,
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
