import '../models/player_config.dart';
import 'game_engine.dart';

/// Snakes and Ladders has no real decisions, so the computer levels differ in luck:
/// Easy takes whatever the die gives. Hard rolls twice and keeps the better result.
class AiPlayer {
  AiPlayer._();

  static int chooseRoll(GameEngine engine, AiLevel level) {
    final first = engine.dice.roll();
    if (level == AiLevel.easy) return first;
    final second = engine.dice.roll();
    return _score(engine, second) > _score(engine, first) ? second : first;
  }

  static double _score(GameEngine engine, int roll) {
    final r = engine.preview(roll);
    var score = r.finalSquare.toDouble();
    if (r.won) score += 1000;
    if (r.climbedLadder) score += 5;
    if (r.hitSnake) score -= 5;
    if (r.extraTurn) score += 3;
    return score;
  }
}
