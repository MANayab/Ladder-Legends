import 'package:flutter/material.dart';
import 'package:flutter_test/f        await settleTurn(tester);
        final die = tester.widget<CustomPaint>(find.descendant(
          of: find.byKey(const ValueKey('throwing-die')),
          matching: find.byType(CustomPaint),
        ));
        final painter = die.painter as DiceThrowPainter;
        expect(painter.value, result);
        expect(painter.rotationX, closeTo(-0.38, 0.0001));
        expect(painter.rotationY, closeTo(-0.42, 0.0001));
        expect(painter.rotationZ, closeTo(0, 0.0001));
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

    testWidgets('six-face cube paints in its settled orientation', (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Center(child: SizedBox(width: 120, height: 120,
          child: CustomPaint(painter: DiceThrowPainter(theme: kVerdantAtelier, value: 5, rotationX: -0.38, rotationY: -0.42, rotationZ: 0, reduceEffects: false)))),
      ));
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 2));
      expect(tester.takeException(), isNull);
    });
  });
}
