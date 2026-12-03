import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_frontend/domain/board/hex_board.dart';
import 'package:hexablock_frontend/domain/geometry/board_shape.dart';
import 'package:hexablock_frontend/domain/geometry/hex_coord.dart';

void main() {
  group('HexBoard<TCell>', () {
    test('should_have_empty_cells_when_board_is_created_empty', () {
      // Arrange & Act
      final board = HexBoard<int>.empty(BoardShape.hexagon(2));

      // Assert
      expect(board.cellCount, 19);
      expect(board.getCell(const HexCoord(0, 0))!.isEmpty, isTrue);
    });

    test('should_store_and_clear_typed_content_when_cell_is_on_board', () {
      // Arrange
      final board = HexBoard<String>.empty(BoardShape.hexagon(2));
      const center = HexCoord(0, 0);

      // Act
      board.setContent(center, 'red');
      final storedContent = board.getContent(center);
      board.setContent(center, null);

      // Assert
      expect(storedContent, 'red');
      expect(board.getCell(center)!.isEmpty, isTrue);
    });

    test('should_throw_argument_error_when_writing_content_off_board', () {
      // Arrange
      final board = HexBoard<int>.empty(BoardShape.hexagon(2));

      // Act & Assert
      expect(() => board.setContent(const HexCoord(8, 8), 4), throwsArgumentError);
    });

    test('should_return_valid_neighbors_when_querying_center_and_corner_cells', () {
      // Arrange
      final board = HexBoard<int>.empty(BoardShape.hexagon(2));

      // Act
      final centerNeighbors = board.getNeighbors(const HexCoord(0, 0));
      final cornerNeighbors = board.getNeighbors(const HexCoord(2, 0));

      // Assert
      expect(centerNeighbors.length, 6);
      expect(cornerNeighbors.length, 3);
    });

    test('should_create_independent_copy_when_cloning_board', () {
      // Arrange
      final original = HexBoard<String>.empty(BoardShape.hexagon(2));
      const center = HexCoord(0, 0);
      original.setContent(center, 'blue');

      // Act
      final cloned = original.clone();
      original.setContent(center, 'red');
      cloned.setContent(const HexCoord(1, 0), 'green');

      // Assert
      expect(original.getContent(center), 'red');
      expect(cloned.getContent(center), 'blue');
      expect(original.getCell(const HexCoord(1, 0))!.isEmpty, isTrue);
      expect(cloned.getContent(const HexCoord(1, 0)), 'green');
    });

    test('should_preserve_shape_and_contents_when_cloning_board', () {
      // Arrange
      final shape = BoardShape.hexagon(2);
      final original = HexBoard<int>.empty(shape);
      original.setContent(const HexCoord(0, 0), 16);
      original.setContent(const HexCoord(-1, 1), 32);

      // Act
      final cloned = original.clone();

      // Assert
      expect(cloned.shape, same(original.shape));
      expect(cloned.cellCount, original.cellCount);
      expect(cloned.getContent(const HexCoord(0, 0)), 16);
      expect(cloned.getContent(const HexCoord(-1, 1)), 32);
    });
  });
}
