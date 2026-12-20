import 'character.dart';

/// Lifetime statistics stored on the device.
class PlayerStats {
  PlayerStats({
    this.games = 0,
    this.humanWins = 0,
    this.cpuWins = 0,
    this.snakesHit = 0,
    this.laddersClimbed = 0,
    this.sixes = 0,
    List<int>? wins,
  }) : winsByCharacter = _fixLength(wins);

  int games;
  int humanWins;
  int cpuWins;
  int snakesHit;
  int laddersClimbed;
  int sixes;
  final List<int> winsByCharacter;

  static List<int> _fixLength(List<int>? source) {
    final out = List<int>.filled(GameCharacter.values.length, 0);
    if (source != null) {
      for (var i = 0; i < out.length && i < source.length; i++) {
        out[i] = source[i];
      }
    }
    return out;
  }

  Map<String, dynamic> toJson() => {
        'g': games,
        'hw': humanWins,
        'cw': cpuWins,
        's': snakesHit,
        'l': laddersClimbed,
        'six': sixes,
        'w': winsByCharacter,
      };

  factory PlayerStats.fromJson(Map<String, dynamic> j) {
    int n(String key) => (j[key] as num?)?.toInt() ?? 0;
    final raw = j['w'];
    final wins = raw is List ? [for (final e in raw) (e as num).toInt()] : <int>[];
    return PlayerStats(
      games: n('g'),
      humanWins: n('hw'),
      cpuWins: n('cw'),
      snakesHit: n('s'),
      laddersClimbed: n('l'),
      sixes: n('six'),
      wins: wins,
    );
  }
}
