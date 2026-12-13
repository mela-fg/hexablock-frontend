import 'package:hexablock_frontend/application/use_cases/start_game_use_case.dart';
import 'package:hexablock_frontend/domain/board/hex_board.dart';
import 'package:hexablock_frontend/domain/geometry/board_shape.dart';
import 'package:hexablock_frontend/domain/geometry/hex_coord.dart';
import 'package:hexablock_frontend/domain/geometry/hex_direction.dart';
import 'package:hexablock_frontend/domain/variants/hexa_merge/merge_tile.dart';
import 'package:hexablock_frontend/domain/variants/hexa_merge/slide_move.dart';

/// Object Mother encapsulating Hexa Merge tiles, lines, boards, and requests.
abstract final class HexaMergeMother {
  static HexCoord origin() => const HexCoord(0, 0);

  static HexCoord coord(int q, int r) => HexCoord(q, r);

  static MergeTile tile(int value) => MergeTile(value);

  static SlideMove slide(HexDirection direction) => SlideMove(direction);

  static List<MergeTile?> fourEqualTilesLine({int value = 2}) => <MergeTile?>[
        MergeTile(value),
        MergeTile(value),
        MergeTile(value),
        MergeTile(value),
        null,
      ];

  static HexBoard<MergeTile> boardWithTiles(
    Map<HexCoord, int> tiles, {
    int radius = 2,
  }) {
    final board = HexBoard<MergeTile>.empty(BoardShape.hexagon(radius));
    tiles.forEach((coord, value) {
      board.setContent(coord, MergeTile(value));
    });
    return board;
  }

  static HexBoard<MergeTile> deadlockedBoardAfterSingleWestMerge() {
    final board = HexBoard<MergeTile>.empty(BoardShape.hexagon(2));
    for (final coord in board.shape.coordinates) {
      if (coord.r == 0) continue;
      final tileValue = switch ((coord.q - coord.r) % 3) {
        0 => 2,
        1 => 4,
        _ => 8,
      };
      board.setContent(coord, MergeTile(tileValue));
    }
    board.setContent(const HexCoord(-2, 0), MergeTile(16));
    board.setContent(const HexCoord(-1, 0), MergeTile(16));
    board.setContent(const HexCoord(0, 0), MergeTile(64));
    board.setContent(const HexCoord(1, 0), MergeTile(128));
    board.setContent(const HexCoord(2, 0), MergeTile(256));
    return board;
  }

  static StartGameRequest startRequest({required int seed}) =>
      StartGameRequest(gameId: 'hexa-merge', seed: seed);
}
