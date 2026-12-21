/// Rules that can be changed during play. Exact finish is a fixed classic rule.
class GameRules {
  const GameRules({this.extraTurnOnSix = true});

  /// Rolling a 6 gives the same player another turn.
  final bool extraTurnOnSix;
}
