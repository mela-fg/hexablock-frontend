import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_frontend/domain/board/hex_board.dart';
import 'package:hexablock_frontend/domain/engine/game_session.dart';
import 'package:hexablock_frontend/domain/engine/game_snapshot.dart';
import 'package:hexablock_frontend/domain/geometry/board_shape.dart';
import 'package:hexablock_frontend/domain/geometry/hex_coord.dart';

void main() {
  group('GameSnapshot<TCell, TState>', () {
    test('should_isolate_board_state_when_original_board_mutates_after_snapshot', () {
      // Arrange
      final board = HexBoard<String>.empty(BoardShape.hexagon(2));
      const origin = HexCoord(0, 0);
      board.setContent(origin, 'amber');
      final session = GameSession<int>.start(10);

      // Act
      final snapshot = GameSnapshot<String, int>.capture(
        board: board,
        session: session,
      );
      board.setContent(origin, 'red');
      board.setContent(const HexCoord(1, 0), 'purple');

      // Assert
      expect(snapshot.board.getContent(origin), 'amber');
      expect(snapshot.board.getCell(const HexCoord(1, 0))!.isEmpty, isTrue);
    });

    test('should_preserve_session_and_timestamp_when_capturing_snapshot', () {
      // Arrange
      final board = HexBoard<int>.empty(BoardShape.hexagon(1));
      final session = GameSession<String>.start('level_1').pause();
      final capturedAt = DateTime.utc(2026, 12, 3, 10, 30);

      // Act
      final snapshot = GameSnapshot<int, String>.capture(
        board: board,
        session: session,
        timestamp: capturedAt,
      );

      // Assert
      expect(snapshot.session, same(session));
      expect(snapshot.timestamp, capturedAt);
    });
  });
}
