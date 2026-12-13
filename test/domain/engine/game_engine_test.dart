import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_frontend/domain/events/game_event_type.dart';

import '../api/domain_core_api_tests.dart';
import '../mothers/domain_core_mother.dart';

void main() {
  group('GameEngine<TCell, TMove, TState> with fake cell', () {
    test('should_apply_score_and_publish_events_when_move_is_valid', () {
      // Given
      final api = GameEngineApiTest();
      api.given_fake_cell_engine();

      // When
      api.when_processing_move(
        DomainCoreMother.fakeMove(target: DomainCoreMother.origin(), tag: 'X'),
      );

      // Then
      api.then_move_is_accepted_scored_and_events_published(
        target: DomainCoreMother.origin(),
        expectedTag: 'X',
        expectedMoves: 1,
        expectedScore: 10,
        expectedEvents: const [GameEventType.lineCleared],
      );
    });

    test('should_reject_move_without_mutating_board_when_cell_is_occupied', () {
      // Given
      final api = GameEngineApiTest();
      api.given_fake_cell_engine(
        preAppliedMoves: [
          DomainCoreMother.fakeMove(
            target: DomainCoreMother.origin(),
            tag: 'first',
          ),
        ],
      );

      // When
      api.when_processing_move(
        DomainCoreMother.fakeMove(
          target: DomainCoreMother.origin(),
          tag: 'second',
        ),
      );

      // Then
      api.then_move_is_rejected_preserving_existing_cell(
        target: DomainCoreMother.origin(),
        expectedRetainedTag: 'first',
        expectedMoves: 1,
        expectedEvents: const [GameEventType.moveRejected],
      );
    });

    test('should_reject_move_when_session_is_paused', () {
      // Given
      final api = GameEngineApiTest();
      api.given_fake_cell_engine(paused: true);

      // When
      api.when_processing_move(
        DomainCoreMother.fakeMove(target: DomainCoreMother.origin(), tag: 'X'),
      );

      // Then
      api.then_paused_move_is_rejected_and_cell_stays_empty(
        DomainCoreMother.origin(),
      );
    });

    test('should_rollback_board_atomically_when_rules_throw_mid_turn', () {
      // Given
      final api = GameEngineApiTest();
      api.given_fake_cell_engine(throwOnResolve: true);

      // When
      api.when_processing_move(
        DomainCoreMother.fakeMove(
          target: DomainCoreMother.origin(),
          tag: 'boom',
        ),
      );

      // Then
      api.then_mid_turn_failure_rolls_back_atomically(
        DomainCoreMother.origin(),
      );
    });

    test('should_finish_session_and_emit_terminal_event_when_game_is_won', () {
      // Given
      final api = GameEngineApiTest();
      api.given_fake_cell_engine(winAfterMoves: 1);

      // When
      api.when_processing_move(
        DomainCoreMother.fakeMove(
          target: DomainCoreMother.origin(),
          tag: 'win',
        ),
      );

      // Then
      api.then_session_finishes_as_won_with_events(
        const [GameEventType.lineCleared, GameEventType.levelCompleted],
      );
    });

    test('should_produce_identical_sequence_when_seeded_random_uses_same_seed', () {
      // Given
      final api = GameEngineApiTest();
      api.given_two_seeded_random_generators(42);

      // When
      api.when_generating_random_sequences(count: 5, max: 100);

      // Then
      api.then_generated_sequences_are_identical();
    });
  });
}
