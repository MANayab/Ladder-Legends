import 'dart:math' as math;

import '../models/board_layout.dart';
import '../models/game_rules.dart';
import 'board_generator.dart';

/// Versioned 32-bit LCG for cross-platform deterministic generation.
class AdventureRandom {
  AdventureRandom(int seed)
      : _state = (seed & 0xffffffff) == 0 ? 0x6d2b79f5 : seed & 0xffffffff;

  int _state;

  int nextInt(int max) {
    if (max <= 0) throw ArgumentError.value(max, 'max');
    _state = (_state * 1664525 + 1013904223) & 0xffffffff;
    return _state % max;
  }

  void shuffle<T>(List<T> values) {
    for (var i = values.length - 1; i > 0; i--) {
      final j = nextInt(i + 1);
      final value = values[i];
      values[i] = values[j];
      values[j] = value;
    }
  }
}

enum AdventureSquareType { checkpoint, treasure, trap, portal }

class AdventureBoard {
  AdventureBoard({
    required this.seed,
    required this.baseLayout,
    required Set<int> checkpoints,
    required Set<int> treasures,
    required Set<int> traps,
    required Map<int, int> portals,
  })  : checkpoints = Set<int>.unmodifiable(checkpoints),
        treasures = Set<int>.unmodifiable(treasures),
        traps = Set<int>.unmodifiable(traps),
        portals = Map<int, int>.unmodifiable(portals);

  final int seed;
  final BoardLayout baseLayout;
  final Set<int> checkpoints;
  final Set<int> treasures;
  final Set<int> traps;
  final Map<int, int> portals;

  AdventureSquareType? typeAt(int square) {
    if (checkpoints.contains(square)) return AdventureSquareType.checkpoint;
    if (treasures.contains(square)) return AdventureSquareType.treasure;
    if (traps.contains(square)) return AdventureSquareType.trap;
    if (portals.containsKey(square) || portals.containsValue(square)) {
      return AdventureSquareType.portal;
    }
    return null;
  }
}

class AdventureBoardValidator {
  AdventureBoardValidator._();

  static List<String> validate(AdventureBoard board) {
    final errors = <String>[];
    errors.addAll(BoardValidator.validate(board.baseLayout).map((problem) => 'Base board: ' + problem));
    if (board.checkpoints.length != 4) errors.add('Expected exactly 4 checkpoints');
    if (board.treasures.length != 3) errors.add('Expected exactly 3 treasures');
    if (board.traps.length != 3) errors.add('Expected exactly 3 traps');
    if (board.portals.length != 2) errors.add('Expected exactly 2 directed portal pairs');

    final endpoints = <int>{
      ...board.baseLayout.snakes.keys,
      ...board.baseLayout.snakes.values,
      ...board.baseLayout.ladders.keys,
      ...board.baseLayout.ladders.values,
    };
    final specials = <int>[
      ...board.checkpoints,
      ...board.treasures,
      ...board.traps,
      ...board.portals.keys,
      ...board.portals.values,
    ];
    if (specials.length != 14 || specials.toSet().length != 14) {
      errors.add('Special squares must contain 14 unique cells');
    }
    for (final square in specials) {
      if (square < 6 || square > 95) errors.add('Special square is outside the safe interior: ' + square.toString());
      if (endpoints.contains(square)) errors.add('Special square overlaps a snake or ladder endpoint: ' + square.toString());
    }
    for (var i = 0; i < specials.length; i++) {
      for (var j = i + 1; j < specials.length; j++) {
        if ((specials[i] - specials[j]).abs() < 2) {
          errors.add('Special squares are too close: ' + specials[i].toString() + ', ' + specials[j].toString());
        }
      }
    }

    final forward = board.portals.entries.where((entry) => entry.key < entry.value).toList();
    final backward = board.portals.entries.where((entry) => entry.key > entry.value).toList();
    if (forward.length != 1 || backward.length != 1) {
      errors.add('Portals must contain one forward pair and one backward pair');
    }
    for (final portal in board.portals.entries) {
      final distance = (portal.key - portal.value).abs();
      if (distance < 6 || distance > 10) errors.add('Portal distance must be 6–10 squares');
    }
    if (board.portals.keys.toSet().intersection(board.portals.values.toSet()).isNotEmpty) {
      errors.add('A portal destination cannot be another portal source');
    }
    return errors;
  }
}

class AdventureBoardGenerator {
  AdventureBoardGenerator._();

  static const int algorithmVersion = 1;
  static const int maxAttempts = 2000;

  static AdventureBoard generate({required int seed, required BoardLayout baseLayout}) {
    final random = AdventureRandom(seed);
    final blocked = <int>{
      ...baseLayout.snakes.keys,
      ...baseLayout.snakes.values,
      ...baseLayout.ladders.keys,
      ...baseLayout.ladders.values,
    };
    final candidates = [
      for (var square = 6; square <= 95; square++)
        if (!blocked.contains(square)) square,
    ];

    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      final pool = List<int>.of(candidates);
      random.shuffle(pool);
      final portals = _pickPortals(pool, random);
      if (portals == null) continue;

      final endpoints = <int>[...portals.keys, ...portals.values];
      final other = <int>[];
      for (final square in pool) {
        if (endpoints.contains(square)) continue;
        if (endpoints.every((picked) => (picked - square).abs() >= 2) &&
            other.every((picked) => (picked - square).abs() >= 2)) {
          other.add(square);
          if (other.length == 10) break;
        }
      }
      if (other.length != 10) continue;

      final board = AdventureBoard(
        seed: seed,
        baseLayout: baseLayout,
        checkpoints: other.take(4).toSet(),
        treasures: other.skip(4).take(3).toSet(),
        traps: other.skip(7).take(3).toSet(),
        portals: portals,
      );
      if (AdventureBoardValidator.validate(board).isEmpty) return board;
    }

    final fallback = AdventureBoard(
      seed: seed,
      baseLayout: baseLayout,
      checkpoints: const {19, 24, 26, 32},
      treasures: const {35, 37, 48},
      traps: const {65, 67, 70},
      portals: const {6: 12, 16: 9},
    );
    final fallbackErrors = AdventureBoardValidator.validate(fallback);
    if (fallbackErrors.isEmpty) return fallback;
    throw StateError('Adventure generation exhausted retries and fallback is invalid: ' + fallbackErrors.join('; '));
  }

  static Map<int, int>? _pickPortals(List<int> pool, AdventureRandom random) {
    for (var attempt = 0; attempt < 500; attempt++) {
      final a = pool[random.nextInt(pool.length)];
      final b = pool[random.nextInt(pool.length)];
      if (a == b || (a - b).abs() < 6 || (a - b).abs() > 10) continue;
      final forwardFrom = math.min(a, b).toInt();
      final forwardTo = math.max(a, b).toInt();

      final c = pool[random.nextInt(pool.length)];
      final d = pool[random.nextInt(pool.length)];
      if (c == d || (c - d).abs() < 6 || (c - d).abs() > 10) continue;
      final backwardFrom = math.max(c, d).toInt();
      final backwardTo = math.min(c, d).toInt();
      final endpoints = [forwardFrom, forwardTo, backwardFrom, backwardTo];
      if (endpoints.toSet().length != 4) continue;
      var spaced = true;
      for (var i = 0; i < endpoints.length; i++) {
        for (var j = i + 1; j < endpoints.length; j++) {
          if ((endpoints[i] - endpoints[j]).abs() < 2) spaced = false;
        }
      }
      if (!spaced) continue;
      return {forwardFrom: forwardTo, backwardFrom: backwardTo};
    }
    return null;
  }
}

class AdventureTurnResult {
  const AdventureTurnResult({
    required this.playerIndex,
    required this.roll,
    required this.from,
    required this.landing,
    required this.finalSquare,
    required this.blocked,
    required this.won,
    required this.extraTurn,
    required this.hitSnake,
    required this.checkpointProtected,
    required this.climbedLadder,
    required this.specialType,
  });

  final int playerIndex;
  final int roll;
  final int from;
  final int landing;
  final int finalSquare;
  final bool blocked;
  final bool won;
  final bool extraTurn;
  final bool hitSnake;
  final bool checkpointProtected;
  final bool climbedLadder;
  final AdventureSquareType? specialType;
}

class AdventureGame {
  AdventureGame({
    required this.board,
    required int playerCount,
    this.rules = const GameRules(),
  })  : positions = List<int>.filled(_validatePlayerCount(playerCount), 0),
        checkpointsPassed = List<int?>.filled(playerCount, null);

  final AdventureBoard board;
  final GameRules rules;
  final List<int> positions;
  final List<int?> checkpointsPassed;

  int current = 0;
  int? winner;
  int turns = 0;

  bool get isOver => winner != null;

  static int _validatePlayerCount(int count) {
    if (count < 2 || count > 4) throw ArgumentError.value(count, 'playerCount');
    return count;
  }

  AdventureTurnResult applyRoll(int roll) {
    if (roll < 1 || roll > 6) throw ArgumentError.value(roll, 'roll');
    if (isOver) throw StateError('The game is already over');

    final player = current;
    final from = positions[player];
    var landing = from + roll;
    var blocked = false;
    if (landing > 100) {
      landing = from;
      blocked = true;
    }

    if (!blocked) {
      final crossed = board.checkpoints.where((square) => square > from && square <= landing).toList()..sort();
      if (crossed.isNotEmpty) checkpointsPassed[player] = crossed.last;
    }

    var finalSquare = landing;
    var hitSnake = false;
    var checkpointProtected = false;
    var climbedLadder = false;
    final specialType = blocked ? null : board.typeAt(landing);

    if (!blocked && landing < 100) {
      final snakeTail = board.baseLayout.snakes[landing];
      final ladderTop = board.baseLayout.ladders[landing];
      if (snakeTail != null) {
        hitSnake = true;
        final checkpoint = checkpointsPassed[player];
        if (checkpoint != null && checkpoint < landing) {
          finalSquare = checkpoint;
          checkpointProtected = true;
        } else {
          finalSquare = snakeTail;
        }
      } else if (ladderTop != null) {
        climbedLadder = true;
        finalSquare = ladderTop;
      } else {
        switch (specialType) {
          case AdventureSquareType.treasure:
            final bonus = landing + 2;
            finalSquare = bonus > 100 ? landing : math.min(100, bonus).toInt();
            break;
          case AdventureSquareType.trap:
            finalSquare = math.max(1, landing - 2).toInt();
            break;
          case AdventureSquareType.portal:
            finalSquare = board.portals.containsKey(landing)
                ? board.portals[landing]!
                : board.portals.entries.firstWhere(
                    (entry) => entry.value == landing,
                    orElse: () => MapEntry(landing, landing),
                  ).key;
            break;
          case AdventureSquareType.checkpoint:
          case null:
            break;
        }
      }
    }

    final won = finalSquare == 100;
    final extraTurn = rules.extraTurnOnSix && roll == 6 && !won;
    positions[player] = finalSquare;
    turns++;
    if (won) {
      winner = player;
    } else if (!extraTurn) {
      current = (current + 1) % positions.length;
    }

    return AdventureTurnResult(
      playerIndex: player,
      roll: roll,
      from: from,
      landing: landing,
      finalSquare: finalSquare,
      blocked: blocked,
      won: won,
      extraTurn: extraTurn,
      hitSnake: hitSnake,
      checkpointProtected: checkpointProtected,
      climbedLadder: climbedLadder,
      specialType: specialType,
    );
  }
}
