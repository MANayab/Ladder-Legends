import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ladder_legends/logic/board_generator.dart';
import 'package:ladder_legends/logic/board_geometry.dart';
import 'package:ladder_legends/theme/game_theme.dart';
import 'package:ladder_legends/ui/painters/board_art_painter.dart';
import 'package:ladder_legends/ui/painters/board_painter.dart';

void main() {
  group('number chips', () {
    test('every chip stays inside its own square at all phone and tablet sizes', () {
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

    test('chips are all in the same corner of their square', () {
      const cell = 34.0;
      for (var sq = 1; sq <= 100; sq++) {
        final c = BoardGeometry.cellOf(sq);
        final chip = NumberChip.rect(sq, cell);
        expect(chip.left - c.col * cell, closeTo(cell * 0.05, 0.001));
        expect(chip.top - (9 - c.row) * cell, closeTo(cell * 0.05, 0.001));
      }
    });

    test('numbers are large enough to read on a narrow phone', () {
      // 320 dp wide phone: board about 288 dp -> cell about 28.8 dp.
      expect(NumberChip.fontSize(28.8), greaterThanOrEqualTo(10));
    });
  });

  group('snake geometry', () {
    test('a snake starts on its head square and ends on its tail square', () {
      for (final layout in [BoardPresets.easy, BoardPresets.classic, BoardPresets.hard]) {
        for (final spec in snakeSpecsFor(layout)) {
          final pts = SnakeGeometry.build(spec.head, spec.tail, spec.index);
          expect((pts.first - SnakeGeometry.centerOf(spec.head)).distance, lessThan(0.001));
          expect((pts.last - SnakeGeometry.centerOf(spec.tail)).distance, lessThan(0.001));
        }
      }
    });

    test('token centres match the zig-zag board numbering', () {
      final one = SnakeGeometry.centerOf(1);
      final ten = SnakeGeometry.centerOf(10);
      final eleven = SnakeGeometry.centerOf(11);
      final hundred = SnakeGeometry.centerOf(100);
      expect(one.dx, 0.5);
      expect(one.dy, 9.5);
      expect(ten.dx, 9.5);
      expect(eleven.dx, 9.5);
      expect(eleven.dy, 8.5);
      expect(hundred.dx, 0.5);
      expect(hundred.dy, 0.5);
    });
  });

  group('board rendering', () {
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
  });
}
