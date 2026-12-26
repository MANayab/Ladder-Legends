import 'package:flutter_test/flutter_test.dart';
import 'package:ladder_legends/logic/adventure_rules.dart';
import 'package:ladder_legends/logic/board_generator.dart';
import 'package:ladder_legends/logic/game_engine.dart';
import 'package:ladder_legends/models/character.dart';
import 'package:ladder_legends/models/player_config.dart';

void main() {
  group('Adventure square feedback', () {
    test('checkpoint, treasure, trap and portal explain their effect', () {
      final board = AdventureBoardGenerator.generate(seed: 77, baseLayout: BoardPresets.classic);
      final cases = <(AdventureSquareType, int, String)>[
        (AdventureSquareType.checkpoint, board.checkpoints.first, 'protected from a future snake'),
        (AdventureSquareType.treasure, board.treasures.first, 'Move forward 2 squares'),
        (AdventureSquareType.trap, board.traps.first, 'Move back 2 squares'),
        (AdventureSquareType.portal, board.portals.keys.first, 'Travel to its paired square'),
      ];
      for (final (type, square, description) in cases) {
        final engine = GameEngine(
          layout: BoardPresets.classic,
          players: [
            PlayerConfig(name: 'Player A', character: GameCharacter.emberFox),
            PlayerConfig(name: 'Player B', character: GameCharacter.lunaOwl),
          ],
          adventureBoard: board,
        );
        engine.players.first.position = square - 1;
        final result = engine.preview(1);
        expect(result.specialType, type, reason: 'square $square');
        expect(result.specialMessage, contains(description), reason: 'square $square');
      }
    });
  });
}
