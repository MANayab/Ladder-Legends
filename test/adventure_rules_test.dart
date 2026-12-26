import 'package:flutter_test/flutter_test.dart';
import 'package:ladder_legends/logic/adventure_rules.dart';
import 'package:ladder_legends/logic/board_generator.dart';
import 'package:ladder_legends/logic/game_engine.dart';
import 'package:ladder_legends/models/board_layout.dart';
import 'package:ladder_legends/models/game_rules.dart';
import 'package:ladder_legends/models/character.dart';
import 'package:ladder_legends/models/player_config.dart';

void main() {
  group('Adventure seeded board generation', () {
    test('10,000 distinct seeds produce deterministic valid layouts', () {
      for (var seed = 1; seed <= 10000; seed++) {
        final first = AdventureBoardGenerator.generate(
          seed: seed,
          baseLayout: BoardPresets.classic,
        );
        final second = AdventureBoardGenerator.generate(
          seed: seed,
          baseLayout: BoardPresets.classic,
        );
        expect(AdventureBoardValidator.validate(first), isEmpty, reason: 'seed ' + seed.toString());
        expect(first.checkpoints, equals(second.checkpoints));
        expect(first.treasures, equals(second.treasures));
        expect(first.traps, equals(second.traps));
        expect(first.portals, equals(second.portals));
      }
    });
  });

  group('Adventure turn rules', () {
    AdventureBoard makeBoard({
      BoardLayout base = const BoardLayout(name: 'empty', snakes: {}, ladders: {}),
    }) => AdventureBoard(
      seed: 7,
      baseLayout: base,
      checkpoints: const {20, 40, 60, 80},
      treasures: const {15, 25, 35},
      traps: const {45, 55, 65},
      portals: const {70: 78, 90: 82},
    );

    test('crossing a checkpoint protects against a later snake', () {
      final board = AdventureBoard(
        seed: 8,
        baseLayout: const BoardLayout(name: 'snake', snakes: {30: 10}, ladders: {}),
        checkpoints: const {25, 40, 60, 80},
        treasures: const {15, 35, 50},
        traps: const {45, 55, 65},
        portals: const {70: 78, 90: 82},
      );
      final game = AdventureGame(board: board, playerCount: 2);
      game.positions[0] = 24;
      final result = game.applyRoll(6);
      expect(result.landing, 30);
      expect(result.checkpointProtected, isTrue);
      expect(result.finalSquare, 25);
      expect(game.checkpointsPassed[0], 25);
    });

    test('treasure adds two and trap subtracts two without chaining', () {
      final treasure = AdventureGame(board: makeBoard(), playerCount: 2);
      treasure.positions[0] = 10;
      final good = treasure.applyRoll(5);
      expect(good.specialType, AdventureSquareType.treasure);
      expect(good.finalSquare, 17);

      final trap = AdventureGame(board: makeBoard(), playerCount: 2);
      trap.positions[0] = 40;
      final bad = trap.applyRoll(5);
      expect(bad.specialType, AdventureSquareType.trap);
      expect(bad.finalSquare, 43);
    });

    test('portals relocate once and exact-finish overshoot stays blocked', () {
      final portal = AdventureGame(board: makeBoard(), playerCount: 2);
      portal.positions[0] = 68;
      final jump = portal.applyRoll(2);
      expect(jump.specialType, AdventureSquareType.portal);
      expect(jump.finalSquare, 78);

      final reversePortal = AdventureGame(board: makeBoard(), playerCount: 2);
      reversePortal.positions[0] = 76;
      expect(reversePortal.applyRoll(2).finalSquare, 70);

      final exactBoard = AdventureBoard(
        seed: 9,
        baseLayout: const BoardLayout(name: 'empty', snakes: {}, ladders: {}),
        checkpoints: const {10, 20, 30, 40},
        treasures: const {50, 60, 70},
        traps: const {75, 85, 95},
        portals: const {12: 20, 35: 28},
      );
      final exact = AdventureGame(
        board: exactBoard,
        playerCount: 2,
        rules: const GameRules(),
      );
      exact.positions[0] = 98;
      final result = exact.applyRoll(3);
      expect(result.blocked, isTrue);
      expect(result.finalSquare, 98);
      expect(result.won, isFalse);
    });

    test('Classic engine remains isolated from Adventure squares', () {
      final classic = GameEngine(
        layout: const BoardLayout(name: 'empty', snakes: {}, ladders: {}),
        players: [
          PlayerConfig(name: 'A', character: GameCharacter.emberFox),
          PlayerConfig(name: 'B', character: GameCharacter.lunaOwl),
        ],
      );
      classic.applyRoll(5);
      expect(classic.players[0].position, 5);
      expect(classic.current, 1);
    });

    test('GameEngine applies Adventure treasure, trap, portal and checkpoint effects', () {
      final board = AdventureBoard(
        seed: 11,
        baseLayout: const BoardLayout(name: 'snake', snakes: {30: 10}, ladders: {}),
        checkpoints: const {25, 40, 60, 80},
        treasures: const {15, 35, 50},
        traps: const {45, 55, 65},
        portals: const {70: 78, 90: 82},
      );
      final players = [
        PlayerConfig(name: 'A', character: GameCharacter.emberFox),
        PlayerConfig(name: 'B', character: GameCharacter.lunaOwl),
      ];
      final treasure = GameEngine(layout: board.baseLayout, players: players, adventureBoard: board);
      treasure.players[0].position = 10;
      expect(treasure.applyRoll(5).finalSquare, 17);

      final trap = GameEngine(layout: board.baseLayout, players: players, adventureBoard: board);
      trap.players[0].position = 40;
      expect(trap.applyRoll(5).finalSquare, 43);

      final portal = GameEngine(layout: board.baseLayout, players: players, adventureBoard: board);
      portal.players[0].position = 76;
      expect(portal.applyRoll(2).finalSquare, 70);

      final checkpointBoard = AdventureBoard(
        seed: 12,
        baseLayout: const BoardLayout(name: 'snake', snakes: {30: 10}, ladders: {}),
        checkpoints: const {25, 40, 60, 80},
        treasures: const {15, 35, 50},
        traps: const {45, 55, 65},
        portals: const {70: 78, 90: 82},
      );
      final protected = GameEngine(layout: checkpointBoard.baseLayout, players: players, adventureBoard: checkpointBoard);
      protected.players[0].position = 24;
      final result = protected.applyRoll(6);
      expect(result.checkpointProtected, isTrue);
      expect(result.finalSquare, 25);
    });

    test('rejects invalid dice and player counts', () {
      final game = AdventureGame(board: makeBoard(), playerCount: 2);
      expect(() => game.applyRoll(0), throwsArgumentError);
      expect(() => AdventureGame(board: makeBoard(), playerCount: 5), throwsArgumentError);
    });
  });
}
