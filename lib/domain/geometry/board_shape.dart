import 'hex_coord.dart';

/// Positions belonging to the board, independently of the cell contents.
final class BoardShape {
  BoardShape(Iterable<HexCoord> coordinates)
      : coordinates = Set<HexCoord>.unmodifiable(coordinates);

  factory BoardShape.hexagon(int radius) {
    if (radius < 0) {
      throw ArgumentError.value(radius, 'radius', 'Cannot be negative');
    }

    final coordinates = <HexCoord>{};
    for (var q = -radius; q <= radius; q++) {
      for (var r = -radius; r <= radius; r++) {
        final coord = HexCoord(q, r);
        if (coord.s.abs() <= radius) coordinates.add(coord);
      }
    }
    return BoardShape(coordinates);
  }

  final Set<HexCoord> coordinates;

  bool contains(HexCoord coord) => coordinates.contains(coord);
  int get size => coordinates.length;
}
