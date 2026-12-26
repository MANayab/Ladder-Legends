import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ladder_legends/logic/board_generator.dart';
import 'package:ladder_legends/logic/board_geometry.dart';
import 'package:ladder_legends/models/board_layout.dart';
import 'package:ladder_legends/models/character.dart';
import 'package:ladder_legends/models/player_config.dart';
import 'package:ladder_legends/services/app_state.dart';
import 'package:ladder_legends/theme/game_theme.dart';
import 'package:ladder_legends/ui/painters/board_art_painter.dart';
import 'package:ladder_legends/ui/painters/board_painter.dart';
import 'package:ladder_legends/ui/screens/game_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('themes', () {
    test('there are three distinct themes with the approved names', () {
      expect(kThemes.map((t) => t.name), ['Verdant Atelier', 'Nocturne', 'Relic']);
      expect(kThemes.map((t) => t.id).toSet().length, 3);
    });

    test('number plaques meet minimum screen-space size and type size', () {
      expect(NumberChip.fontSize, greaterThanOrEqualTo(12));
      for (final size in const [Size(30, 42), Size(32, 44), Size(36, 58), Size(60, 80)]) {
        for (var square = 1; square <= 100; square++) {
          final plaque = NumberChip.rect(square, size.width, size.height);
          expect(plaque.width, greaterThanOrEqualTo(22), reason: 'square $square @ $size');
          expect(plaque.height, greaterThanOrEqualTo(19.99), reason: 'square $square @ $size');
        }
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
        expect(chip.left - c.col * cell, closeTo(cell * 0.05, 0.001));
        expect(chip.top - (9 - c.row) * cell, closeTo(cell * 0.05, 0.001));
      }
    });

    test('numerals are readable on narrow and large phones', () {
      const phones = [Size(320, 496), Size(360, 580), Size(412, 843), Size(600, 900)];
      for (final p in phones) {
        expect(NumberChip.fontSize, greaterThanOrEqualTo(12), reason: '$p');
      }
    });
  });

  group('tokens', () {
    test('adaptive pawn layouts keep faces visible and boxes plaque-safe on all squares', () {
      const dimensions = [Size(26, 42), Size(30, 44), Size(34, 54), Size(60, 80)];
      var minimumVisibility = 1.0;
      var minimumCellEdgeClearance = double.infinity;
      var minimumPlaqueClearance = double.infinity;
      final minimumFaceSeparation = <int, double>{2: double.infinity, 3: double.infinity, 4: double.infinity};
      for (final size in dimensions) {
        final cellW = size.width;
        final cellH = size.height;
        for (final count in [2, 3, 4]) {
          final actualScale = TokenMetrics.scaleFor(count, cellW, cellH);
          expect(actualScale, greaterThan(0));
          for (var square = 1; square <= 100; square++) {
            final centre = SnakeGeometry.centerOf(square);
            final cell = BoardGeometry.cellOf(square);
            final cellRect = Rect.fromLTWH(cell.col * cellW, (9 - cell.row) * cellH, cellW, cellH);
            final plaque = NumberChip.rect(square, cellW, cellH);
            final boxes = [for (var i = 0; i < count; i++) TokenMetrics.boxFor(centre, i, count, cellW, cellH)];
            for (var i = 0; i < count; i++) {
              final box = boxes[i];
              final cellClearance = [
                box.left - cellRect.left,
                cellRect.right - box.right,
                box.top - cellRect.top,
                cellRect.bottom - box.bottom,
              ].reduce((a, b) => a < b ? a : b);
              if (cellClearance < minimumCellEdgeClearance) minimumCellEdgeClearance = cellClearance;
              final plaqueClearance = box.top - plaque.bottom;
              if (plaqueClearance < minimumPlaqueClearance) minimumPlaqueClearance = plaqueClearance;
              expect(cellRect.contains(box.topLeft) && cellRect.contains(box.bottomRight), isTrue,
                  reason: '$count players, square $square, $size, pawn $i');
              expect(box.overlaps(plaque), isFalse,
                  reason: '$count players, square $square, $size, pawn $i overlaps plaque');
              final face = TokenMetrics.faceRect(box);
              var visibleArea = face.width * face.height;
              for (var front = 0; front < count; front++) {
                if (TokenMetrics.yFor(front, count) <= TokenMetrics.yFor(i, count)) continue;
                final covered = face.intersect(boxes[front]);
                if (!covered.isEmpty) visibleArea -= covered.width * covered.height;
              }
              final visibility = visibleArea / (face.width * face.height);
              if (visibility < minimumVisibility) minimumVisibility = visibility;
              expect(visibility, greaterThanOrEqualTo(0.60),
                  reason: '$count players, square $square, $size, pawn $i');
              for (var j = i + 1; j < count; j++) {
                final a = TokenMetrics.faceCenter(box);
                final b = TokenMetrics.faceCenter(boxes[j]);
                final separation = math.sqrt(math.pow((a.dx - b.dx) / cellW, 2) +
                    math.pow((a.dy - b.dy) / cellH, 2));
                if (separation < minimumFaceSeparation[count]!) minimumFaceSeparation[count] = separation;
                expect(separation, greaterThanOrEqualTo(0.2 - 0.0001),
                    reason: '$count players, square $square, $size, pair $i/$j');
              }
            }
          }
        }
      }
      // Explicit start-square coverage (square 1) for each multiplayer count.
      for (final count in [2, 3, 4]) {
        final centre = SnakeGeometry.centerOf(1);
        final boxes = [for (var i = 0; i < count; i++) TokenMetrics.boxFor(centre, i, count, 26, 42)];
        for (var i = 0; i < count; i++) {
          expect(boxes[i].overlaps(NumberChip.rect(1, 26, 42)), isFalse);
          expect(boxes[i].top, greaterThanOrEqualTo(9 * 42));
          expect(boxes[i].bottom, lessThanOrEqualTo(10 * 42));
        }
      }
      expect(minimumVisibility, greaterThanOrEqualTo(0.60));
      expect(minimumFaceSeparation[2], greaterThanOrEqualTo(0.1999));
      expect(minimumFaceSeparation[3], greaterThanOrEqualTo(0.1999));
      expect(minimumFaceSeparation[4], greaterThanOrEqualTo(0.1999));
      // Emit the worst-case measured geometry so the PR has concrete QA evidence.
      print(
        'PAWN_LAYOUT_METRICS '
        'min_face_visibility_pct=${(minimumVisibility * 100).toStringAsFixed(2)} '
        'min_face_separation_2=${minimumFaceSeparation[2]!.toStringAsFixed(4)} '
        'min_face_separation_3=${minimumFaceSeparation[3]!.toStringAsFixed(4)} '
        'min_face_separation_4=${minimumFaceSeparation[4]!.toStringAsFixed(4)} '
        'min_cell_edge_clearance_px=${minimumCellEdgeClearance.toStringAsFixed(3)} '
        'min_plaque_clearance_px=${minimumPlaqueClearance.toStringAsFixed(3)}',
      );
    });

    test('one-player pawn geometry is unchanged', () {
      for (final dimensions in const [Size(26, 42), Size(30, 44), Size(34, 54), Size(60, 80)]) {
        for (var square = 1; square <= 100; square++) {
          final centre = SnakeGeometry.centerOf(square);
          final original = TokenMetrics.box(centre, 0, dimensions.width, dimensions.height);
          final adaptive = TokenMetrics.boxFor(centre, 0, 1, dimensions.width, dimensions.height);
          expect(adaptive, original, reason: 'square $square @ $dimensions');
          expect(TokenMetrics.scaleFor(1, dimensions.width, dimensions.height), 1.0);
          expect(TokenMetrics.size(dimensions.width, dimensions.height),
              math.min(dimensions.width * 0.56, dimensions.height * 0.52));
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

    test('snake bodies are slim, tapered and banded on every species', () {
      for (final sampleCount in [24, 36, 40]) {
        final headWidth = SnakeGeometry.bodyWidth(100, 0, sampleCount);
        final tailWidth = SnakeGeometry.bodyWidth(100, sampleCount - 1, sampleCount);
        expect(headWidth, closeTo(18, 0.001));
        expect(tailWidth, closeTo(5.4, 0.001));
        expect(headWidth, greaterThan(tailWidth));
        expect(SnakeGeometry.bandSampleIndices(sampleCount), isNotEmpty);
        expect(
          SnakeGeometry.bandSampleIndices(sampleCount).every((i) => i > 0 && i < sampleCount - 1),
          isTrue,
        );
      }
    });
  });

  group('rendering', () {
    testWidgets('plaque faces remain opaque and readable for every theme and square', (tester) async {
      const boardSize = Size(640, 880);
      tester.view.physicalSize = const Size(800, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final boundaryKey = GlobalKey();
      const emptyLayout = BoardLayout(name: 'Empty artwork', snakes: {}, ladders: {});

      Future<({ui.Image image, ByteData data})> capture(
        GameTheme theme,
        BoardLayout layout,
      ) async {
        await tester.pumpWidget(MaterialApp(
          home: Center(
            child: RepaintBoundary(
              key: boundaryKey,
              child: SizedBox(
                width: boardSize.width,
                height: boardSize.height,
                child: Stack(
                  children: [
                    Positioned.fill(child: CustomPaint(painter: BoardPainter(theme))),
                    Positioned.fill(child: CustomPaint(
                      painter: BoardArtPainter(theme: theme, layout: layout),
                    )),
                    Positioned.fill(child: CustomPaint(painter: BoardNumbersPainter(theme))),
                  ],
                ),
              ),
            ),
          ),
        ));
        await tester.pump();
        final boundary = boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final captured = await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 1);
          final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
          return (image: image, data: data!);
        });
        return captured!;
      }

      int channelDistance(int r, int g, int b, Color target) {
        final argb = target.toARGB32();
        final dr = r - ((argb >> 16) & 0xFF);
        final dg = g - ((argb >> 8) & 0xFF);
        final db = b - (argb & 0xFF);
        return dr * dr + dg * dg + db * db;
      }

      for (final theme in kThemes) {
        final classic = await capture(theme, BoardPresets.classic);
        final empty = await capture(theme, emptyLayout);
        final image = classic.image;
        final data = classic.data;
        final emptyData = empty.data;

        for (var square = 1; square <= 100; square++) {
          final plaque = NumberChip.rect(
            square,
            boardSize.width / 10,
            boardSize.height / 10,
          ).deflate(2);
          final left = plaque.left.ceil();
          final top = plaque.top.ceil();
          final right = plaque.right.floor();
          final bottom = plaque.bottom.floor();
          var backgroundLike = 0;
          var numeralLike = 0;
          var sampledPixels = 0;

          for (var y = top; y < bottom; y++) {
            for (var x = left; x < right; x++) {
              final offset = (y * image.width + x) * 4;
              final red = data.getUint8(offset);
              final green = data.getUint8(offset + 1);
              final blue = data.getUint8(offset + 2);
              final alpha = data.getUint8(offset + 3);
              final emptyOffset = (y * empty.image.width + x) * 4;
              for (var channel = 0; channel < 4; channel++) {
                expect(
                  data.getUint8(offset + channel),
                  emptyData.getUint8(emptyOffset + channel),
                  reason: '${theme.id} square $square plaque pixel changed with artwork beneath it at ($x,$y)',
                );
              }
              sampledPixels++;
              if (alpha == 255) {
                final bgDistance = channelDistance(red, green, blue, theme.numberBg);
                final fgDistance = channelDistance(red, green, blue, theme.numberFg);
                if (bgDistance <= fgDistance) {
                  backgroundLike++;
                } else {
                  numeralLike++;
                }
              }
            }
          }

          final backgroundCoverage = backgroundLike / sampledPixels;
          final numeralCoverage = numeralLike / sampledPixels;
          expect(
            backgroundCoverage,
            greaterThanOrEqualTo(0.55),
            reason: '${theme.id} square $square background-like coverage '
                '${(backgroundCoverage * 100).toStringAsFixed(1)}% '
                '($backgroundLike/$sampledPixels); numeral-like=$numeralLike',
          );
          expect(
            numeralCoverage,
            greaterThanOrEqualTo(0.05),
            reason: '${theme.id} square $square numeral-like coverage '
                '${(numeralCoverage * 100).toStringAsFixed(1)}% '
                '($numeralLike/$sampledPixels); background-like=$backgroundLike',
          );
        }

        image.dispose();
        empty.image.dispose();
      }
    });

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


    test('number plaques remain in the top-left corner and meet minimum dimensions', () {
      const cellW = 34.0;
      const cellH = 42.0;
      for (var square = 1; square <= 100; square++) {
        final cell = BoardGeometry.cellOf(square);
        final rect = NumberChip.rect(square, cellW, cellH);
        expect(rect.left - cell.col * cellW, closeTo(cellW * 0.05, 0.001));
        expect(rect.top - (9 - cell.row) * cellH, closeTo(cellH * 0.05, 0.001));
        expect(rect.width, greaterThanOrEqualTo(22));
        expect(rect.height, greaterThanOrEqualTo(19.99));
      }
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
        final cellWidth = board.width / 10;
        final cellHeight = board.height / 10;
        expect(board.width, greaterThanOrEqualTo(size.width * 0.96), reason: 'playable width at $size');
        expect(board.width, lessThanOrEqualTo(size.width), reason: 'playable width stays within safe width at $size');
        expect(board.height / size.height, inInclusiveRange(0.65, 0.72),
            reason: 'playable grid uses the expected portrait height ratio at $size');
        expect(cellHeight, greaterThan(cellWidth), reason: 'portrait cells at $size');
        expect(NumberChip.fontSize, greaterThanOrEqualTo(12), reason: 'numerals at $size');
      }
    });
  });
}
