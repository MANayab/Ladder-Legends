import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ladder_legends/models/character.dart';
import 'package:ladder_legends/models/player_config.dart';
import 'package:ladder_legends/services/app_state.dart';
import 'package:ladder_legends/models/player_config.dart' show GameConfig, GameMode, BoardDifficulty;
import 'package:ladder_legends/ui/screens/game_screen.dart';
import 'package:ladder_legends/ui/painters/table_dice_painter.dart';
import 'package:ladder_legends/theme/game_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('premium table layout', () {
    for (final count in [2, 3, 4]) {
      testWidgets('$count player seats fit without overflow', (tester) async {
        SharedPreferences.setMockInitialValues({});
        final state = (await tester.runAsync(AppState.load))!;
        final chars = GameCharacter.values;
        final config = GameConfig(
          players: [
            for (var i = 0; i < count; i++)
              PlayerConfig(name: 'Player ${i + 1}', character: chars[i], isCpu: i > 0),
          ],
          mode: GameMode.passAndPlay,
          board: BoardDifficulty.classic,
        );
        addTearDown(tester.view.reset);
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1;
        await tester.pumpWidget(AppScope(state: state, child: MaterialApp(home: GameScreen(config: config))));
        await tester.pump(const Duration(milliseconds: 80));
        expect(tester.takeException(), isNull);
        for (var i = 1; i <= count; i++) {
          expect(find.text('Player $i'), findsOneWidget);
        }
        final board = tester.getSize(find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter.runtimeType.toString() == 'BoardPainter',
        ));
        expect(board.width, closeTo(board.height, 0.01));
      });
    }

    testWidgets('static projected die paints without animation', (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Center(child: SizedBox(width: 120, height: 120,
          child: CustomPaint(painter: TableDicePainter(theme: kVerdantAtelier, value: 5, reduceEffects: false)))),
      ));
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 2));
      expect(tester.takeException(), isNull);
    });
  });
}
