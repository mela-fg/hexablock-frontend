import '../../geometry/hex_coord.dart';

/// Curated catalog of 1-to-5 cell poly-hex templates for Hexa Lines.
abstract final class LinesPieceCatalog {
  static const List<List<HexCoord>> templates = [
    // 1-cell monomino
    [HexCoord(0, 0)],

    // 2-cell bars along the three hex axes
    [HexCoord(0, 0), HexCoord(1, 0)],
    [HexCoord(0, 0), HexCoord(0, 1)],
    [HexCoord(0, 0), HexCoord(1, -1)],

    // 3-cell lines, triangles, and bends
    [HexCoord(0, 0), HexCoord(1, 0), HexCoord(2, 0)],
    [HexCoord(0, 0), HexCoord(0, 1), HexCoord(0, 2)],
    [HexCoord(0, 0), HexCoord(1, 0), HexCoord(0, 1)],
    [HexCoord(0, 0), HexCoord(1, 0), HexCoord(1, -1)],
    [HexCoord(0, 0), HexCoord(1, 0), HexCoord(-1, 1)],

    // 4-cell lines, diamonds, and hooks
    [HexCoord(0, 0), HexCoord(1, 0), HexCoord(2, 0), HexCoord(3, 0)],
    [HexCoord(0, 0), HexCoord(1, 0), HexCoord(0, 1), HexCoord(1, 1)],
    [HexCoord(0, 0), HexCoord(1, 0), HexCoord(2, 0), HexCoord(2, -1)],
    [HexCoord(0, 0), HexCoord(1, 0), HexCoord(0, 1), HexCoord(-1, 1)],

    // 5-cell bars and arcs
    [HexCoord(0, 0), HexCoord(1, 0), HexCoord(2, 0), HexCoord(3, 0), HexCoord(4, 0)],
    [HexCoord(0, 0), HexCoord(1, 0), HexCoord(2, 0), HexCoord(2, 1), HexCoord(1, 2)],
    [HexCoord(0, 0), HexCoord(1, 0), HexCoord(0, 1), HexCoord(-1, 1), HexCoord(-1, 2)],
  ];
}
