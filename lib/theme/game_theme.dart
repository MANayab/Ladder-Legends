import 'package:flutter/material.dart';

// Brand palette used by buttons (UI redesign comes in a later phase).
const Color kPurple = Color(0xFF4527A0);
const Color kPurpleLight = Color(0xFF7E57C2);
const Color kGold = Color(0xFFFFC107);
const Color kTeal = Color(0xFF1DE9B6);
const Color kTealDark = Color(0xFF00897B);

/// Ladder materials: oak and brass, brushed steel and brass, teak and rope.
enum LadderStyle { oak, steel, teak }

enum DiceStyle { candy, neon, stone }

/// Tile finish: soft ceramic, dark lacquer, chiselled stone.
enum TileMaterial { ceramic, lacquer, stone }

/// The four snakes: Zig (banded), Zap (diamond-back), Mellow (dorsal stripe), Gloom (chevrons).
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
    required this.grout,
    required this.tileMaterial,
    required this.frameA,
    required this.frameB,
    required this.inlay,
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
  final Color grout;
  final TileMaterial tileMaterial;
  final Color frameA;
  final Color frameB;

  /// Thin inlay line around the board.
  final Color inlay;

  /// Opaque plate behind every square number, and the numeral colour on it.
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

  /// A restrained cool glow on the board frame (Nocturne only).
  final bool glow;

  bool get isDark => brightness == Brightness.dark;
}

const GameTheme kVerdantAtelier = GameTheme(
  id: 'candy',
  name: 'Verdant Atelier',
  tagline: 'Ivory ceramic, walnut and brass',
  brightness: Brightness.light,
  seed: Color(0xFF4F6F4A),
  background: [Color(0xFFF3EFE6), Color(0xFFE4E8DA)],
  tileA: Color(0xFFF7F3EA),
  tileB: Color(0xFFE3E7D6),
  tileStart: Color(0xFFCFDDBF),
  tileEnd: Color(0xFFE8D49A),
  grout: Color(0xFFC9C3AE),
  tileMaterial: TileMaterial.ceramic,
  frameA: Color(0xFF6B4A32),
  frameB: Color(0xFF4A3122),
  inlay: Color(0xFFB8924A),
  numberBg: Color(0xFF2F3A2E),
  numberFg: Color(0xFFF5F0E1),
  border: Color(0xFFB8924A),
  panel: Color(0xCCFBF8F0),
  ladderStyle: LadderStyle.oak,
  ladderRail: Color(0xFF8A5A33),
  ladderRung: Color(0xFFB5834F),
  ladderAccent: Color(0xFFB8924A),
  diceStyle: DiceStyle.candy,
  glow: false,
  snakes: [
    SnakePalette(Color(0xFF5E7F4F), Color(0xFF3E5A33)),
    SnakePalette(Color(0xFFB9893C), Color(0xFF8A6221)),
    SnakePalette(Color(0xFF3F7A7A), Color(0xFF2A5656)),
    SnakePalette(Color(0xFF6B4A6B), Color(0xFF4A3049)),
  ],
);

const GameTheme kNocturne = GameTheme(
  id: 'neon',
  name: 'Nocturne',
  tagline: 'Midnight lacquer and brushed steel',
  brightness: Brightness.dark,
  seed: Color(0xFF3B4C8A),
  background: [Color(0xFF0B1020), Color(0xFF141B33), Color(0xFF0E2230)],
  tileA: Color(0xFF151C36),
  tileB: Color(0xFF1B2442),
  tileStart: Color(0xFF1F4D4A),
  tileEnd: Color(0xFF5A4A22),
  grout: Color(0xFF0A0E1C),
  tileMaterial: TileMaterial.lacquer,
  frameA: Color(0xFF2A3350),
  frameB: Color(0xFF12172B),
  inlay: Color(0xFF8FB4D9),
  numberBg: Color(0xFF070A16),
  numberFg: Color(0xFFDCE6F5),
  border: Color(0xFF8FB4D9),
  panel: Color(0x66050814),
  ladderStyle: LadderStyle.steel,
  ladderRail: Color(0xFF9AA8BC),
  ladderRung: Color(0xFFC7D2E0),
  ladderAccent: Color(0xFFC9A24D),
  diceStyle: DiceStyle.neon,
  glow: true,
  snakes: [
    SnakePalette(Color(0xFF3FA58A), Color(0xFF2A7A65)),
    SnakePalette(Color(0xFFD39A3C), Color(0xFFA56E1A)),
    SnakePalette(Color(0xFF6EA8D8), Color(0xFF4A7FAE)),
    SnakePalette(Color(0xFFA9779A), Color(0xFF7B5070)),
  ],
);

const GameTheme kRelic = GameTheme(
  id: 'jungle',
  name: 'Relic',
  tagline: 'Weathered stone, bronze and teak',
  brightness: Brightness.dark,
  seed: Color(0xFF7A6232),
  background: [Color(0xFF1A1712), Color(0xFF2A241B), Color(0xFF1E2A22)],
  tileA: Color(0xFF8C8570),
  tileB: Color(0xFF7B7461),
  tileStart: Color(0xFF5E8C7B),
  tileEnd: Color(0xFFC9A24D),
  grout: Color(0xFF3A3529),
  tileMaterial: TileMaterial.stone,
  frameA: Color(0xFF8A6A3A),
  frameB: Color(0xFF4D3A1F),
  inlay: Color(0xFF5E8C7B),
  numberBg: Color(0xFF211D14),
  numberFg: Color(0xFFEFE4C6),
  border: Color(0xFF8A6A3A),
  panel: Color(0x66100E08),
  ladderStyle: LadderStyle.teak,
  ladderRail: Color(0xFF6B4A2A),
  ladderRung: Color(0xFF8C6A40),
  ladderAccent: Color(0xFFC2A878),
  diceStyle: DiceStyle.stone,
  glow: false,
  snakes: [
    SnakePalette(Color(0xFF4F8A6B), Color(0xFF356650)),
    SnakePalette(Color(0xFFB5612F), Color(0xFF853F15)),
    SnakePalette(Color(0xFFC8B27A), Color(0xFF9A8450)),
    SnakePalette(Color(0xFF5C6670), Color(0xFF3E464E)),
  ],
);

const String kJungleThemeId = 'jungle';

// The selector intentionally exposes only the Jungle theme. Legacy theme
// definitions remain above for compatibility with existing board rendering.
const List<GameTheme> kThemes = [kRelic];

ThemeData buildAppTheme(GameTheme t) {
  final scheme = ColorScheme.fromSeed(seedColor: t.seed, brightness: t.brightness);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: Colors.transparent,
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
