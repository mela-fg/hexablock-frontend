import 'package:flutter_test/flutter_test.dart';

import '../api/domain_core_api_tests.dart';
import '../mothers/domain_core_mother.dart';

void main() {
  group('GameSnapshot<TCell, TState>', () {
    test('should_isolate_board_state_when_original_board_mutates_after_snapshot', () {
      // Given
      final api = GameSnapshotApiTest<String, int>();
      api.given_board_and_session(
        board: DomainCoreMother.emptyBoard<String>(radius: 2),
        session: DomainCoreMother.playingSession<int>(10),
        initialCells: {DomainCoreMother.origin(): 'amber'},
      );

      // When
      api.when_capturing_snapshot_and_mutating_source_board({
        DomainCoreMother.origin(): 'red',
        DomainCoreMother.coord(1, 0): 'purple',
      });

      // Then
      api.then_snapshot_board_remains_isolated(
        retainedCoord: DomainCoreMother.origin(),
        expectedRetainedValue: 'amber',
        untouchedCoord: DomainCoreMother.coord(1, 0),
      );
    });

    test('should_preserve_session_and_timestamp_when_capturing_snapshot', () {
      // Given
      final api = GameSnapshotApiTest<int, String>();
      api.given_board_and_session(
        board: DomainCoreMother.emptyBoard<int>(radius: 1),
        session: DomainCoreMother.playingSession<String>('level_1').pause(),
        timestamp: DomainCoreMother.fixedUtcTimestamp(),
      );

      // When
      api.when_capturing_snapshot();

      // Then
      api.then_snapshot_preserves_session_and_timestamp(
        DomainCoreMother.fixedUtcTimestamp(),
      );
    });
  });
}
