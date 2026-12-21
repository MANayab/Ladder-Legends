import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/game_theme.dart';

/// A perspective-projected cube. All six faces are drawn with independent
/// lighting and pip layouts; [value] is the engine-authoritative front face.
class DiceThrowPainter extends CustomPainter {
  const DiceThrowPainter({
    required this.theme,
    required this.value,
    required this.rotationX,
    required this.rotationY,
    required this.rotationZ,
    required this.reduceEffects,
  }) : assert(value >= 1 && value <= 6);

  /// Fixed ink colour: die pips must remain legible on every theme and light face.
  static const Color pipColor = Color(0xFF0F172A);

  /// A settled Ludo-style die faces the player square-on; only its front face
  /// has visible area. Rotation is reserved for the throw animation.
  static const double settledRotationX = 0;
  static const double settledRotationY = 0;
  static const double settledRotationZ = 0;

  /// Face order matches [_faces]: front, back, top, bottom, right, left.
  /// Opposite faces always total seven, with the engine result on the front.
  static List<int> faceValuesFor(int value) {
    assert(value >= 1 && value <= 6);
    final pairs = <List<int>>[
      [1, 6], [2, 5], [3, 4],
    ].where((pair) => !pair.contains(value)).toList();
    return List<int>.unmodifiable([
      value, 7 - value,
      ...pairs[0], ...pairs[1],
    ]);
  }

  final GameTheme theme;
  final int value;
  final double rotationX;
  final double rotationY;
  final double rotationZ;
  final bool reduceEffects;

  /// Visible face indexes for a given orientation; useful for painter tests.
  static List<int> visibleFaceIndicesFor({
    required double rotationX,
    required double rotationY,
    required double rotationZ,
  }) {
    final raw = <Offset3>[
      const Offset3(-1, -1, -1), const Offset3(1, -1, -1),
      const Offset3(1, 1, -1), const Offset3(-1, 1, -1),
      const Offset3(-1, -1, 1), const Offset3(1, -1, 1),
      const Offset3(1, 1, 1), const Offset3(-1, 1, 1),
    ];
    final transformed = [
      for (final p in raw) _rotatePoint(p, rotationX, rotationY, rotationZ),
    ];
    final visible = <int>[];
    for (var i = 0; i < _faces.length; i++) {
      final face = _faces[i];
      final a = transformed[face[0]];
      final b = transformed[face[1]];
      final c = transformed[face[2]];
      final ab = b - a;
      final ac = c - a;
      final normalZ = ab.x * ac.y - ab.y * ac.x;
      if (normalZ > 1e-8) visible.add(i);
    }
    return List<int>.unmodifiable(visible);
  }

  static const List<List<int>> _faces = [
    [4, 5, 6, 7], // front
    [1, 0, 3, 2], // back
    [0, 1, 5, 4], // top
    [7, 6, 2, 3], // bottom
    [1, 2, 6, 5], // right
    [0, 4, 7, 3], // left
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final half = math.min(size.width, size.height) * 0.285;
    final camera = half * 4.8;
    final raw = <Offset3>[
      const Offset3(-1, -1, -1), const Offset3(1, -1, -1),
      const Offset3(1, 1, -1), const Offset3(-1, 1, -1),
      const Offset3(-1, -1, 1), const Offset3(1, -1, 1),
      const Offset3(1, 1, 1), const Offset3(-1, 1, 1),
    ];
    final transformed = [for (final p in raw) _rotate(p)];
    final projected = [
      for (final p in transformed)
        Offset(size.width / 2 + p.x * half * camera / (camera - p.z * half),
            size.height / 2 + p.y * half * camera / (camera - p.z * half)),
    ];

    final shadowCenter = Offset(size.width / 2, size.height * 0.84);
    canvas.drawOval(
      Rect.fromCenter(center: shadowCenter, width: half * 2.8, height: half * 0.58),
      Paint()
        ..color = Colors.black.withValues(alpha: reduceEffects ? 0.20 : 0.28)
        ..maskFilter = reduceEffects ? null : const MaskFilter.blur(BlurStyle.normal, 7),
    );

    final visible = <({int index, double depth})>[];
    for (var i = 0; i < _faces.length; i++) {
      final face = _faces[i];
      final a = transformed[face[0]];
      final b = transformed[face[1]];
      final c = transformed[face[2]];
      final ab = b - a;
      final ac = c - a;
      final normalZ = ab.x * ac.y - ab.y * ac.x;
      if (normalZ > 0) {
        visible.add((index: i, depth: face.map((v) => transformed[v].z).reduce((a, b) => a + b) / 4));
      }
    }
    visible.sort((a, b) => a.depth.compareTo(b.depth));

    final numbers = faceValuesFor(value);
    for (final item in visible) {
      final face = _faces[item.index];
      final pts = [for (final v in face) projected[v]];
      final path = Path()..moveTo(pts[0].dx, pts[0].dy);
      for (final p in pts.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      path.close();
      final brightness = (0.70 + (item.depth + 1) * 0.13).clamp(0.55, 1.0).toDouble();
      final base = Color.lerp(theme.tileA, Colors.white, 0.78)!;
      final lit = Color.lerp(base, Colors.white, (brightness - 0.7) * 0.8)!;
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color.lerp(lit, Colors.white, 0.10)!, lit,
              Color.lerp(lit, Colors.black, 0.22)!],
          ).createShader(path.getBounds()),
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.2, half * 0.055)
          ..strokeJoin = StrokeJoin.round
          ..color = theme.inlay.withValues(alpha: 0.95),
      );
      _paintPips(canvas, pts, numbers[item.index]);
    }
  }

  Offset3 _rotate(Offset3 p) {
    final cx = math.cos(rotationX), sx = math.sin(rotationX);
    final cy = math.cos(rotationY), sy = math.sin(rotationY);
    final cz = math.cos(rotationZ), sz = math.sin(rotationZ);
    final y1 = p.y * cx - p.z * sx;
    final z1 = p.y * sx + p.z * cx;
    final x2 = p.x * cy + z1 * sy;
    final z2 = -p.x * sy + z1 * cy;
    return Offset3(x2 * cz - y1 * sz, x2 * sz + y1 * cz, z2);
  }

  void _paintPips(Canvas canvas, List<Offset> q, int count) {
    Offset at(double u, double v) =>
        q[0] * ((1 - u) * (1 - v)) +
        q[1] * (u * (1 - v)) +
        q[2] * (u * v) +
        q[3] * ((1 - u) * v);
    const locations = [
      [0.25, 0.25], [0.75, 0.75], [0.25, 0.75],
      [0.75, 0.25], [0.50, 0.50], [0.50, 0.25], [0.50, 0.75],
    ];
    final indices = switch (count) {
      1 => [4],
      2 => [0, 1],
      3 => [0, 1, 4],
      4 => [0, 1, 2, 3],
      5 => [0, 1, 2, 3, 4],
      _ => [0, 1, 2, 3, 5, 6],
    };
    final bounds = Path()..addPolygon(q, true);
    final faceBounds = bounds.getBounds();
    final radius = math.max(2.2, math.min(faceBounds.width, faceBounds.height) * 0.095);
    for (final i in indices) {
      final p = at(locations[i][0], locations[i][1]);
      // A narrow light rim separates the dark pip from the face without
      // washing out its centre at small on-screen die sizes.
      canvas.drawCircle(p, radius + 0.55,
          Paint()..color = Colors.white.withValues(alpha: 0.95));
      canvas.drawCircle(p, radius, Paint()..color = pipColor);
    }
  }

  @override
  bool shouldRepaint(DiceThrowPainter old) =>
      old.theme.id != theme.id || old.value != value ||
      old.rotationX != rotationX || old.rotationY != rotationY ||
      old.rotationZ != rotationZ || old.reduceEffects != reduceEffects;
}

/// Small immutable 3D vector used by the cube projection.
class Offset3 {
  const Offset3(this.x, this.y, this.z);
  final double x;
  final double y;
  final double z;

  Offset3 operator -(Offset3 other) =>
      Offset3(x - other.x, y - other.y, z - other.z);
}
