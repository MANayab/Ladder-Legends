import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ladder_legends/logic/board_generator.dart';
import 'package:ladder_legends/models/character.dart';
import 'package:ladder_legends/models/player_config.dart';
import 'package:ladder_legends/services/app_state.dart';
import 'package:ladder_legends/theme/game_theme.dart';
import 'package:ladder_legends/ui/screens/game_screen.dart';
import 'package:ladder_legends/ui/screens/home_screen.dart';
import 'package:ladder_legends/ui/screens/how_to_play_screen.dart';
import 'package:ladder_legends/ui/screens/player_setup_screen.dart';
import 'package:ladder_legends/ui/screens/settings_screen.dart';
import 'package:ladder_legends/ui/screens/splash_screen.dart';
import 'package:ladder_legends/ui/screens/stats_screen.dart';
import 'package:ladder_legends/ui/screens/theme_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _cream = Color(0xFFF6EDC9);
const _gold = Color(0xFFFFD36A);
const _previewKey = ValueKey<String>('screen-preview-root');

double _luminance(Color c) {
  double channel(int value) {
    final v = value / 255.0;
    return v <= 0.04045 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  }
  return 0.2126 * channel(c.red) + 0.7152 * channel(c.green) + 0.0722 * channel(c.blue);
}

double _contrast(Color a, Color b) {
  final x = _luminance(a);
  final y = _luminance(b);
  final hi = math.max(x, y);
  final lo = math.min(x, y);
  return (hi + 0.05) / (lo + 0.05);
}

Color _pixel(ByteData data, int x, int y, int width) {
  final offset = (y * width + x) * 4;
  return Color.fromARGB(255, data.getUint8(offset), data.getUint8(offset + 1), data.getUint8(offset + 2));
}

Future<void> _renderAndCheck(WidgetTester tester, AppState state, Widget screen, String name) async {
  await tester.pumpWidget(
    AppScope(
      state: state,
      child: RepaintBoundary(
        key: _previewKey,
        child: MaterialApp(theme: buildAppTheme(state.theme), home: screen),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(Duration(milliseconds: name == 'splash' ? 1500 : 80));

  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(_previewKey));
  final capture = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    final rgba = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    final png = (await image.toByteData(format: ui.ImageByteFormat.png))!;
    return (image: image, rgba: rgba, png: png);
  });
  final image = capture!.image;
  final rgba = capture.rgba;
  final png = capture.png;
  final output = Directory('build/screen-previews')..createSync(recursive: true);
  File('${output.path}/$name.png').writeAsBytesSync(png.buffer.asUint8List());

  final boundaryOrigin = boundary.localToGlobal(Offset.zero);
  var checkedText = 0;
  for (final element in find.byType(Text, skipOffstage: false).evaluate()) {
    final renderObject = element.renderObject;
    if (renderObject is! RenderParagraph || !renderObject.attached) continue;
    final foreground = renderObject.text.style?.color ?? _cream;
    expect(
      foreground == _cream || foreground == _gold,
      isTrue,
      reason: '$name text "${renderObject.text.toPlainText()}" uses a color outside the jungle cream/gold palette: $foreground',
    );
    final origin = renderObject.localToGlobal(Offset.zero) - boundaryOrigin;
    final width = renderObject.size.width;
    final height = renderObject.size.height;
    final left = origin.dx;
    final top = origin.dy;
    final right = left + width;
    final bottom = top + height;
    final centerX = (left + right) / 2;
    final centerY = (top + bottom) / 2;
    var bestContrast = 0.0;
    var sampledPixel = false;
    // Sample just outside the glyph layout box. These pixels are the actual
    // wood plank or jungle backdrop immediately behind that text.
    for (final point in [
      Offset(left - 3, centerY),
      Offset(right + 3, centerY),
      Offset(centerX, top - 3),
      Offset(centerX, bottom + 3),
      Offset(left + 3, top - 3),
      Offset(right - 3, bottom + 3),
    ]) {
      final x = point.dx.floor();
      final y = point.dy.floor();
      if (x < 0 || y < 0 || x >= image.width || y >= image.height) continue;
      final background = _pixel(rgba, x, y, image.width);
      sampledPixel = true;
      bestContrast = math.max(bestContrast, _contrast(foreground, background)).toDouble();
    }
    if (!sampledPixel) continue;
    expect(
      bestContrast,
      greaterThanOrEqualTo(4.5),
      reason: '$name text "${renderObject.text.toPlainText()}" must reach 4.5:1 against a sampled real pixel of its rendered background.',
    );
    checkedText++;
  }
  expect(checkedText, greaterThan(0), reason: '$name must render visible text.');
  image.dispose();
  await tester.pumpWidget(const SizedBox.shrink());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('renders 360x800 jungle previews and samples real text/background pixels', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = (await tester.runAsync(AppState.load))!;
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await _renderAndCheck(tester, state, const SplashScreen(), 'splash');
    await _renderAndCheck(tester, state, const HomeScreen(), 'home');
    await _renderAndCheck(tester, state, const PlayerSetupScreen(), 'player-setup');
    await _renderAndCheck(tester, state, const SettingsScreen(), 'settings');
    await _renderAndCheck(tester, state, const HowToPlayScreen(), 'how-to-play');
    await _renderAndCheck(tester, state, const StatsScreen(), 'stats');
    await _renderAndCheck(tester, state, const ThemeScreen(), 'theme');

    final config = GameConfig(
      players: [
        PlayerConfig(name: 'Player One', character: GameCharacter.emberFox),
        PlayerConfig(name: 'Player Two', character: GameCharacter.lunaOwl),
      ],
      mode: GameMode.passAndPlay,
      board: BoardDifficulty.classic,
    );
    expect(BoardPresets.classic.name, 'Classic Board');
    await _renderAndCheck(tester, state, GameScreen(config: config), 'game');
  });
}
