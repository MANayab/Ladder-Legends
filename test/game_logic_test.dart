import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:ladder_legends/logic/ai.dart';
import 'package:ladder_legends/logic/board_generator.dart';
import 'package:ladder_legends/logic/board_geometry.dart';
import 'package:ladder_legends/logic/dice.dart';
import 'package:ladder_legends/logic/game_engine.dart';
import 'package:ladder_legends/models/board_layout.dart';
import 'package:ladder_legends/models/character.dart';
import 'package:ladder_legends/models/game_rules.dart';
import 'package:ladder_legends/models/player_config.dart';

class ScriptedDice extends Dice {
  ScriptedDice(this.rolls);

  final List<int> rolls;
  int _i = 0;

  @override
  int roll() => rolls[_i++ % rolls.length];
}

const BoardLayout emptyBoard = BoardLayout(name: 'empty', snakes: {}, ladders: {});

GameEngine makeEngine({
  BoardLayout layout = emptyBoard,
  GameRules rules = const GameRules(),
  List<int> rolls = const [1],
}) {
  return GameEngine(
    layout: layout,
    players: [
      PlayerConfig(name: 'A', character: GameCharacter.emberFox),
      PlayerConfig(name: 'B', character: GameCharacter.lunaOwl),
    ],
    rules: rules,
    dice: ScriptedDice(rolls),
  );
}

void main() {
  group('board geometry', () {
    test('zig-zag numbering', () {
      expect(BoardGeometry.cellOf(1).col, 0);
      expect(BoardGeometry.cellOf(1).row, 0);
      expect(BoardGeometry.cellOf(10).col, 9);
      expect(BoardGeometry.cellOf(10).row, 0);
      expect(BoardGeometry.cellOf(11).col, 9);
      expect(BoardGeometry.cellOf(11).row, 1);
      expect(BoardGeometry.cellOf(20).col, 0);
      expect(BoardGeometry.cellOf(100).col, 0);
      expect(BoardGeometry.cellOf(100).row, 9);
    });

    test('squareAt is the inverse of cellOf', () {
      for (var s = 1; s <= 100; s++) {
        final c = BoardGeometry.cellOf(s);
        expect(BoardGeometry.squareAt(c.col, c.row), s);
      }
    });
  });

  group('movement', () {
    test('a normal roll moves the token and passes the turn', () {
      final e = makeEngine();
      final r = e.applyRoll(4);
      expect(r.steps, [1, 2, 3, 4]);
      expect(e.players[0].position, 4);
      expect(e.current, 1);
    });

    test('ladders climb to the top', () {
      final e = makeEngine(layout: const BoardLayout(name: 't', snakes: {}, ladders: {4: 25}));
      final r = e.applyRoll(4);
      expect(r.climbedLadder, isTrue);
      expect(r.landing, 4);
      expect(r.finalSquare, 25);
      expect(e.players[0].position, 25);
    });

    test('snakes slide to the tail', () {
      final e = makeEngine(layout: const BoardLayout(name: 't', snakes: {5: 2}, ladders: {}));
      final r = e.applyRoll(5);
      expect(r.hitSnake, isTrue);
      expect(r.finalSquare, 2);
      expect(e.players[0].position, 2);
    });
  });

  group('finish rules', () {
    test('exact finish ON: overshoot keeps the token in place', () {
      final e = makeEngine(rules: const GameRules(exactFinish: true));
      e.players[0].position = 98;
      final r = e.applyRoll(3);
      expect(r.blocked, isTrue);
      expect(r.moved, isFalse);
      expect(e.players[0].position, 98);
      expect(e.isOver, isFalse);
      expect(e.current, 1);
      e.applyRoll(1); // player B
      final win = e.applyRoll(2);
      expect(win.won, isTrue);
      expect(e.winner, 0);
    });

    test('exact finish is mandatory by default', () {
      expect(const GameRules().exactFinish, isTrue);
      final e = makeEngine();
      e.players[0].position = 98;
      final r = e.applyRoll(5);
      expect(r.blocked, isTrue);
      expect(r.won, isFalse);
      expect(e.players[0].position, 98);
      expect(e.isOver, isFalse);
    });

    test('squares 95 through 99 require the exact remaining roll', () {
      for (var square = 95; square <= 99; square++) {
        final needed = 100 - square;
        for (var roll = needed + 1; roll <= 6; roll++) {
          final overshoot = makeEngine();
          overshoot.players[0].position = square;
          final result = overshoot.applyRoll(roll);
          expect(result.blocked, isTrue, reason: 'square $square, roll $roll');
          expect(result.won, isFalse, reason: 'square $square, roll $roll');
          expect(result.steps, isEmpty, reason: 'square $square, roll $roll');
          expect(overshoot.players[0].position, square, reason: 'square $square, roll $roll');
          expect(overshoot.isOver, isFalse, reason: 'square $square, roll $roll');
        }

        final exact = makeEngine();
        exact.players[0].position = square;
        final winning = exact.applyRoll(needed);
        expect(winning.won, isTrue, reason: 'square $square, exact roll $needed');
        expect(winning.finalSquare, 100, reason: 'square $square, exact roll $needed');
        expect(exact.players[0].position, 100, reason: 'square $square, exact roll $needed');
        expect(exact.winner, 0, reason: 'square $square, exact roll $needed');
      }
    });
  });

  group('extra turn on six', () {
    test('rolling a 6 keeps the turn when enabled', () {
      final e = makeEngine();
      final r = e.applyRoll(6);
      expect(r.extraTurn, isTrue);
      expect(e.current, 0);
      e.applyRoll(3);
      expect(e.current, 1);
    });

    test('rolling a 6 passes the turn when disabled', () {
      final e = makeEngine(rules: const GameRules(extraTurnOnSix: false));
      e.applyRoll(6);
      expect(e.current, 1);
    });

    test('a winning 6 does not grant an extra turn', () {
      final e = makeEngine();
      e.players[0].position = 94;
      final r = e.applyRoll(6);
      expect(r.won, isTrue);
      expect(r.extraTurn, isFalse);
    });
  });

  group('ranking', () {
    test('winner first, others by progress', () {
      final e = makeEngine();
      e.players[1].position = 40;
      e.players[0].position = 97;
      e.applyRoll(3);
      final order = e.ranking();
      expect(order.first.index, 0);
      expect(order.last.index, 1);
    });
  });

  group('board layouts', () {
    test('presets are valid and winnable', () {
      for (final layout in [BoardPresets.easy, BoardPresets.classic, BoardPresets.hard]) {
        expect(BoardValidator.validate(layout), isEmpty, reason: layout.name);
      }
    });

    test('random layouts are always valid', () {
      for (var seed = 0; seed < 60; seed++) {
        final layout = BoardGenerator.generateRandom(Random(seed));
        expect(BoardValidator.validate(layout), isEmpty, reason: 'seed $seed');
      }
    });

    test('rejects a ladder base on square 1', () {
      const bad = BoardLayout(name: 'bad', snakes: {}, ladders: {1: 30});
      expect(BoardValidator.validate(bad), isNotEmpty);
    });

    test('rejects a snake head on square 100', () {
      const bad = BoardLayout(name: 'bad', snakes: {100: 40}, ladders: {});
      expect(BoardValidator.validate(bad), isNotEmpty);
    });

    test('rejects chains (ladder top on a snake head)', () {
      const bad = BoardLayout(name: 'bad', snakes: {50: 12}, ladders: {5: 50});
      expect(BoardValidator.validate(bad), isNotEmpty);
    });

    test('rejects boards that cannot be won', () {
      const wall = BoardLayout(
        name: 'wall',
        snakes: {94: 10, 95: 20, 96: 30, 97: 40, 98: 50, 99: 60},
        ladders: {},
      );
      final errors = BoardValidator.validate(wall);
      expect(errors.any((e) => e.contains('winnable')), isTrue);
    });
  });

  group('computer players', () {
    test('Easy keeps the first roll', () {
      final e = makeEngine(rolls: const [1, 6]);
      expect(AiPlayer.chooseRoll(e, AiLevel.easy), 1);
    });

    test('Hard keeps the better of two rolls', () {
      final e = makeEngine(rolls: const [1, 6]);
      expect(AiPlayer.chooseRoll(e, AiLevel.hard), 6);
    });

    test('Hard avoids a snake when it can', () {
      final e = makeEngine(
        layout: const BoardLayout(name: 't', snakes: {5: 2}, ladders: {}),
        rolls: const [5, 3],
      );
      expect(AiPlayer.chooseRoll(e, AiLevel.hard), 3);
    });
  });
}
