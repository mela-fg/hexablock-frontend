import 'package:flutter_test/flutter_test.dart';

import 'api/domain_core_api_tests.dart';
import 'mothers/domain_core_mother.dart';

void main() {
  group('HexBoard<TCell>', () {
    test('should_have_empty_cells_when_board_is_created_empty', () {
      // Given
      final api = HexBoardApiTest<int>();
      api.given_hexagon_shape(2);

      // When
      api.when_creating_empty_board();

      // Then
      api.then_board_is_empty_with_cell_count(19, DomainCoreMother.origin());
    });

    test('should_store_and_clear_typed_content_when_cell_is_on_board', () {
      // Given
      final api = HexBoardApiTest<String>();
      api.given_empty_board(radius: 2);

      // When
      api.when_storing_reading_and_clearing_cell(
        DomainCoreMother.origin(),
        'red',
      );

      // Then
      api.then_content_was_stored_then_cleared(
        DomainCoreMother.origin(),
        'red',
      );
    });

    test('should_throw_argument_error_when_writing_content_off_board', () {
      // Given
      final api = HexBoardApiTest<int>();
      api.given_empty_board(radius: 2);

      // When
      api.when_writing_content_at(DomainCoreMother.coord(8, 8), 4);

      // Then
      api.then_argument_error_is_thrown();
    });

    test('should_return_valid_neighbors_when_querying_center_and_corner_cells', () {
      // Given
      final api = HexBoardApiTest<int>();
      api.given_empty_board(radius: 2);

      // When
      api.when_querying_center_and_corner_neighbors(
        center: DomainCoreMother.origin(),
        corner: DomainCoreMother.coord(2, 0),
      );

      // Then
      api.then_neighbor_counts_are(
        expectedCenterCount: 6,
        expectedCornerCount: 3,
      );
    });

    test('should_create_independent_copy_when_cloning_board', () {
      // Given
      final api = HexBoardApiTest<String>();
      api.given_board_with_cells({DomainCoreMother.origin(): 'blue'});

      // When
      api.when_cloning_and_mutating_both(
        sharedCoord: DomainCoreMother.origin(),
        nextOriginalValue: 'red',
        cloneOnlyCoord: DomainCoreMother.coord(1, 0),
        cloneOnlyValue: 'green',
      );

      // Then
      api.then_original_and_clone_remain_isolated(
        sharedCoord: DomainCoreMother.origin(),
        expectedOriginalValue: 'red',
        expectedCloneValue: 'blue',
        cloneOnlyCoord: DomainCoreMother.coord(1, 0),
        expectedCloneOnlyValue: 'green',
      );
    });

    test('should_preserve_shape_and_contents_when_cloning_board', () {
      // Given
      final api = HexBoardApiTest<int>();
      api.given_board_with_cells({
        DomainCoreMother.origin(): 16,
        DomainCoreMother.coord(-1, 1): 32,
      });

      // When
      api.when_cloning_board();

      // Then
      api.then_clone_preserves_shape_and_contents({
        DomainCoreMother.origin(): 16,
        DomainCoreMother.coord(-1, 1): 32,
      });
    });
  });
}
