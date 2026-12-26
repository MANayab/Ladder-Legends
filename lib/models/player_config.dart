import 'character.dart';

enum AiLevel { easy, hard }

enum GameMode { passAndPlay, vsComputer, quickMatch }

enum BoardDifficulty { easy, classic, hard, random }

enum GameVariant { classic, adventure }

extension GameVariantText on GameVariant {
  String get label => this == GameVariant.classic ? 'Classic' : 'Adventure';
  String get description => this == GameVariant.classic
      ? 'Classic snakes and ladders.'
      : 'Discover checkpoints, treasure, traps and paired portals.';
}

extension GameModeText on GameMode {
  String get label => switch (this) {
        GameMode.passAndPlay => 'Pass & Play',
        GameMode.vsComputer => 'vs Computer',
        GameMode.quickMatch => 'Quick Match',
      };

  String get description => switch (this) {
        GameMode.passAndPlay => 'Share one phone with friends and family.',
        GameMode.vsComputer => 'Race against Easy or Hard computer players.',
        GameMode.quickMatch => 'Jump in fast on a brand-new random board.',
      };
}

extension BoardDifficultyText on BoardDifficulty {
  String get label => switch (this) {
        BoardDifficulty.easy => 'Easy',
        BoardDifficulty.classic => 'Classic',
        BoardDifficulty.hard => 'Hard',
        BoardDifficulty.random => 'Random',
      };
}

extension AiLevelText on AiLevel {
  String get label => this == AiLevel.easy ? 'Easy' : 'Hard';
}

/// One seat at the table.
class PlayerConfig {
  PlayerConfig({
    required this.name,
    required this.character,
    this.isCpu = false,
    this.ai = AiLevel.easy,
  });

  String name;
  GameCharacter character;
  bool isCpu;
  AiLevel ai;

  PlayerConfig copy() => PlayerConfig(name: name, character: character, isCpu: isCpu, ai: ai);

  Map<String, dynamic> toJson() => {
        'name': name,
        'c': character.index,
        'cpu': isCpu,
        'ai': ai.index,
      };

  factory PlayerConfig.fromJson(Map<String, dynamic> json) {
    final c = ((json['c'] as num?)?.toInt() ?? 0).clamp(0, GameCharacter.values.length - 1).toInt();
    final a = ((json['ai'] as num?)?.toInt() ?? 0).clamp(0, AiLevel.values.length - 1).toInt();
    return PlayerConfig(
      name: (json['name'] as String?) ?? 'Player',
      character: GameCharacter.values[c],
      isCpu: (json['cpu'] as bool?) ?? false,
      ai: AiLevel.values[a],
    );
  }
}

/// Everything needed to start (or rematch) a game.
class GameConfig {
  GameConfig({
    required List<PlayerConfig> players,
    required this.mode,
    required this.board,
    this.variant = GameVariant.classic,
  }) : players = List<PlayerConfig>.unmodifiable(players.map((p) => p.copy()));

  final List<PlayerConfig> players;
  final GameMode mode;
  final BoardDifficulty board;
  final GameVariant variant;
}
