import 'package:flutter_test/flutter_test.dart';

import 'api/use_case_api_tests.dart';
import 'mothers/use_case_mother.dart';

void main() {
  group('Application Use Cases & TracingUseCaseDecorator', () {
    test('should_wire_engine_and_history_when_starting_game', () async {
      // Given
      final api = GameFlowUseCasesApiTest();
      api.given_fake_variant_factory();

      // When
      await api.when_starting_game(UseCaseMother.fakeGameRequest(seed: 7));

      // Then
      api.then_engine_and_history_are_initialized(
        expectedInitialState: 0,
        expectedCellCount: 7,
      );
    });

    test('should_undo_and_redo_move_when_apply_move_runs_through_history', () async {
      // Given
      final api = GameFlowUseCasesApiTest();
      await api.given_started_fake_game();

      // When
      await api.when_applying_undoing_and_redoing_move(
        UseCaseMother.originMove(),
      );

      // Then
      api.then_move_undo_and_redo_are_consistent(
        targetCoord: UseCaseMother.originMove(),
        expectedStateAfterUndo: 0,
        expectedStateAfterRedo: 5,
        expectedContent: 'tile',
      );
    });

    test('should_log_execution_and_timing_when_decorated_with_tracing_aop', () async {
      // Given
      final api = TracingUseCaseDecoratorApiTest();
      api.given_tracing_decorated_save_progress_use_case();

      // When
      await api.when_executing_save_progress(
        UseCaseMother.progress(gameId: 'hexa-lines', bestScore: 250),
      );

      // Then
      api.then_progress_is_saved_and_traced(
        gameId: 'hexa-lines',
        expectedBestScore: 250,
        expectedInfoCount: 2,
      );
    });

    test('should_log_error_and_rethrow_when_decorated_use_case_fails', () async {
      // Given
      final api = TracingUseCaseDecoratorApiTest();
      api.given_tracing_decorated_failing_use_case();

      // When
      await api.when_executing_failing_use_case();

      // Then
      api.then_error_is_logged_and_state_error_rethrown();
    });
  });
}
