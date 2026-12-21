import '../models/board_layout.dart';
import '../models/game_rules.dart';
import '../models/player_config.dart';
import 'adventure_rules.dart';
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
    this.specialType,
    this.specialMessage,
    this.checkpointSquare,
    this.checkpointProtected = false,
  });

  final int playerIndex;
  final int roll;
  final int from;
  final List<int> steps;
  final int landing;
  final int finalSquare;
  final bool hitSnake;
  final bool climbedLadder;
  final bool won;
  final bool extraTurn;
  final bool blocked;
  final AdventureSquareType? specialType;
  final String? specialMessage;
  final int? checkpointSquare;
  final bool checkpointProtected;

  bool get moved => steps.isNotEmpty;
}

/// Pure-Dart rules of the game. No Flutter, no animation.
/// With no [adventureBoard], behaviour remains the original Classic rules.
class GameEngine {
  GameEngine({
    required this.layout,
    required List<PlayerConfig> players,
    this.rules = const GameRules(),
    this.adventureBoard,
    Dice? dice,
  })  : dice = dice ?? Dice(),
        players = [for (var i = 0; i < players.length; i++) PlayerState(i, players[i])],
        checkpointsPassed = List<int?>.filled(players.length, null);

  final BoardLayout layout;
  final GameRules rules;
  final Dice dice;
  final AdventureBoard? adventureBoard;
  final List<PlayerState> players;
  final List<int?> checkpointsPassed;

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
      blocked = true;
      target = from;
    }
    final steps = <int>[];
    for (var square = from + 1; square <= target; square++) {
      steps.add(square);
    }

    var finalSquare = target;
    var hitSnake = false;
    var climbed = false;
    var checkpointProtected = false;
    int? checkpointSquare;
    String? specialMessage;
    final adventure = adventureBoard;
    final specialType = blocked || adventure == null ? null : adventure.typeAt(target);

    if (adventure != null && !blocked) {
      final crossed = adventure.checkpoints.where((square) => square > from && square <= target).toList()..sort();
      if (crossed.isNotEmpty) checkpointSquare = crossed.last;
    }

    if (!blocked && target < 100) {
      final down = layout.snakes[target];
      final up = layout.ladders[target];
      if (down != null) {
        hitSnake = true;
        final checkpoint = checkpointSquare ?? checkpointsPassed[current];
        if (adventure != null && checkpoint != null && checkpoint < target) {
          finalSquare = checkpoint;
          checkpointProtected = true;
          specialMessage = 'Checkpoint shield! The snake was blocked; you land safely on square $checkpoint.';
        } else {
          finalSquare = down;
        }
      } else if (up != null) {
        climbed = true;
        finalSquare = up;
      } else if (adventure != null) {
        switch (specialType) {
          case AdventureSquareType.checkpoint:
            specialMessage = 'Checkpoint reached on square $target! Your progress is protected from a future snake.';
            break;
          case AdventureSquareType.treasure:
            finalSquare = (target + 2).clamp(1, 100).toInt();
            specialMessage = 'Treasure found on square $target! Move forward 2 squares to $finalSquare.';
            break;
          case AdventureSquareType.trap:
            finalSquare = (target - 2).clamp(1, 100).toInt();
            specialMessage = 'Trap on square $target! Move back 2 squares to $finalSquare.';
            break;
          case AdventureSquareType.portal:
            finalSquare = adventure.portals.containsKey(target)
                ? adventure.portals[target]!
                : adventure.portals.entries.firstWhere(
                    (entry) => entry.value == target,
                    orElse: () => MapEntry(target, target),
                  ).key;
            specialMessage = 'Portal on square $target! Travel to its paired square $finalSquare.';
            break;
          case null:
            break;
        }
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
      specialType: specialType,
      specialMessage: specialMessage,
      checkpointSquare: checkpointSquare,
      checkpointProtected: checkpointProtected,
    );
  }

  /// Applies a roll to the current player and advances the turn.
  MoveResult applyRoll(int roll) {
    assert(!isOver, 'The game is already over');
    final result = preview(roll);
    if (result.checkpointSquare != null) {
      checkpointsPassed[current] = result.checkpointSquare;
    }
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
