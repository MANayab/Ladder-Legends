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
          final chip = NumberChip.rect(sq, cell, cell);
          expect(square.contains(chip.topLeft), isTrue, reason: 'square $sq topLeft @ $side');
          expect(square.contains(chip.bottomRight), isTrue, reason: 'square $sq bottomRight @ $side');
        }
      }
    });

    test('plaques are all in the same corner of their square', () {
      const cell = 34.0;
      for (var sq = 1; sq <= 100; sq++) {
        final c = BoardGeometry.cellOf(sq);
        final chip = NumberChip.rect(sq, cell, cell);
        expect(chip.left - c.col * cell, closeTo(cell * 0.04, 0.001));
        expect(chip.top - (9 - c.row) * cell, closeTo(cell * 0.04, 0.001));
      }
    });

    test('numerals are readable on narrow and large phones', () {
      const phones = [Size(320, 496), Size(360, 580), Size(412, 843), Size(600, 900)];
      for (final p in phones) {
        final inner = BoardMetrics.innerSide(p.width, p.height);
        expect(NumberChip.fontSize(inner / 10, inner / 10), greaterThanOrEqualTo(10.5), reason: '$p');
      }
    });
  });

  group('tokens', () {
    test('token artwork never reaches the number plaque', () {
      for (final cell in [26.0, 30.0, 34.0, 60.0]) {
        for (var sq = 1; sq <= 100; sq++) {
          for (final offset in const [-0.2, 0.2, -0.07, 0.07]) {
            final box = TokenMetrics.box(SnakeGeometry.centerOf(sq), offset, cell, cell);
            final chip = NumberChip.rect(sq, cell, cell);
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
          final box = TokenMetrics.box(SnakeGeometry.centerOf(sq), offset, cell, cell);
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


    testWidgets('number plaques render above artwork with readable numerals for all squares', (tester) async {
      await tester.runAsync(() async {
        // Load the bundled fonts: widget tests otherwise use the Ahem block font.
        final fontLoader = FontLoader('Inter')
          ..addFont(rootBundle.load('assets/fonts/Inter-SemiBold.otf'))
          ..addFont(rootBundle.load('assets/fonts/Inter-Bold.otf'));
        await fontLoader.load();

        const logicalSide = 1000.0;
        const pixelRatio = 1.0;
        const size = Size(logicalSide, logicalSide);
        final imageSide = (logicalSide * pixelRatio).round();
        const gridSide = 13;
        const sampleCount = gridSide * gridSide;
        const edgeMargin = logicalSide / 10 * 0.08;

        List<int> pixelAt(ByteData bytes, int x, int y) {
          // rawRgba is row-major RGBA; this render is opaque, so premultiplication is immaterial.
          final offset = (y * imageSide + x) * 4;
          return [
            bytes.getUint8(offset),
            bytes.getUint8(offset + 1),
            bytes.getUint8(offset + 2),
            bytes.getUint8(offset + 3),
          ];
        }

        bool matches(List<int> pixel, Color color, int tolerance) {
          return (pixel[0] - (color.r * 255).round()).abs() <= tolerance &&
              (pixel[1] - (color.g * 255).round()).abs() <= tolerance &&
              (pixel[2] - (color.b * 255).round()).abs() <= tolerance;
        }

        int colourDistance(List<int> a, List<int> b) {
          return (a[0] - b[0]).abs() + (a[1] - b[1]).abs() + (a[2] - b[2]).abs();
        }

        for (final theme in kThemes) {
          for (final layout in [BoardPresets.easy, BoardPresets.classic, BoardPresets.hard]) {
            Future<ui.Image> renderBoard({required bool includePlaques}) async {
              final recorder = ui.PictureRecorder();
              final canvas = Canvas(recorder)..scale(pixelRatio);
              BoardPainter(theme).paint(canvas, size);
              BoardArtPainter(theme: theme, layout: layout).paint(canvas, size);
              if (includePlaques) {
                BoardNumbersPainter(theme).paint(canvas, size);
              }
              return recorder.endRecording().toImage(imageSide, imageSide);
            }

            // The art-only image is the control; the full image adds only number plaques.
            final artOnlyImage = await renderBoard(includePlaques: false);
            final fullImage = await renderBoard(includePlaques: true);
            expect(fullImage.width, imageSide, reason: '${theme.id} ${layout.name} pixel width');
            expect(fullImage.height, imageSide, reason: '${theme.id} ${layout.name} pixel height');
            final artOnlyBytes = (await artOnlyImage.toByteData(format: ui.ImageByteFormat.rawRgba))!;
            final fullBytes = (await fullImage.toByteData(format: ui.ImageByteFormat.rawRgba))!;

            for (var square = 1; square <= 100; square++) {
              final rect = NumberChip.rect(square, logicalSide / 10, logicalSide / 10);
              // Deflate beyond the rounded corners and stroke so samples measure the plaque body.
              final interior = rect.deflate(edgeMargin);
              var bodyHits = 0;
              var numeralHits = 0;
              var overlayHits = 0;
              var firstPoint = '';
              var firstFull = <int>[];
              var firstArt = <int>[];

              for (var row = 0; row < gridSide; row++) {
                for (var column = 0; column < gridSide; column++) {
                  final logicalX = interior.left + (column + 0.5) * interior.width / gridSide;
                  final logicalY = interior.top + (row + 0.5) * interior.height / gridSide;
                  final x = (logicalX * pixelRatio).floor().clamp(0, imageSide - 1).toInt();
                  final y = (logicalY * pixelRatio).floor().clamp(0, imageSide - 1).toInt();
                  final fullPixel = pixelAt(fullBytes, x, y);
                  final artPixel = pixelAt(artOnlyBytes, x, y);
                  if (firstPoint.isEmpty) {
                    firstPoint = '($x,$y)';
                    firstFull = fullPixel;
                    firstArt = artPixel;
                  }

                  // Background hits prove the opaque plaque body dominates its interior.
                  if (matches(fullPixel, theme.numberBg, 18)) bodyHits++;
                  // Foreground hits prove the numeral itself is painted inside the plaque.
                  if (matches(fullPixel, theme.numberFg, 40)) numeralHits++;
                  // Difference from art-only proves the plaque overlays the underlying board/art.
                  if (colourDistance(fullPixel, artPixel) >= 60) overlayHits++;
                }
              }

              final reason = '${theme.id} ${layout.name} square $square '
                  'sample=$firstPoint fullRGBA=$firstFull artOnlyRGBA=$firstArt '
                  'body=$bodyHits/$sampleCount numeral=$numeralHits/$sampleCount overlay=$overlayHits/$sampleCount';
              expect(
                overlayHits,
                greaterThanOrEqualTo((sampleCount / 2).ceil()),
                reason: '$reason; plaque interior must differ clearly from the art-only render',
              );
              expect(
                bodyHits,
                greaterThan(numeralHits),
                reason: '$reason; numberBg must be the most frequent interior colour',
              );
              expect(
                bodyHits,
                greaterThanOrEqualTo(30),
                reason: '$reason; enough interior samples must match numberBg',
              );
              expect(
                numeralHits,
                greaterThanOrEqualTo(1),
                reason: '$reason; at least one interior sample must match numberFg',
              );
            }

            artOnlyImage.dispose();
            fullImage.dispose();
          }
        }
      });
    });

    testWidgets('game screen keeps the portrait board dimensions and readable numerals across phones', (tester) async {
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
      for (final size in const [
        Size(320, 568),
        Size(360, 640),
        Size(411, 891),
        Size(412, 915),
        Size(600, 960),
        Size(800, 1280),
      ]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        await tester.pumpWidget(AppScope(state: state, child: MaterialApp(home: GameScreen(config: config))));
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull, reason: 'no overflow at $size');
        final board = tester.getSize(find.byWidgetPredicate((w) => w is CustomPaint && w.painter is BoardPainter));
        final frame = size.width <= 340 ? 5.0 : 6.0;
        final expectedGridWidth = size.width - frame * 2;
        final expectedGridHeight = size.height * 0.70 - frame * 2;
        final cellWidth = board.width / 10;
        final cellHeight = board.height / 10;
        expect(board.width, greaterThanOrEqualTo(size.width * 0.96), reason: 'playable width at $size');
        expect(board.width, lessThanOrEqualTo(size.width), reason: 'playable width stays within safe width at $size');
        expect(board.height, closeTo(expectedGridHeight, 2.0), reason: 'grid uses 70% safe height minus frame at $size');
        expect(board.width, greaterThanOrEqualTo(size.width * 0.96), reason: 'playable width at $size');
        expect(cellHeight, greaterThan(cellWidth), reason: 'portrait cells at $size');
        expect(NumberChip.fontSize(cellWidth, cellHeight), greaterThanOrEqualTo(10.5), reason: 'numerals at $size');
      }
    });
  });
}
