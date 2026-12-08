import 'dart:math' as math;
import 'dart:ui';

import '../../domain/geometry/board_shape.dart';
import '../../domain/geometry/hex_coord.dart';
import '../../domain/geometry/hex_direction.dart';

/// Pointy-top axial-to-pixel projection, scaling, hit-testing, and swipe mapping.
abstract final class HexLayoutMath {
  static final double _sqrt3 = math.sqrt(3);

  /// Unit pixel center for pointy-top axial coordinate [coord] with radius 1.
  static Offset unitCenter(HexCoord coord) {
    final x = _sqrt3 * (coord.q + coord.r / 2.0);
    final y = 1.5 * coord.r;
    return Offset(x, y);
  }

  /// Computes the largest hex radius that fits [shape] comfortably in [canvasSize].
  static double fitHexSize(
    BoardShape shape,
    Size canvasSize, {
    double padding = 12,
  }) {
    if (shape.coordinates.isEmpty ||
        canvasSize.width <= padding * 2 ||
        canvasSize.height <= padding * 2) {
      return 16;
    }

    var minX = double.infinity;
    var maxX = double.negativeInfinity;
    var minY = double.infinity;
    var maxY = double.negativeInfinity;

    for (final coord in shape.coordinates) {
      final c = unitCenter(coord);
      minX = math.min(minX, c.dx - _sqrt3 / 2);
      maxX = math.max(maxX, c.dx + _sqrt3 / 2);
      minY = math.min(minY, c.dy - 1.0);
      maxY = math.max(maxY, c.dy + 1.0);
    }

    final spanX = (maxX - minX).clamp(1.0, double.infinity);
    final spanY = (maxY - minY).clamp(1.0, double.infinity);
    final availW = canvasSize.width - padding * 2;
    final availH = canvasSize.height - padding * 2;

    return math.min(availW / spanX, availH / spanY);
  }

  /// Computes the canvas offset corresponding to axial origin `(0, 0)`.
  static Offset boardOrigin(BoardShape shape, Size canvasSize, double hexSize) {
    if (shape.coordinates.isEmpty) {
      return Offset(canvasSize.width / 2, canvasSize.height / 2);
    }

    var minX = double.infinity;
    var maxX = double.negativeInfinity;
    var minY = double.infinity;
    var maxY = double.negativeInfinity;

    for (final coord in shape.coordinates) {
      final c = unitCenter(coord) * hexSize;
      minX = math.min(minX, c.dx - (_sqrt3 / 2) * hexSize);
      maxX = math.max(maxX, c.dx + (_sqrt3 / 2) * hexSize);
      minY = math.min(minY, c.dy - hexSize);
      maxY = math.max(maxY, c.dy + hexSize);
    }

    final centerX = (minX + maxX) / 2;
    final centerY = (minY + maxY) / 2;
    return Offset(
      canvasSize.width / 2 - centerX,
      canvasSize.height / 2 - centerY,
    );
  }

  /// Converts a pointy-top axial coordinate into canvas pixels.
  static Offset axialToPixel(HexCoord coord, double hexSize, Offset origin) {
    return origin + unitCenter(coord) * hexSize;
  }

  /// Computes the visual unit-space bounding-box center for [offsets].
  static Offset pieceUnitCenter(Iterable<HexCoord> offsets) {
    var hasAny = false;
    var minX = double.infinity;
    var maxX = double.negativeInfinity;
    var minY = double.infinity;
    var maxY = double.negativeInfinity;

    for (final coord in offsets) {
      hasAny = true;
      final c = unitCenter(coord);
      minX = math.min(minX, c.dx - _sqrt3 / 2);
      maxX = math.max(maxX, c.dx + _sqrt3 / 2);
      minY = math.min(minY, c.dy - 1.0);
      maxY = math.max(maxY, c.dy + 1.0);
    }
    if (!hasAny) {
      return Offset.zero;
    }
    return Offset((minX + maxX) / 2, (minY + maxY) / 2);
  }

  /// Inverse pointy-top projection from canvas [point] to the nearest [HexCoord].
  static HexCoord pixelToAxial(Offset point, double hexSize, Offset origin) {
    if (hexSize <= 0) {
      return const HexCoord(0, 0);
    }
    final dx = (point.dx - origin.dx) / hexSize;
    final dy = (point.dy - origin.dy) / hexSize;
    final qFloat = (_sqrt3 / 3.0) * dx - (1.0 / 3.0) * dy;
    final rFloat = (2.0 / 3.0) * dy;
    final sFloat = -qFloat - rFloat;

    var rq = qFloat.round();
    var rr = rFloat.round();
    final rs = sFloat.round();

    final qDiff = (rq - qFloat).abs();
    final rDiff = (rr - rFloat).abs();
    final sDiff = (rs - sFloat).abs();

    if (qDiff > rDiff && qDiff > sDiff) {
      rq = -rr - rs;
    } else if (rDiff > sDiff) {
      rr = -rq - rs;
    }
    return HexCoord(rq, rr);
  }

  /// Snaps a dragged polyhex's visual center to its origin coordinate on [boardShape].
  static HexCoord? snapPieceOrigin(
    BoardShape boardShape,
    Size canvasSize,
    Offset pieceVisualCenterLocal,
    Iterable<HexCoord> pieceOffsets,
  ) {
    final offsets = pieceOffsets.toList(growable: false);
    if (offsets.isEmpty || boardShape.coordinates.isEmpty) {
      return null;
    }
    final hexSize = fitHexSize(boardShape, canvasSize);
    final origin = boardOrigin(boardShape, canvasSize, hexSize);
    final anchorPoint =
        pieceVisualCenterLocal - pieceUnitCenter(offsets) * hexSize;
    final candidate = pixelToAxial(anchorPoint, hexSize, origin);

    for (final offset in offsets) {
      if (boardShape.contains(candidate + offset)) {
        return candidate;
      }
    }
    return null;
  }

  /// Returns the nearest coordinate in [shape] at [point], or `null` if outside.
  static HexCoord? hitTest(
    BoardShape shape,
    Size canvasSize,
    Offset point,
  ) {
    final hexSize = fitHexSize(shape, canvasSize);
    final origin = boardOrigin(shape, canvasSize, hexSize);
    final maxDistSq = (hexSize * 0.98) * (hexSize * 0.98);

    HexCoord? best;
    var bestDistSq = maxDistSq;
    for (final coord in shape.coordinates) {
      final center = axialToPixel(coord, hexSize, origin);
      final dx = point.dx - center.dx;
      final dy = point.dy - center.dy;
      final distSq = dx * dx + dy * dy;
      if (distSq <= bestDistSq) {
        bestDistSq = distSq;
        best = coord;
      }
    }
    return best;
  }

  /// Maps a 2D swipe vector to one of the 6 pointy-top [HexDirection] axes.
  static HexDirection? deltaToDirection(
    Offset delta, {
    double minDistance = 16,
  }) {
    if (delta.distance < minDistance) {
      return null;
    }
    final degrees = math.atan2(delta.dy, delta.dx) * 180 / math.pi;
    if (degrees >= -30 && degrees < 30) {
      return HexDirection.e;
    }
    if (degrees >= 30 && degrees < 90) {
      return HexDirection.se;
    }
    if (degrees >= 90 && degrees < 150) {
      return HexDirection.sw;
    }
    if (degrees >= -150 && degrees < -90) {
      return HexDirection.nw;
    }
    if (degrees >= -90 && degrees < -30) {
      return HexDirection.ne;
    }
    return HexDirection.w;
  }

  /// Builds a pointy-top hexagon [Path] centered at [center].
  static Path hexPath(Offset center, double radius) {
    final path = Path();
    for (var i = 0; i < 6; i++) {
      final angleRad = (60 * i - 30) * math.pi / 180;
      final vx = center.dx + radius * math.cos(angleRad);
      final vy = center.dy + radius * math.sin(angleRad);
      if (i == 0) {
        path.moveTo(vx, vy);
      } else {
        path.lineTo(vx, vy);
      }
    }
    path.close();
    return path;
  }
}
