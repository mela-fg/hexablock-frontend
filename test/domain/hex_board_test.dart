import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_frontend/domain/board/hex_board.dart';
import 'package:hexablock_frontend/domain/geometry/board_shape.dart';
import 'package:hexablock_frontend/domain/geometry/hex_coord.dart';

void main() {
  group('HexBoard<TCell>', () {
    test('empty_board_has_no_content_in_any_cell', () {
      final board = HexBoard<int>.empty(BoardShape.hexagon(2));
      expect(board.cellCount, 19);
      expect(board.getCell(const HexCoord(0, 0))!.isEmpty, isTrue);
    });

    test('board_stores_and_clears_typed_cell_contents', () {
      final board = HexBoard<String>.empty(BoardShape.hexagon(2));
      const center = HexCoord(0, 0);
      board.setContent(center, 'red');
      expect(board.getContent(center), 'red');
      board.setContent(center, null);
      expect(board.getCell(center)!.isEmpty, isTrue);
    });

    test('off_board_writes_fail', () {
      final board = HexBoard<int>.empty(BoardShape.hexagon(2));
      expect(
        () => board.setContent(const HexCoord(8, 8), 4),
        throwsArgumentError,
      );
    });

    test('center_has_six_neighbors_and_corner_has_three', () {
      final board = HexBoard<int>.empty(BoardShape.hexagon(2));
      expect(board.getNeighbors(const HexCoord(0, 0)).length, 6);
      expect(board.getNeighbors(const HexCoord(2, 0)).length, 3);
    });
  });
}
