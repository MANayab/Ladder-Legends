import 'dart:math' as math;

import '../models/board_layout.dart';
import '../models/player_config.dart';
import 'board_geometry.dart';

/// Checks that a layout is fair and playable.
class BoardValidator {
  BoardValidator._();

  /// Returns a list of problems. An empty list means the layout is valid.
  static List<String> validate(BoardLayout layout) {
    final errors = <String>[];
    final used = <int>{};

    void check(int from, int to, String kind, {required bool up}) {
      if (from < 2 || from > 99) errors.add('$kind start $from is out of range (2-99)');
      if (to < 2 || to > 99) errors.add('$kind end $to is out of range (2-99)');
      if (up ? to <= from : to >= from) errors.add('$kind $from -> $to points the wrong way');
      if (BoardGeometry.cellOf(from).row == BoardGeometry.cellOf(to).row) {
        errors.add('$kind $from -> $to stays on the same row');
      }
      if (!used.add(from)) errors.add('Square $from is used twice');
      if (!used.add(to)) errors.add('Square $to is used twice');
    }

    layout.snakes.forEach((head, tail) => check(head, tail, 'Snake', up: false));
    layout.ladders.forEach((base, top) => check(base, top, 'Ladder', up: true));

    // Every endpoint is unique, so no jump can end on another jump's start:
    // chains and loops are impossible once there are no "used twice" errors.
    if (errors.isEmpty && !isWinnable(layout)) {
      errors.add('Board is not winnable');
    }
    return errors;
  }

  /// True when square 100 can be reached from the start and nobody can get stuck.
  /// Uses the strict exact-finish rule, so it is also valid for the relaxed rule.
  static bool isWinnable(BoardLayout layout) {
    int resolve(int square) => layout.snakes[square] ?? layout.ladders[square] ?? square;

    int? next(int from, int roll) {
      final t = from + roll;
      if (t > 100) return null;
      return t == 100 ? 100 : resolve(t);
    }

    final reach = List<bool>.filled(101, false);
    reach[0] = true;
    final stack = <int>[0];
    while (stack.isNotEmpty) {
      final s = stack.removeLast();
      for (var r = 1; r <= 6; r++) {
        final n = next(s, r);
        if (n != null && !reach[n]) {
          reach[n] = true;
          stack.add(n);
        }
      }
    }
    if (!reach[100]) return false;

    final canFinish = List<bool>.filled(101, false);
    canFinish[100] = true;
    var changed = true;
    while (changed) {
      changed = false;
      for (var s = 99; s >= 0; s--) {
        if (canFinish[s]) continue;
        for (var r = 1; r <= 6; r++) {
          final n = next(s, r);
          if (n != null && canFinish[n]) {
            canFinish[s] = true;
            changed = true;
            break;
          }
        }
      }
    }
    for (var s = 0; s <= 100; s++) {
      if (reach[s] && !canFinish[s]) return false;
    }
    return true;
  }
}

/// Hand-built boards.
class BoardPresets {
  BoardPresets._();

  static const BoardLayout easy = BoardLayout(
    name: 'Easy Board',
    ladders: {3: 22, 8: 30, 15: 44, 28: 55, 36: 57, 49: 71, 60: 82, 68: 91},
    snakes: {31: 14, 52: 38, 77: 59, 95: 75},
  );

  static const BoardLayout classic = BoardLayout(
    name: 'Classic Board',
    ladders: {4: 25, 13: 46, 33: 49, 42: 63, 50: 69, 62: 81, 74: 92},
    snakes: {27: 5, 40: 3, 43: 18, 54: 31, 66: 45, 76: 58, 89: 53, 99: 41},
  );

  static const BoardLayout hard = BoardLayout(
    name: 'Hard Board',
    ladders: {5: 27, 21: 39, 34: 56, 47: 68, 58: 79, 71: 90},
    snakes: {17: 4, 29: 7, 45: 23, 52: 30, 61: 38, 73: 41, 84: 51, 88: 66, 93: 25, 98: 64},
  );
}

class BoardGenerator {
  BoardGenerator._();

  static BoardLayout forDifficulty(BoardDifficulty difficulty, [math.Random? random]) {
    switch (difficulty) {
      case BoardDifficulty.easy:
        return BoardPresets.easy;
      case BoardDifficulty.classic:
        return BoardPresets.classic;
      case BoardDifficulty.hard:
        return BoardPresets.hard;
      case BoardDifficulty.random:
        return generateRandom(random ?? math.Random());
    }
  }

  /// Builds a random board that always passes [BoardValidator.validate].
  static BoardLayout generateRandom(math.Random rng) {
    for (var attempt = 0; attempt < 300; attempt++) {
      final layout = _tryBuild(rng);
      if (layout != null && BoardValidator.validate(layout).isEmpty) return layout;
    }
    return BoardPresets.classic;
  }

  static BoardLayout? _tryBuild(math.Random rng) {
    final used = <int>{};
    final snakes = <int, int>{};
    final ladders = <int, int>{};
    final snakeCount = 6 + rng.nextInt(4);
    final ladderCount = 5 + rng.nextInt(4);

    bool free(int s) => s >= 2 && s <= 99 && !used.contains(s);
    bool sameRow(int a, int b) => BoardGeometry.cellOf(a).row == BoardGeometry.cellOf(b).row;

    var tries = 0;
    while (ladders.length < ladderCount && tries < 500) {
      tries++;
      final base = 2 + rng.nextInt(78);
      final top = base + 8 + rng.nextInt(36);
      if (top > 99 || !free(base) || !free(top) || base == top || sameRow(base, top)) continue;
      ladders[base] = top;
      used.add(base);
      used.add(top);
    }

    tries = 0;
    while (snakes.length < snakeCount && tries < 500) {
      tries++;
      final head = 20 + rng.nextInt(80);
      final tail = head - 8 - rng.nextInt(45);
      if (head > 99 || tail < 2 || !free(head) || !free(tail) || head == tail || sameRow(head, tail)) continue;
      snakes[head] = tail;
      used.add(head);
      used.add(tail);
    }

    if (ladders.length < ladderCount || snakes.length < snakeCount) return null;
    return BoardLayout(name: 'Random Board', snakes: snakes, ladders: ladders);
  }
}
