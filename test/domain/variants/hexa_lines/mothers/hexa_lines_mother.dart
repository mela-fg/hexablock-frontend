import 'package:hexablock_frontend/application/use_cases/start_game_use_case.dart';
import 'package:hexablock_frontend/domain/board/hex_board.dart';
import 'package:hexablock_frontend/domain/geometry/board_shape.dart';
import 'package:hexablock_frontend/domain/geometry/hex_axis.dart';
import 'package:hexablock_frontend/domain/geometry/hex_coord.dart';
import 'package:hexablock_frontend/domain/pieces/hex_color.dart';
import 'package:hexablock_frontend/domain/pieces/piece_id.dart';
import 'package:hexablock_frontend/domain/pieces/poly_hex_piece.dart';
import 'package:hexablock_frontend/domain/variants/hexa_lines/place_piece_move.dart';

/// Object Mother encapsulating Hexa Lines pieces, boards, and requests.
abstract final class HexaLinesMother {
  static HexCoord origin() => const HexCoord(0, 0);

  static HexCoord coord(int q, int r) => HexCoord(q, r);

  static PolyHexPiece singleCellPiece(
    String id, {
    HexColor color = HexColor.blue,
  }) {
    return PolyHexPiece(
      id: PieceId(id),
      offsets: const [HexCoord(0, 0)],
      color: color,
    );
  }

  static PolyHexPiece twoCellBarPiece(
    String id, {
    HexColor color = HexColor.red,
  }) {
    return PolyHexPiece(
      id: PieceId(id),
      offsets: const [HexCoord(0, 0), HexCoord(1, 0)],
      color: color,
    );
  }

  static PlacePieceMove placeMove(String pieceId, HexCoord target) =>
      PlacePieceMove(pieceId: PieceId(pieceId), target: target);

  static HexBoard<HexColor> emptyBoard({int radius = 4}) =>
      HexBoard<HexColor>.empty(BoardShape.hexagon(radius));

  static HexBoard<HexColor> boardWithThreeAxesReadyAroundOrigin({
    int radius = 2,
    HexColor fillColor = HexColor.green,
  }) {
    final board = HexBoard<HexColor>.empty(BoardShape.hexagon(radius));
    const center = HexCoord(0, 0);
    for (final axis in HexAxis.values) {
      for (final coord in board.getAxisLine(center, axis)) {
        if (coord != center) {
          board.setContent(coord, fillColor);
        }
      }
    }
    return board;
  }

  static HexBoard<HexColor> boardWithTwoAlmostCompleteRows() {
    final board = HexBoard<HexColor>.empty(BoardShape.hexagon(1));
    board.setContent(const HexCoord(0, -1), HexColor.blue);
    board.setContent(const HexCoord(-1, 1), HexColor.blue);
    return board;
  }

  static HexBoard<HexColor> nearlyFullBoardPreventingTwoCellFit() {
    final board = HexBoard<HexColor>.empty(BoardShape.hexagon(2));
    for (final coord in board.shape.coordinates) {
      board.setContent(coord, HexColor.purple);
    }
    const isolatedEmpty = [
      HexCoord(-2, 0),
      HexCoord(-2, 1),
      HexCoord(-1, 2),
      HexCoord(0, 0),
      HexCoord(0, -2),
      HexCoord(1, 1),
      HexCoord(2, -1),
      HexCoord(2, -2),
    ];
    for (final coord in isolatedEmpty) {
      board.setContent(coord, null);
    }
    return board;
  }

  static StartGameRequest startRequest({int? seed}) =>
      StartGameRequest(gameId: 'hexa-lines', seed: seed);
}
