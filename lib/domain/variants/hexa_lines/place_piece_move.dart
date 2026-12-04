import '../../pieces/piece_id.dart';
import '../../geometry/hex_coord.dart';

/// Move payload for placing a tray piece at an origin coordinate in Hexa Lines.
final class PlacePieceMove {
  const PlacePieceMove({
    required this.pieceId,
    required this.target,
  });

  final PieceId pieceId;
  final HexCoord target;
}
