import 'package:flutter_test/flutter_test.dart';

import '../api/domain_core_api_tests.dart';
import '../mothers/domain_core_mother.dart';

void main() {
  group('CommandHistory & IUndoPolicy', () {
    test('should_disallow_undo_when_using_no_undo_policy', () {
      // Given
      final api = CommandHistoryApiTest();
      api.given_engine_and_history(DomainCoreMother.noUndoPolicy());

      // When
      api.when_executing_move(DomainCoreMother.origin());
      api.when_attempting_undo();

      // Then
      api.then_undo_is_disallowed_and_throws_state_error();
    });

    test('should_keep_only_latest_move_when_using_single_step_undo_policy', () {
      // Given
      final api = CommandHistoryApiTest();
      api.given_engine_and_history(
        DomainCoreMother.singleStepUndoPolicy(),
        initialMoves: [
          DomainCoreMother.origin(),
          DomainCoreMother.coord(1, 0),
        ],
      );

      // When
      api.when_undoing_move();

      // Then
      api.then_only_latest_move_was_undone(
        retainedCoord: DomainCoreMother.origin(),
        expectedRetainedValue: 1,
        clearedCoord: DomainCoreMother.coord(1, 0),
        expectedSessionState: 1,
      );
    });

    test('should_undo_redo_and_clear_redo_on_new_move_when_unlimited', () {
      // Given
      final api = CommandHistoryApiTest();
      api.given_engine_and_history(
        DomainCoreMother.unlimitedUndoPolicy(),
        initialMoves: [
          DomainCoreMother.origin(),
          DomainCoreMother.coord(1, 0),
        ],
      );

      // When
      api.when_undoing_redoing_and_branching_with_new_move(
        DomainCoreMother.coord(0, 1),
      );

      // Then
      api.then_undo_redo_and_branch_clear_redo_stack(
        expectedAfterUndoState: 1,
        expectedAfterRedoState: 2,
        branchCoord: DomainCoreMother.coord(0, 1),
        expectedBranchValue: 2,
      );
    });

    test('should_ignore_rejected_move_when_recording_history', () {
      // Given
      final api = CommandHistoryApiTest();
      api.given_engine_and_history(
        DomainCoreMother.unlimitedUndoPolicy(),
        initialMoves: [DomainCoreMother.origin()],
      );

      // When
      api.when_executing_move(DomainCoreMother.origin());

      // Then
      api.then_rejected_move_is_not_recorded(expectedUndoDepth: 1);
    });
  });
}
