import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ladder_legends/models/character.dart';
import 'package:ladder_legends/models/player_config.dart';
import 'package:ladder_legends/logic/dice.dart';
import 'package:ladder_legends/services/app_state.dart';
import 'package:ladder_legends/ui/screens/game_screen.dart';
import 'package:ladder_legends/ui/painters/table_dice_painter.dart';
import 'package:ladder_legends/theme/game_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FixedDice extends Dice {
  FixedDice(this.value);
  final int value;

  @override
  int roll() => value;
}

class CountingDice extends Dice {
  int calls = 0;

  @override
  int roll() {
    calls++;
    return 1;
  }
}

/// Pumps chained dice, movement and turn-delay stages in frame-sized steps.
/// A single long pump renders one frame and can leave later async stages pending.
Future<void> settleTurn(WidgetTester tester) async {
  final busy = find.byKey(const ValueKey('turn-busy'));
  var frames = 0;
  while (busy.evaluate().isEmpty && frames < 200) {
    await tester.pump(const Duration(milliseconds: 80));
    frames++;
  }
  expect(busy, findsOneWidget, reason: 'The roll/CPU turn should enter its busy state.');

  frames = 0;
  while (busy.evaluate().isNotEmpty && frames < 200) {
    await tester.pump(const Duration(milliseconds: 80));
    frames++;
  }
  expect(busy, findsNothing, reason: 'The roll/move chain should complete within the pump cap.');

  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 80));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('premium table layout', () {
    for (final viewport in [
      const Size(320, 568),
      const Size(360, 640),
      const Size(411, 891),
      const Size(800, 1280),
      const Size(412, 915),
    ]) {
      for (final count in [2, 3, 4]) {
        testWidgets('$count players use at least 96% board width at ${viewport.width}x${viewport.height}',
            (tester) async {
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
          tester.view.physicalSize = viewport;
          tester.view.devicePixelRatio = 1;
          await tester.pumpWidget(AppScope(state: state, child: MaterialApp(home: GameScreen(config: config))));
          await tester.pump(const Duration(milliseconds: 80));
          expect(tester.takeException(), isNull);
          for (var i = 1; i <= count; i++) {
            final expectedName = i == 1 ? 'Player $i' : 'Player $i 🤖';
            expect(find.text(expectedName), findsOneWidget);
          }
          final board = tester.getSize(find.byKey(const ValueKey('full-screen-board')));
          final grid = tester.getSize(find.byWidgetPredicate(
            (w) => w is CustomPaint && w.painter.runtimeType.toString() == 'BoardPainter',
          ));
          // Widget tests use a zero-inset safe area, so the viewport is the
          // available safe-area size. The framed board uses full safe width
          // and 70% safe height; its playable grid is inset by the frame.
          final safeWidth = tester.view.physicalSize.width;
          final safeHeight = tester.view.physicalSize.height;
          final cellWidth = grid.width / 10;
          final cellHeight = grid.height / 10;
          expect(board.width, closeTo(safeWidth, 0.01));
          expect(board.height, closeTo(safeHeight * 0.70, 5.0));
          expect(grid.width, lessThanOrEqualTo(safeWidth));
          expect(grid.height / safeHeight, inInclusiveRange(0.65, 0.72));
          expect(grid.width, greaterThanOrEqualTo(safeWidth * 0.96));
          expect(cellHeight, greaterThan(cellWidth));
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
        });
      }
    }


    testWidgets('tapping the board die triggers exactly one human roll', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = (await tester.runAsync(AppState.load))!;
      final dice = CountingDice();
      final config = GameConfig(
        players: [
          PlayerConfig(name: 'Human', character: GameCharacter.emberFox),
          PlayerConfig(name: 'Guest', character: GameCharacter.lunaOwl),
        ],
        mode: GameMode.passAndPlay,
        board: BoardDifficulty.classic,
      );
      await tester.pumpWidget(AppScope(state: state,
        child: MaterialApp(home: GameScreen(config: config, dice: dice))));
      await tester.pump(const Duration(milliseconds: 20));

      await tester.tap(find.byWidgetPredicate((w) => w is CustomPaint && w.painter is DiceThrowPainter));
      expect(dice.calls, 1);
      await tester.pump(const Duration(milliseconds: 20));
      await tester.tap(find.byWidgetPredicate((w) => w is CustomPaint && w.painter is DiceThrowPainter));
      await tester.tap(find.text('Human'));
      expect(dice.calls, 1);
      await settleTurn(tester);
    });

    testWidgets('tapping the active human seat triggers one roll', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = (await tester.runAsync(AppState.load))!;
      final dice = CountingDice();
      final config = GameConfig(
        players: [
          PlayerConfig(name: 'Human', character: GameCharacter.emberFox),
          PlayerConfig(name: 'Guest', character: GameCharacter.lunaOwl),
        ],
        mode: GameMode.passAndPlay,
        board: BoardDifficulty.classic,
      );
      await tester.pumpWidget(AppScope(state: state,
        child: MaterialApp(home: GameScreen(config: config, dice: dice))));
      await tester.pump(const Duration(milliseconds: 20));

      await tester.tap(find.text('Human'));
      expect(dice.calls, 1);
      await settleTurn(tester);
    });

    testWidgets('roll taps are ignored during a CPU turn', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = (await tester.runAsync(AppState.load))!;
      final dice = CountingDice();
      state.extraTurnOnSix = false;
      final config = GameConfig(
        players: [
          PlayerConfig(name: 'CPU', character: GameCharacter.emberFox, isCpu: true),
          PlayerConfig(name: 'Human', character: GameCharacter.lunaOwl),
        ],
        mode: GameMode.vsComputer,
        board: BoardDifficulty.classic,
      );
      await tester.pumpWidget(AppScope(state: state,
        child: MaterialApp(home: GameScreen(config: config, dice: dice))));
      await tester.pump(const Duration(milliseconds: 20));

      await tester.tap(find.byWidgetPredicate((w) => w is CustomPaint && w.painter is DiceThrowPainter));
      await tester.tap(find.text('CPU 🤖'));
      expect(dice.calls, 0);
      await tester.pump(const Duration(milliseconds: 800));
      // The scheduled CPU roll uses the injected die once; the earlier taps must not add another roll.
      expect(dice.calls, 1);
      expect(find.textContaining('CPU rolled'), findsOneWidget);
      await settleTurn(tester);
      await tester.pumpWidget(const SizedBox.shrink());
    });


    for (final result in [1, 2, 3, 4, 5, 6]) {
      testWidgets('settled visible die face equals engine result $result', (tester) async {
        SharedPreferences.setMockInitialValues({});
        final state = (await tester.runAsync(AppState.load))!;
        final config = GameConfig(
          players: [
            PlayerConfig(name: 'Human', character: GameCharacter.emberFox),
            PlayerConfig(name: 'Guest', character: GameCharacter.lunaOwl),
          ],
          mode: GameMode.passAndPlay,
          board: BoardDifficulty.classic,
        );
        await tester.pumpWidget(AppScope(state: state,
          child: MaterialApp(home: GameScreen(config: config, dice: FixedDice(result)))));
        await tester.pump(const Duration(milliseconds: 20));
        await tester.tap(find.byKey(const ValueKey('throwing-die')));
        await settleTurn(tester);
        final die = tester.widget<CustomPaint>(find.descendant(
          of: find.byKey(const ValueKey('throwing-die')),
          matching: find.byType(CustomPaint),
        ));
        final painter = die.painter as DiceThrowPainter;
        expect(painter.value, result);
        expect(painter.rotationX, DiceThrowPainter.settledRotationX);
        expect(painter.rotationY, DiceThrowPainter.settledRotationY);
        expect(painter.rotationZ, DiceThrowPainter.settledRotationZ);
        expect(
          DiceThrowPainter.visibleFaceIndicesFor(
            rotationX: painter.rotationX,
            rotationY: painter.rotationY,
            rotationZ: painter.rotationZ,
          ),
          [0],
        );
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }


    testWidgets('disposing during a dice throw cancels the active turn', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = (await tester.runAsync(AppState.load))!;
      final dice = CountingDice();
      final config = GameConfig(
        players: [
          PlayerConfig(name: 'Human', character: GameCharacter.emberFox),
          PlayerConfig(name: 'Guest', character: GameCharacter.lunaOwl),
        ],
        mode: GameMode.passAndPlay,
        board: BoardDifficulty.classic,
      );
      await tester.pumpWidget(AppScope(state: state,
        child: MaterialApp(home: GameScreen(config: config, dice: dice))));
      await tester.pump(const Duration(milliseconds: 20));
      await tester.tap(find.byKey(const ValueKey('throwing-die')));
      expect(dice.calls, 1);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpWidget(const SizedBox.shrink());
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 80));
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('settled Ludo die shows one flat front face', (tester) async {
      expect(DiceThrowPainter.pipColor, const Color(0xFF0F172A));
      for (var result = 1; result <= 6; result++) {
        final faces = DiceThrowPainter.faceValuesFor(result);
        expect(faces.first, result);
        expect(faces.toSet(), {1, 2, 3, 4, 5, 6});
        expect(faces[0] + faces[1], 7);
        expect(faces[2] + faces[3], 7);
        expect(faces[4] + faces[5], 7);
      }
      expect(DiceThrowPainter.settledRotationX, 0);
      expect(DiceThrowPainter.settledRotationY, 0);
      expect(DiceThrowPainter.settledRotationZ, 0);
      expect(
        DiceThrowPainter.visibleFaceIndicesFor(
          rotationX: DiceThrowPainter.settledRotationX,
          rotationY: DiceThrowPainter.settledRotationY,
          rotationZ: DiceThrowPainter.settledRotationZ,
        ),
        [0],
        reason: 'a settled die must show only its front face',
      );
      await tester.pumpWidget(MaterialApp(
        home: Center(child: SizedBox(width: 120, height: 120,
          child: CustomPaint(painter: DiceThrowPainter(
            theme: kVerdantAtelier,
            value: 5,
            rotationX: DiceThrowPainter.settledRotationX,
            rotationY: DiceThrowPainter.settledRotationY,
            rotationZ: DiceThrowPainter.settledRotationZ,
            reduceEffects: false,
          )))),
      ));
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 2));
      expect(tester.takeException(), isNull);
    });
  });
}
