import '../models/board_layout.dart';
import '../models/game_rules.dart';
import '../models/player_config.dart';
import 'dice.dart';

/// Runtime state of one player. Position 0 means "not on the board yet".
class PlayerState {
  PlayerState(this.index, this.config);

  final int index;
  final PlayerConfig config;
  int position = 0;
}

/// Everything the UI needs to animate one turn.
class MoveResult {
  const MoveResult({
    required this.playerIndex,
    required this.roll,
    required this.from,
    required this.steps,
    required this.landing,
    required this.finalSquare,
    required this.hitSnake,
    required this.climbedLadder,
    required this.won,
    required this.extraTurn,
    required this.blocked,
  });

  final int playerIndex;
  final int roll;
  final int from;

  /// Squares the token hops over, one by one (empty when blocked).
  final List<int> steps;

  /// Square reached by hopping, before any snake or ladder.
  final int landing;

  /// Square where the token ends the turn, after any snake or ladder.
  final int finalSquare;
  final bool hitSnake;
  final bool climbedLadder;
  final bool won;
  final bool extraTurn;

  /// Exact finish is on and the roll was too high.
  final bool blocked;

  bool get moved => steps.isNotEmpty;
}

/// Pure-Dart rules of the game. No Flutter, no animation.
class GameEngine {
  GameEngine({
    required this.layout,
    required List<PlayerConfig> players,
    this.rules = const GameRules(),
    Dice? dice,
  })  : dice = dice ?? Dice(),
        players = [for (var i = 0; i < players.length; i++) PlayerState(i, players[i])];

  final BoardLayout layout;
  final GameRules rules;
  final Dice dice;
  final List<PlayerState> players;

  int current = 0;
  int? winner;
  int turns = 0;

  PlayerState get currentPlayer => players[current];
  bool get isOver => winner != null;

  /// Calculates a move for the current player without changing anything.
  MoveResult preview(int roll) {
    final player = players[current];
    final from = player.position;
    var target = from + roll;
    var blocked = false;
    if (target > 100) {
      if (rules.exactFinish) {
        blocked = true;
        target = from;
      } else {
        target = 100;
      }
    }
    final steps = <int>[];
    for (var s = from + 1; s <= target; s++) {
      steps.add(s);
    }
    var finalSquare = target;
    var hitSnake = false;
    var climbed = false;
    if (!blocked && target < 100) {
      final down = layout.snakes[target];
      final up = layout.ladders[target];
      if (down != null) {
        hitSnake = true;
        finalSquare = down;
      } else if (up != null) {
        climbed = true;
        finalSquare = up;
      }
    }
    final won = finalSquare == 100;
    return MoveResult(
      playerIndex: current,
      roll: roll,
      from: from,
      steps: steps,
      landing: target,
      finalSquare: finalSquare,
      hitSnake: hitSnake,
      climbedLadder: climbed,
      won: won,
      extraTurn: rules.extraTurnOnSix && roll == 6 && !won,
      blocked: blocked,
    );
  }

  /// Applies a roll to the current player and advances the turn.
  MoveResult applyRoll(int roll) {
    assert(!isOver, 'The game is already over');
    final result = preview(roll);
    players[current].position = result.finalSquare;
    turns++;
    if (result.won) {
      winner = current;
    } else if (!result.extraTurn) {
      current = (current + 1) % players.length;
    }
    return result;
  }

  /// Winner first, then everyone else by how far they got.
  List<PlayerState> ranking() {
    final list = List<PlayerState>.of(players);
    list.sort((a, b) {
      if (a.index == winner) return -1;
      if (b.index == winner) return 1;
      final byPosition = b.position.compareTo(a.position);
      return byPosition != 0 ? byPosition : a.index.compareTo(b.index);
    });
    return list;
  }
}
