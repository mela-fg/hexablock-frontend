import '../geometry/hex_coord.dart';
import '../geometry/hex_geometry.dart';
import 'hex_color.dart';
import 'piece_id.dart';

/// Immutable Composite/Prototype representation of a poly-hex piece.
final class PolyHexPiece {
  PolyHexPiece({
    required this.id,
    required Iterable<HexCoord> offsets,
    required this.color,
  }) : offsets = List<HexCoord>.unmodifiable(offsets) {
    if (this.offsets.isEmpty) {
      throw ArgumentError('A poly-hex piece must contain at least one cell.');
    }
  }

  final PieceId id;
  final List<HexCoord> offsets;
  final HexColor color;

  int get cellCount => offsets.length;

  /// Translates relative [offsets] to absolute board coordinates around [origin].
  List<HexCoord> occupiedCoords(HexCoord origin) => [
        for (final offset in offsets) origin + offset,
      ];

  /// Returns a cloned piece rotated by [clockwiseSteps] x 60 degrees (Prototype).
  PolyHexPiece rotate(int clockwiseSteps) => PolyHexPiece(
        id: id,
        offsets: [
          for (final offset in offsets)
            HexGeometry.rotate(offset, clockwiseSteps),
        ],
        color: color,
      );
}
