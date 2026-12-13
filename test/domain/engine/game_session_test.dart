import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_frontend/domain/engine/game_status.dart';

import '../api/domain_core_api_tests.dart';

void main() {
  group('GameSession<TState>', () {
    test('should_start_playing_when_session_is_created', () {
      // Given
      final api = GameSessionApiTest<int>();
      api.given_initial_state(0);

      // When
      api.when_starting_session();

      // Then
      api.then_session_is_playing_with_state(0);
    });

    test('should_update_state_when_session_is_playing', () {
      // Given
      final api = GameSessionApiTest<int>();
      api.given_playing_session(10);

      // When
      api.when_updating_state(20);

      // Then
      api.then_updated_session_has_new_state_while_original_is_immutable(
        expectedUpdated: 20,
        expectedOriginal: 10,
      );
    });

    test('should_support_different_types_when_session_is_generic', () {
      // Given
      final api = GameSessionApiTest<String>();
      api.given_initial_state('level_1');

      // When
      api.when_starting_session();

      // Then
      api.then_session_is_playing_with_state('level_1');
    });

    test('should_pause_and_resume_when_session_is_playing', () {
      // Given
      final api = GameSessionApiTest<int>();
      api.given_playing_session(0);

      // When
      api.when_pausing_and_resuming();

      // Then
      api.then_paused_and_resumed_statuses_transition_cleanly();
    });

    test('should_reject_state_change_when_session_is_paused', () {
      // Given
      final api = GameSessionApiTest<int>();
      api.given_paused_session(0);

      // When
      api.when_updating_state(1);

      // Then
      api.then_state_error_is_thrown();
    });

    test('should_finish_as_won_when_game_is_playing', () {
      // Given
      final api = GameSessionApiTest<int>();
      api.given_playing_session(100);

      // When
      api.when_finishing_with(GameStatus.won);

      // Then
      api.then_finished_session_is_terminal(GameStatus.won);
    });

    test('should_reject_updates_when_game_is_finished', () {
      // Given
      final api = GameSessionApiTest<int>();
      api.given_finished_session(0, GameStatus.lost);

      // When
      api.when_updating_state(1);
      api.when_resuming_session();

      // Then
      api.then_state_error_is_thrown(expectedErrorCount: 2);
    });

    test('should_reject_invalid_outcome_when_finishing_game', () {
      // Given
      final api = GameSessionApiTest<int>();
      api.given_playing_session(0);

      // When
      api.when_finishing_with(GameStatus.paused);

      // Then
      api.then_argument_error_is_thrown();
    });
  });
}
