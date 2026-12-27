import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ladder_legends/services/app_state.dart';
import 'package:ladder_legends/ui/screens/player_setup_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('fourth player card scrolls fully above the fixed Start button', (tester) async {
    SharedPreferences.setMockInitialValues({'count': 4});
    final state = (await tester.runAsync(AppState.load))!;
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      AppScope(
        state: state,
        child: const MaterialApp(home: PlayerSetupScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));

    final lastCard = find.byKey(const ValueKey('player-card-3'));
    final startButton = find.text('START GAME');
    expect(lastCard, findsOneWidget);
    expect(startButton, findsOneWidget);
    expect(tester.getRect(startButton).bottom, lessThanOrEqualTo(800));

    await tester.ensureVisible(lastCard);
    await tester.pump(const Duration(milliseconds: 200));

    final cardRect = tester.getRect(lastCard);
    final buttonRect = tester.getRect(startButton);
    expect(cardRect.top, greaterThanOrEqualTo(0));
    expect(cardRect.bottom, lessThanOrEqualTo(buttonRect.top));
    expect(buttonRect.bottom, lessThanOrEqualTo(800));
    expect(tester.takeException(), isNull);
  });
}
