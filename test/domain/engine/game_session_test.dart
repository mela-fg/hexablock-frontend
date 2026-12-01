import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_frontend/domain/engine/game_session.dart';
import 'package:hexablock_frontend/domain/engine/game_status.dart';

void main() {
  group('GameSession<TState>', () {
    test('should_start_playing_when_session_is_created', () {
      // Arrange & Act
      final session = GameSession<int>.start(0);

      // Assert
      expect(session.state, 0);
      expect(session.status, GameStatus.playing);
      expect(session.canMove, isTrue);
    });

    test('should_update_state_when_session_is_playing', () {
      // Arrange
      final original = GameSession<int>.start(10);

      // Act
      final updated = original.updateState(20);

      // Assert
      expect(updated.state, 20);
      expect(original.state, 10);
    });

    test('should_support_different_types_when_session_is_generic', () {
      // Arrange & Act
      final session = GameSession<String>.start('level_1');

      // Assert
      expect(session.state, 'level_1');
    });

    test('should_pause_and_resume_when_session_is_playing', () {
      // Arrange
      final session = GameSession<int>.start(0);

      // Act
      final paused = session.pause();
      final resumed = paused.resume();

      // Assert
      expect(paused.status, GameStatus.paused);
      expect(paused.canMove, isFalse);
      expect(resumed.status, GameStatus.playing);
      expect(resumed.canMove, isTrue);
    });

    test('should_reject_state_change_when_session_is_paused', () {
      // Arrange
      final paused = GameSession<int>.start(0).pause();

      // Act & Assert
      expect(() => paused.updateState(1), throwsStateError);
    });

    test('should_finish_as_won_when_game_is_playing', () {
      // Arrange
      final session = GameSession<int>.start(100);

      // Act
      final finished = session.finish(GameStatus.won);

      // Assert
      expect(finished.status, GameStatus.won);
      expect(finished.status.isTerminal, isTrue);
      expect(finished.canMove, isFalse);
    });

    test('should_reject_updates_when_game_is_finished', () {
      // Arrange
      final finished =
          GameSession<int>.start(0).finish(GameStatus.lost);

      // Act & Assert
      expect(() => finished.updateState(1), throwsStateError);
      expect(() => finished.resume(), throwsStateError);
    });

    test('should_reject_invalid_outcome_when_finishing_game', () {
      // Arrange
      final session = GameSession<int>.start(0);

      // Act & Assert
      expect(
        () => session.finish(GameStatus.paused),
        throwsArgumentError,
      );
    });
  });
}
