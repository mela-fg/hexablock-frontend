import 'board_shape.dart';
import 'hex_axis.dart';
import 'hex_coord.dart';
import 'hex_direction.dart';

/// Reusable geometry: no game-variant rules and no Flutter imports.
abstract final class HexGeometry {
  static const Map<HexDirection, HexCoord> _offsets = {
    HexDirection.e: HexCoord(1, 0),
    HexDirection.se: HexCoord(0, 1),
    HexDirection.sw: HexCoord(-1, 1),
    HexDirection.w: HexCoord(-1, 0),
    HexDirection.nw: HexCoord(0, -1),
    HexDirection.ne: HexCoord(1, -1),
  };

  static HexCoord step(HexCoord origin, HexDirection direction) =>
      origin + _offsets[direction]!;

  static List<HexCoord> neighbors(HexCoord origin) => [
        for (final direction in HexDirection.values) step(origin, direction),
      ];

  static int distance(HexCoord a, HexCoord b) =>
      ((a.q - b.q).abs() + (a.r - b.r).abs() + (a.s - b.s).abs()) ~/ 2;

  /// Clockwise rotations of 60 degrees around origin.
  static HexCoord rotate(HexCoord coord, int clockwiseSteps) {
    var result = coord;
    final turns = clockwiseSteps % 6;
    for (var i = 0; i < turns; i++) {
      result = HexCoord(-result.r, result.q + result.r);
    }
    return result;
  }

  static List<HexCoord> axisLine(
    BoardShape shape,
    HexCoord anchor,
    HexAxis axis,
  ) {
    if (!shape.contains(anchor)) {
      throw ArgumentError.value(anchor, 'anchor', 'Not on board');
    }
    final line = shape.coordinates.where((coord) => switch (axis) {
          HexAxis.q => coord.q == anchor.q,
          HexAxis.r => coord.r == anchor.r,
          HexAxis.s => coord.s == anchor.s,
        }).toList();
    line.sort((a, b) {
      final byQ = a.q.compareTo(b.q);
      return byQ != 0 ? byQ : a.r.compareTo(b.r);
    });
    return line;
  }
}
