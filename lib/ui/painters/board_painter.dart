import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../logic/board_geometry.dart';
import '../../theme/game_theme.dart';
import 'shapes.dart';

/// Typeface for everything printed on the board (bundled Inter, SIL OFL).
const String kBoardFontFamily = 'Inter';

/// Semi-bold, tabular figures so every numeral has the same width.
TextStyle boardTextStyle(double size, Color color, {FontWeight weight = FontWeight.w600, double letterSpacing = 0}) {
  return TextStyle(
    fontFamily: kBoardFontFamily,
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: 1.0,
    letterSpacing: letterSpacing,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}

void paintCenteredText(Canvas canvas, String text, Offset center, TextStyle style) {
  final tp = TextPainter(text: TextSpan(text: text, style: style), textDirection: TextDirection.ltr)..layout();
  tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
}

/// Sizes shared by the board and the game screen, so they are unit-tested.
class BoardMetrics {
  BoardMetrics._();

  /// Width of the frame around the 10 x 10 grid.
  static const double frame = 6;

  /// Space left free beside the framed board.
  static const double margin = 6;

  /// Portrait grid dimensions for the safe-area space available to the game screen.
  static Size innerSize(double width, double height) => Size(
        math.max(120.0, width - 2 * margin - 2 * frame),
        math.max(120.0, height * 0.70 - 2 * frame),
      );

  /// Legacy square helper retained for callers that explicitly need a square board.
  static double innerSide(double width, double height) {
    final byWidth = width - 2 * margin - 2 * frame;
    final byHeight = height * 0.60 - 2 * frame;
    return math.max(120.0, math.min(math.min(byWidth, byHeight), 640.0));
  }
}

/// Opaque, screen-space number plaque bounds in the top-left of each square.
class NumberChip {
  NumberChip._();

  static const double fontSize = 12.0;
  static const double minWidth = 22.0;
  static const double minHeight = 20.0;

  static Rect rect(int square, double cellW, double cellH) {
    final c = BoardGeometry.cellOf(square);
    final width = math.min(cellW - 2, math.max(minWidth, cellW * 0.84));
    final height = math.min(cellH - 2, math.max(minHeight, cellH * 0.46));
    return Rect.fromLTWH(
      c.col * cellW + cellW * 0.05,
      (9 - c.row) * cellH + cellH * 0.05,
      width,
      height,
    );
  }
}

/// Where a token is drawn. Token artwork stays in the lower half of its square,
/// below the number plaque.
class TokenMetrics {
  TokenMetrics._();

  /// Original single-player footprint, retained exactly from the pre-1C layout.
  static double size(double cellW, double cellH) => math.min(cellW * 0.56, cellH * 0.52);

  /// Slightly larger starting footprint for adaptive multiplayer layouts only.
  static double multiplayerSize(double cellW, double cellH) => math.min(cellW * 0.58, cellH * 0.52);

  /// Requested scale follows the approved 1 / 0.8 / 0.55 progression. The
  /// available lower-cell height caps it when a large square would hit a plaque.
  static double scaleFor(int playerCount, double cellW, double cellH) {
    if (playerCount < 1 || playerCount > 4) {
      throw ArgumentError('Token layout supports one to four players.');
    }
    if (playerCount == 1) return 1.0;
    final requested = playerCount == 2 ? 0.8 : 0.55;
    final plaqueBottom = NumberChip.rect(1, cellW, cellH).bottom - 9 * cellH;
    // Two players use a 0.1-cell row stagger; their 0.26-cell horizontal
    // separation keeps face centres apart while preserving the 0.8 scale.
    // Three/four players use ±0.1-cell rows, capped against the true plaque edge.
    final backCentre = playerCount == 2 ? 0.69 : 0.663;
    final frontCentre = playerCount == 2 ? 0.79 : 0.863;
    final maxPawnSize = 2 * math.min(cellH * backCentre - plaqueBottom,
        cellH * (1 - frontCentre)) - 0.4;
    return math.min(requested, maxPawnSize / multiplayerSize(cellW, cellH));
  }

  /// Horizontal positions in cell units. Each row is centred as a group.
  static double xFor(int playerIndex, int playerCount) {
    if (playerIndex < 0 || playerIndex >= playerCount || playerCount < 1 || playerCount > 4) {
      throw ArgumentError('Invalid player index/count for token layout.');
    }
    const positions = <int, List<double>>{
      1: [0],
      2: [-0.13, 0.13],
      3: [-0.13, 0.13, 0],
      4: [-0.13, 0.13, -0.13, 0.13],
    };
    return positions[playerCount]![playerIndex];
  }

  /// Back row is painted first at -0.1 cell; front row is painted last at +0.1.
  static double yFor(int playerIndex, int playerCount) {
    if (playerIndex < 0 || playerIndex >= playerCount || playerCount < 1 || playerCount > 4) {
      throw ArgumentError('Invalid player index/count for token layout.');
    }
    if (playerCount == 1) return 0;
    if (playerCount == 2) return playerIndex == 0 ? -0.05 : 0.05;
    return playerIndex < 2 ? -0.1 : 0.1;
  }

  /// One-player placement is deliberately byte-for-byte geometrically equivalent
  /// to the original bottom-aligned box. Multi-player boxes are centred in a
  /// compact two-row group below the plaque; width and height scale together.
  static Rect boxFor(Offset center, int playerIndex, int playerCount, double cellW, double cellH) {
    if (playerCount == 1) return box(center, 0, cellW, cellH);
    final s = multiplayerSize(cellW, cellH) * scaleFor(playerCount, cellW, cellH);
    final cx = (center.dx + xFor(playerIndex, playerCount)) * cellW;
    final groupOffset = playerCount == 2 ? 0.24 : 0.263;
    final cy = center.dy * cellH + cellH * (groupOffset + yFor(playerIndex, playerCount));
    return Rect.fromCenter(center: Offset(cx, cy), width: s, height: s);
  }

  /// Compatibility helper for the original single-pawn box.
  static Rect box(Offset center, double offsetUnits, double cellW, double cellH) {
    final s = size(cellW, cellH);
    final cx = (center.dx + offsetUnits) * cellW;
    final bottom = (center.dy + 0.5) * cellH;
    return Rect.fromLTWH(cx - s / 2, bottom - s, s, s);
  }

  /// Upper 45% of the art box is the face/silhouette-critical region.
  static Rect faceRect(Rect box) => Rect.fromLTWH(box.left, box.top, box.width, box.height * 0.45);
  static Offset faceCenter(Rect box) => faceRect(box).center;

  /// Highest point of the character artwork inside its box.
  static double artTop(Rect box) => box.top + box.height * 0.08;
}

/// Layer 1: tiles in the theme material, grout, START and FINISH.
class BoardPainter extends CustomPainter {
  BoardPainter(this.theme);

  final GameTheme theme;

  @override
  void paint(Canvas canvas, Size size) {
    final cellW = size.width / 10;
    final cellH = size.height / 10;
    final unit = math.min(cellW, cellH);
    final board = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(unit * 0.16));
    canvas.save();
    canvas.clipRRect(board);
    canvas.drawRect(Offset.zero & size, Paint()..color = theme.grout);

    final gap = unit * 0.03;
    final radius = Radius.circular(unit * 0.06);
    for (var sq = 1; sq <= 100; sq++) {
      final c = BoardGeometry.cellOf(sq);
      final rect = Rect.fromLTWH(c.col * cellW, (9 - c.row) * cellH, cellW, cellH).deflate(gap);
      _tile(canvas, RRect.fromRectAndRadius(rect, radius), rect, sq, (c.col + c.row).isEven, cellW, cellH, unit);
    }
    _start(canvas, cellW, cellH, unit);
    _finish(canvas, cellW, cellH, unit);
    canvas.restore();

    // Inlay line and a dark keyline just inside the frame.
    canvas.drawRRect(
      board.deflate(unit * 0.03),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = unit * 0.035
        ..color = theme.inlay.withValues(alpha: 0.9),
    );
    canvas.drawRRect(
      board.deflate(unit * 0.075),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = unit * 0.02
        ..color = Colors.black.withValues(alpha: 0.35),
    );
  }

  void _tile(Canvas canvas, RRect rr, Rect rect, int sq, bool even, double cellW, double cellH, double unit) {
    var base = even ? theme.tileA : theme.tileB;
    if (sq == 1) base = theme.tileStart;
    if (sq == 100) base = theme.tileEnd;
    final material = theme.tileMaterial;
    final lightMix = switch (material) {
      TileMaterial.ceramic => 0.30,
      TileMaterial.lacquer => 0.07,
      TileMaterial.stone => 0.12,
    };
    final darkMix = switch (material) {
      TileMaterial.ceramic => 0.07,
      TileMaterial.lacquer => 0.30,
      TileMaterial.stone => 0.16,
    };
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(base, Colors.white, lightMix)!,
            base,
            Color.lerp(base, Colors.black, darkMix)!,
          ],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(rect),
    );

    final r = unit * 0.06;
    final lightEdge = Path()
      ..moveTo(rect.left + r, rect.top + unit * 0.01)
      ..lineTo(rect.right - r, rect.top + unit * 0.01)
      ..moveTo(rect.left + unit * 0.01, rect.top + r)
      ..lineTo(rect.left + unit * 0.01, rect.bottom - r);
    final darkEdge = Path()
      ..moveTo(rect.left + r, rect.bottom - unit * 0.01)
      ..lineTo(rect.right - r, rect.bottom - unit * 0.01)
      ..moveTo(rect.right - unit * 0.01, rect.top + r)
      ..lineTo(rect.right - unit * 0.01, rect.bottom - r);
    final edgeWidth = material == TileMaterial.stone ? unit * 0.04 : unit * 0.022;
    canvas.drawPath(
      lightEdge,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = edgeWidth
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: material == TileMaterial.ceramic ? 0.55 : 0.14),
    );
    canvas.drawPath(
      darkEdge,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = edgeWidth
        ..strokeCap = StrokeCap.round
        ..color = Colors.black.withValues(alpha: material == TileMaterial.ceramic ? 0.10 : 0.28),
    );

    if (material == TileMaterial.lacquer) {
      // A soft gloss across the upper half of each lacquered tile.
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTRB(rect.left, rect.top, rect.right, rect.top + cellH * 0.5), Radius.circular(unit * 0.06)),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.white.withValues(alpha: 0.07), Colors.white.withValues(alpha: 0.0)],
          ).createShader(rect),
      );
    } else if (material == TileMaterial.stone) {
      // Deterministic weathering specks, the same on every launch.
      final rng = math.Random(sq * 31 + 7);
      for (var i = 0; i < 4; i++) {
        canvas.drawCircle(
          Offset(rect.left + rng.nextDouble() * rect.width, rect.top + rng.nextDouble() * rect.height),
          unit * (0.012 + rng.nextDouble() * 0.018),
          Paint()..color = Colors.black.withValues(alpha: 0.10),
        );
      }
    }
  }

  void _label(Canvas canvas, Rect cellRect, String text, double cellW, double cellH, double unit) {
    final plate = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cellRect.center.dx, cellRect.bottom - cellH * 0.16),
        width: cellW * 0.84,
        height: cellH * 0.2,
      ),
      Radius.circular(unit * 0.06),
    );
    canvas.drawRRect(plate, Paint()..color = theme.numberBg);
    paintCenteredText(
      canvas,
      text,
      plate.center,
      boardTextStyle(unit * 0.125, theme.numberFg, weight: FontWeight.w700, letterSpacing: unit * 0.018),
    );
  }

  void _start(Canvas canvas, double cellW, double cellH, double unit) {
    final r = Rect.fromLTWH(0, 9 * cellH, cellW, cellH);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = unit * 0.05
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = Colors.white.withValues(alpha: 0.6);
    for (var i = 0; i < 2; i++) {
      final x = r.left + cellW * (0.60 + i * 0.14);
      final path = Path()
        ..moveTo(x, r.top + cellH * 0.2)
        ..lineTo(x + cellW * 0.09, r.top + cellH * 0.31)
        ..lineTo(x, r.top + cellH * 0.42);
      canvas.drawPath(path, p);
    }
    _label(canvas, r, 'START', cellW, cellH, unit);
  }

  void _finish(Canvas canvas, double cellW, double cellH, double unit) {
    final r = Rect.fromLTWH(0, 0, cellW, cellH);
    final c = Offset(r.left + cellW * 0.62, r.top + cellH * 0.57);
    final gold = Color.lerp(theme.tileEnd, Colors.black, 0.4)!;
    canvas.drawCircle(
      c,
      unit * 0.15,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = unit * 0.025
        ..color = gold.withValues(alpha: 0.85),
    );
    canvas.drawPath(starPath(c, unit * 0.11, unit * 0.045, points: 8), Paint()..color = gold.withValues(alpha: 0.9));
    _label(canvas, r, 'FINISH', cellW, cellH, unit);
  }

  @override
  bool shouldRepaint(BoardPainter old) => old.theme.id != theme.id;
}

/// Layer 3, above board art: opaque, high-contrast plaques for all 100 numerals.
class BoardNumbersPainter extends CustomPainter {
  BoardNumbersPainter(this.theme);

  final GameTheme theme;

  @override
  void paint(Canvas canvas, Size size) {
    final cellW = size.width / 10;
    final cellH = size.height / 10;
    final unit = math.min(cellW, cellH);
    for (var sq = 1; sq <= 100; sq++) {
      final rect = NumberChip.rect(sq, cellW, cellH);
      final plaque = RRect.fromRectAndRadius(
        rect,
        Radius.circular(math.min(3.0, unit * 0.08)),
      );
      canvas.drawRRect(plaque, Paint()..color = theme.numberBg);
      canvas.drawRRect(
        plaque,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.7
          ..color = theme.inlay.withValues(alpha: 0.65),
      );
      final tp = _layout('$sq', NumberChip.fontSize);
      tp.paint(canvas, rect.center - Offset(tp.width / 2, tp.height / 2));
    }
  }

  TextPainter _layout(String text, double fontSize) {
    return TextPainter(
      text: TextSpan(text: text, style: boardTextStyle(
        fontSize, theme.numberFg, weight: FontWeight.w700)),
      textDirection: TextDirection.ltr,
    )..layout();
  }

  @override
  bool shouldRepaint(BoardNumbersPainter old) => old.theme.id != theme.id;
}
