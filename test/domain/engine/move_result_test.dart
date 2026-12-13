import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_frontend/domain/events/game_event_type.dart';

import '../api/domain_core_api_tests.dart';
import '../mothers/domain_core_mother.dart';

void main() {
  group('MoveResult & RuleResolution', () {
    test('should_create_accepted_result_when_move_succeeds', () {
      // Given
      final api = MoveResultApiTest();
      api.given_session_and_events(
        state: 15,
        events: [DomainCoreMother.lineClearedEvent(lines: 2)],
      );

      // When
      api.when_creating_accepted_move_result();

      // Then
      api.then_accepted_result_matches(
        expectedState: 15,
        expectedEventType: GameEventType.lineCleared,
      );
    });

    test('should_create_rejected_result_with_reason_when_move_fails', () {
      // Given
      final api = MoveResultApiTest();
      api.given_session_and_events(state: 10);

      // When
      api.when_creating_rejected_move_result('Target cell is already occupied.');

      // Then
      api.then_rejected_result_matches(
        expectedState: 10,
        expectedReason: 'Target cell is already occupied.',
      );
    });

    test('should_expose_unmodifiable_events_when_creating_rule_resolution', () {
      // Given
      final api = MoveResultApiTest();
      api.given_resolution_events([DomainCoreMother.tileMergedEvent()]);

      // When
      api.when_creating_rule_resolution_and_attempting_event_mutation(
        nextState: 64,
        clearedCount: 1,
        illegalAppendedEvent: DomainCoreMother.gameOverEvent(),
      );

      // Then
      api.then_rule_resolution_is_unmodifiable(
        expectedNextState: 64,
        expectedClearedCount: 1,
        expectedEventCount: 1,
      );
    });
  });
}
