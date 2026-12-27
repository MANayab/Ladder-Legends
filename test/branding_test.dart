import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ladder_legends/constants/branding.dart';
import 'package:ladder_legends/services/app_state.dart';
import 'package:ladder_legends/ui/screens/home_screen.dart';
import 'package:ladder_legends/ui/screens/settings_screen.dart';
import 'package:ladder_legends/ui/screens/splash_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppState> _loadState(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  return (await tester.runAsync(AppState.load))!;
}

Future<void> _pumpScaled(WidgetTester tester, {required AppState state, required Widget screen}) async {
  tester.view.physicalSize = const Size(320, 640);
  tester.view.devicePixelRatio = 1;
  await tester.pumpWidget(AppScope(
    state: state,
    child: MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(1.3)),
        child: child!,
      ),
      home: screen,
    ),
  ));
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('footer version constant matches pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final match = RegExp(r'^version:\s*([^+\s]+)', multiLine: true).firstMatch(pubspec);
    expect(match, isNotNull);
    expect(kAppVersion, match!.group(1));
  });

  testWidgets('home footer uses one shared studio wordmark and complete credits', (tester) async {
    final state = await _loadState(tester);
    await _pumpScaled(tester, state: state, screen: const HomeScreen());
    expect(find.text(kStudioWordmark), findsOneWidget);
    expect(find.text(kBrandCreditLine), findsOneWidget);
    expect(find.text(kAppVersionLine), findsOneWidget);
    expect(find.text(kCopyrightLine), findsOneWidget);
    expect(find.text('Developed by NAYAB GAMES'), findsNothing);
    expect(tester.takeException(), isNull);
    final wordmark = tester.widget<Text>(find.text(kStudioWordmark));
    final credit = tester.widget<Text>(find.text(kBrandCreditLine));
    final version = tester.widget<Text>(find.text(kAppVersionLine));
    expect(wordmark.style?.fontSize, greaterThanOrEqualTo(22));
    expect(wordmark.style?.letterSpacing, closeTo(3, 0.1));
    expect(credit.style?.fontSize, greaterThanOrEqualTo(15));
    expect(version.style?.fontSize, greaterThanOrEqualTo(13));
  });

  testWidgets('Settings footer and tiles remain readable at 1.3x text scale', (tester) async {
    final state = await _loadState(tester);
    await _pumpScaled(tester, state: state, screen: const SettingsScreen());
    expect(find.text(kStudioWordmark), findsOneWidget);
    expect(find.text(kBrandCreditLine), findsOneWidget);
    expect(find.text(kAppVersionLine), findsOneWidget);
    expect(find.text(kCopyrightLine), findsOneWidget);
    expect(find.text('Developed by NAYAB GAMES'), findsNothing);
    final title = tester.widget<Text>(find.text('Extra turn on a 6'));
    final subtitle = tester.widget<Text>(find.text('Roll again after throwing a six.'));
    expect(title.style?.fontSize, greaterThanOrEqualTo(18));
    expect(subtitle.style?.fontSize, greaterThanOrEqualTo(14));
    expect(tester.takeException(), isNull);
  });

  testWidgets('splash screen shows the studio wordmark with the personal byline', (tester) async {
    final state = await _loadState(tester);
    await _pumpScaled(tester, state: state, screen: const SplashScreen());
    expect(find.text(kStudioWordmark), findsOneWidget);
    expect(find.text(kSplashCreditLine), findsOneWidget);
    expect(find.text('NAYAB GAMES Presents'), findsNothing);
    expect(find.text('Developed by NAYAB GAMES'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
