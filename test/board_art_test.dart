import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ladder_legends/logic/board_generator.dart';
import 'package:ladder_legends/logic/board_geometry.dart';
import 'package:ladder_legends/models/character.dart';
import 'package:ladder_legends/models/player_config.dart';
import 'package:ladder_legends/services/app_state.dart';
import 'package:ladder_legends/theme/game_theme.dart';
import 'package:ladder_legends/ui/painters/board_art_painter.dart';
import 'package:ladder_legends/ui/painters/board_painter.dart';
import 'package:ladder_legends/ui/screens/game_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

double _luminance(Color c) {
  double channel(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

double _contrast(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  final hi = math.max(la, lb);
  final lo = math.min(la, lb);
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  group('themes', () {
    test('there are three distinct themes with the approved names', () {
      expect(kThemes.map((t) => t.name), ['Verdant Atelier', 'Nocturne', 'Relic']);
      expect(kThemes.map((t) => t.id).toSet().length, 3);
    });

    test('numerals have at least 7:1 contrast on their plaques', () {
      for (final t in kThemes) {
        expect(t.numberBg.a, 1.0, reason: '${t.name} plaque must be opaque');
        expect(_contrast(t.numberFg, t.numberBg), greaterThanOrEqualTo(7.0), reason: t.name);
      }
    });
  });

  group('number plaques', () {
    test('every plaque stays inside its own square at all sizes', () {
      for (final side in [260.0, 300.0, 344.0, 420.0, 640.0]) {
        final cell = side / 10;
        for (var sq = 1; sq <= 100; sq++) {
          final c = BoardGeometry.cellOf(sq);
          final square = Rect.fromLTWH(c.col * cell, (9 - c.row) * cell, cell, cell);
          final chip = NumberChip.rect(sq, cell);
          expect(square.contains(chip.topLeft), isTrue, reason: 'square $sq topLeft @ $side');
          expect(square.contains(chip.bottomRight), isTrue, reason: 'square $sq bottomRight @ $side');
        }
      }
    });

    test('plaques are all in the same corner of their square', () {
      const cell = 34.0;
      for (var sq = 1; sq <= 100; sq++) {
        final c = BoardGeometry.cellOf(sq);
        final chip = NumberChip.rect(sq, cell);
        expect(chip.left - c.col * cell, closeTo(cell * 0.04, 0.001));
        expect(chip.top - (9 - c.row) * cell, closeTo(cell * 0.04, 0.001));
      }
    });

    test('numerals are readable on narrow and large phones', () {
      const phones = [Size(320, 496), Size(360, 580), Size(412, 843), Size(600, 900)];
      for (final p in phones) {
        final inner = BoardMetrics.innerSide(p.width, p.height);
        expect(NumberChip.fontSize(inner / 10), greaterThanOrEqualTo(10.5), reason: '$p');
      }
    });
  });

  group('tokens', () {
    test('token artwork never reaches the number plaque', () {
      for (final cell in [26.0, 30.0, 34.0, 60.0]) {
        for (var sq = 1; sq <= 100; sq++) {
          for (final offset in const [-0.2, 0.2, -0.07, 0.07]) {
            final box = TokenMetrics.box(SnakeGeometry.centerOf(sq), offset, cell);
            final chip = NumberChip.rect(sq, cell);
            expect(TokenMetrics.artTop(box), greaterThanOrEqualTo(chip.bottom), reason: 'square $sq @ $cell');
          }
        }
      }
    });

    test('token box stays inside its square', () {
      const cell = 30.0;
      for (var sq = 1; sq <= 100; sq++) {
        final c = BoardGeometry.cellOf(sq);
        final square = Rect.fromLTWH(c.col * cell, (9 - c.row) * cell, cell, cell);
        for (final offset in const [-0.2, 0.2, -0.07, 0.07]) {
          final box = TokenMetrics.box(SnakeGeometry.centerOf(sq), offset, cell);
          expect(box.left, greaterThanOrEqualTo(square.left - 0.001));
          expect(box.right, lessThanOrEqualTo(square.right + 0.001));
          expect(box.bottom, lessThanOrEqualTo(square.bottom + 0.001));
        }
      }
    });
  });

  group('geometry regression', () {
    test('a snake starts on its head square and ends on its tail square', () {
      for (final layout in [BoardPresets.easy, BoardPresets.classic, BoardPresets.hard]) {
        for (final spec in snakeSpecsFor(layout)) {
          final pts = SnakeGeometry.build(spec.head, spec.tail, spec.index);
          expect((pts.first - SnakeGeometry.centerOf(spec.head)).distance, lessThan(0.001));
          expect((pts.last - SnakeGeometry.centerOf(spec.tail)).distance, lessThan(0.001));
        }
      }
    });

    test('square centres follow the zig-zag numbering', () {
      expect(SnakeGeometry.centerOf(1), const Offset(0.5, 9.5));
      expect(SnakeGeometry.centerOf(10), const Offset(9.5, 9.5));
      expect(SnakeGeometry.centerOf(11), const Offset(9.5, 8.5));
      expect(SnakeGeometry.centerOf(20), const Offset(0.5, 8.5));
      expect(SnakeGeometry.centerOf(100), const Offset(0.5, 0.5));
    });
  });

  group('rendering', () {
    for (final side in [280.0, 344.0, 600.0]) {
      testWidgets('all themes and boards paint without errors at $side', (tester) async {
        for (final theme in kThemes) {
          for (final layout in [BoardPresets.easy, BoardPresets.classic, BoardPresets.hard]) {
            await tester.pumpWidget(
              MaterialApp(
                home: Center(
                  child: SizedBox(
                    width: side,
                    height: side,
                    child: Stack(
                      children: [
                        Positioned.fill(child: CustomPaint(painter: BoardPainter(theme))),
                        Positioned.fill(child: CustomPaint(painter: BoardArtPainter(theme: theme, layout: layout))),
                        Positioned.fill(child: CustomPaint(painter: BoardNumbersPainter(theme))),
                      ],
                    ),
                  ),
                ),
              ),
            );
            expect(tester.takeException(), isNull, reason: '${theme.id} ${layout.name}');
          }
        }
      });
    }


    testWidgets('TEMPORARY plaque pixel diagnostics for square 1', (tester) async {
      await tester.runAsync(() async {
        final fontLoader = ui.FontLoader('Inter')
          ..addFont(rootBundle.load('assets/fonts/Inter-SemiBold.otf'))
          ..addFont(rootBundle.load('assets/fonts/Inter-Bold.otf'));
        await fontLoader.load();
        const side = 1000;
        const pixelRatio = 1.0;
        const size = Size(1000, 1000);
        const cell = 100.0;
        final output = Directory('build/board-pixel-diagnostics');
        await output.create(recursive: true);

        for (final theme in kThemes) {
          const layout = BoardPresets.easy;
          final recorder = ui.PictureRecorder();
          final canvas = Canvas(recorder);
          BoardPainter(theme).paint(canvas, size);
          BoardArtPainter(theme: theme, layout: layout).paint(canvas, size);
          BoardNumbersPainter(theme).paint(canvas, size);
          final image = await recorder.endRecording().toImage(side, side);
          final data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
          final png = (await image.toByteData(format: ui.ImageByteFormat.png))!;
          final file = File('build/board-pixel-diagnostics/${theme.id}-easy-square-1.png');
          await file.writeAsBytes(png.buffer.asUint8List());

          final rect = NumberChip.rect(1, cell);
          final points = <String, Offset>{
            'centre': rect.center,
            'grid-25-25': Offset(rect.left + rect.width * 0.25, rect.top + rect.height * 0.25),
            'grid-75-25': Offset(rect.left + rect.width * 0.75, rect.top + rect.height * 0.25),
            'grid-25-75': Offset(rect.left + rect.width * 0.25, rect.top + rect.height * 0.75),
            'grid-75-75': Offset(rect.left + rect.width * 0.75, rect.top + rect.height * 0.75),
            'edge-left-2': Offset(rect.left + 2, rect.center.dy),
            'edge-left-6': Offset(rect.left + 6, rect.center.dy),
            'edge-right-2': Offset(rect.right - 2, rect.center.dy),
            'edge-right-6': Offset(rect.right - 6, rect.center.dy),
            'edge-top-2': Offset(rect.center.dx, rect.top + 2),
            'edge-top-6': Offset(rect.center.dx, rect.top + 6),
            'edge-bottom-2': Offset(rect.center.dx, rect.bottom - 2),
            'edge-bottom-6': Offset(rect.center.dx, rect.bottom - 6),
            'outside-left-2': Offset(rect.left - 2, rect.center.dy),
          };

          print('TEMP DIAGNOSTIC theme=${theme.id} layout=${layout.name} '
              'image=${image.width}x${image.height} pixelRatio=$pixelRatio '
              'rawFormat=rawRgba bytesPerPixel=4 assumedRowBytes=${image.width * 4}');
          print('TEMP DIAGNOSTIC NumberChip.rect='
              'l=${rect.left} t=${rect.top} r=${rect.right} b=${rect.bottom}');
          print('TEMP SOURCE plaque=RRect.fromRectAndRadius(rect, '
              'Radius.circular(cell * 0.08)); fill=theme.numberBg; '
              'border=stroke width cell*0.016 colour numberFg alpha 0.28; '
              'gloss/shadow=none in BoardNumbersPainter; '
              'board-art shadows are on snakes/ladders only; '
              'tile gloss exists only for TileMaterial.lacquer.');
          for (final entry in points.entries) {
            final x = entry.value.dx.round().clamp(0, image.width - 1).toInt();
            final y = entry.value.dy.round().clamp(0, image.height - 1).toInt();
            final offset = (y * image.width + x) * 4;
            final rgba = [
              data.getUint8(offset),
              data.getUint8(offset + 1),
              data.getUint8(offset + 2),
              data.getUint8(offset + 3),
            ];
            print('TEMP PIXEL ${entry.key} at ($x,$y) RGBA=$rgba');
          }
          image.dispose();
        }
      });
    });

    testWidgets('number plaques are drawn above the artwork for all 100 squares', (tester) async {
      await tester.runAsync(() async {
        const side = 1000;
        const size = Size(1000, 1000);
        final cell = side / 10;
        for (final theme in kThemes) {
          for (final layout in [BoardPresets.easy, BoardPresets.classic, BoardPresets.hard]) {
            final recorder = ui.PictureRecorder();
            final canvas = Canvas(recorder);
            BoardPainter(theme).paint(canvas, size);
            BoardArtPainter(theme: theme, layout: layout).paint(canvas, size);
            BoardNumbersPainter(theme).paint(canvas, size);
            final image = await recorder.endRecording().toImage(side, side);
            final data = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
            for (var sq = 1; sq <= 100; sq++) {
              final rect = NumberChip.rect(sq, cell);
              // Sample the plaque's left interior, away from the centred numeral.
              // The previous bottom-centre sample could land on a light glyph.
              final x = (rect.left + cell * 0.04).round();
              final y = rect.center.dy.round();
              final offset = (y * side + x) * 4;
              final plate = theme.numberBg;
              final reason = '${theme.id} ${layout.name} square $sq';
              expect(data.getUint8(offset), closeTo((plate.r * 255).round(), 2), reason: reason);
              expect(data.getUint8(offset + 1), closeTo((plate.g * 255).round(), 2), reason: reason);
              expect(data.getUint8(offset + 2), closeTo((plate.b * 255).round(), 2), reason: reason);
            }
          }
        }
      });
    });

    testWidgets('game screen keeps a square, readable board on small and large phones', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = (await tester.runAsync(AppState.load))!;
      final config = GameConfig(
        players: [
          PlayerConfig(name: 'A', character: GameCharacter.emberFox),
          PlayerConfig(name: 'B', character: GameCharacter.lunaOwl),
        ],
        mode: GameMode.passAndPlay,
        board: BoardDifficulty.classic,
      );
      addTearDown(tester.view.reset);
      for (final size in const [Size(320, 568), Size(360, 640), Size(412, 915), Size(600, 960), Size(800, 1280)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        await tester.pumpWidget(AppScope(state: state, child: MaterialApp(home: GameScreen(config: config))));
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull, reason: 'no overflow at $size');
        final board = tester.getSize(find.byWidgetPredicate((w) => w is CustomPaint && w.painter is BoardPainter));
        expect(board.width, board.height, reason: 'board is square at $size');
        expect(NumberChip.fontSize(board.width / 10), greaterThanOrEqualTo(10.5), reason: 'numerals at $size');
      }
    });
  });
}
