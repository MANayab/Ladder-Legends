/// Rule switches that can be changed in Settings.
class GameRules {
  const GameRules({this.extraTurnOnSix = true, this.exactFinish = false});

  /// Rolling a 6 gives the same player another turn.
  final bool extraTurnOnSix;

  /// The token must land exactly on square 100 to win.
  final bool exactFinish;
}
