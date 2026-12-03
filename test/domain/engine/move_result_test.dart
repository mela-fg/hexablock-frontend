import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_frontend/domain/engine/game_session.dart';
import 'package:hexablock_frontend/domain/engine/move_result.dart';
import 'package:hexablock_frontend/domain/engine/rule_resolution.dart';
import 'package:hexablock_frontend/domain/events/game_event.dart';
import 'package:hexablock_frontend/domain/events/game_event_type.dart';

void main() {
  group('MoveResult & RuleResolution', () {
    test('should_create_accepted_result_when_move_succeeds', () {
      // Arrange
      final session = GameSession<int>.start(15);
      final event = GameEvent(
        type: GameEventType.lineCleared,
        details: {'lines': 2},
      );

      // Act
      final result = MoveResult<int>.accepted(
        session: session,
        events: [event],
      );

      // Assert
      expect(result.accepted, isTrue);
      expect(result.session.state, 15);
      expect(result.events, hasLength(1));
      expect(result.events.first.type, GameEventType.lineCleared);
      expect(result.errorMessage, isNull);
    });

    test('should_create_rejected_result_with_reason_when_move_fails', () {
      // Arrange
      final session = GameSession<int>.start(10);

      // Act
      final result = MoveResult<int>.rejected(
        session: session,
        errorMessage: 'Target cell is already occupied.',
      );

      // Assert
      expect(result.accepted, isFalse);
      expect(result.session.state, 10);
      expect(result.events, isEmpty);
      expect(result.errorMessage, 'Target cell is already occupied.');
    });

    test('should_expose_unmodifiable_events_when_creating_rule_resolution', () {
      // Arrange
      final event = GameEvent(type: GameEventType.tileMerged);

      // Act
      final resolution = RuleResolution<int>(
        nextState: 64,
        events: [event],
        clearedCount: 1,
      );

      // Assert
      expect(resolution.nextState, 64);
      expect(resolution.clearedCount, 1);
      expect(resolution.events, hasLength(1));
      expect(
        () => resolution.events.add(GameEvent(type: GameEventType.gameOver)),
        throwsUnsupportedError,
      );
    });
  });
}
