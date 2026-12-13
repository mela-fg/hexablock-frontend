import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_frontend/domain/geometry/hex_direction.dart';

import 'api/hexa_merge_api_tests.dart';
import 'mothers/hexa_merge_mother.dart';

void main() {
  group('Hexa Merge', () {
    test('should_merge_equal_tiles_and_reject_unequal_tiles_when_using_merge_tile', () {
      // Given
      final api = HexaMergeApiTest();
      api.given_merge_tiles(
        firstEqual: HexaMergeMother.tile(4),
        secondEqual: HexaMergeMother.tile(4),
        different: HexaMergeMother.tile(8),
      );

      // When
      api.when_merging_equal_and_attempting_unequal_merge();

      // Then
      api.then_equal_tiles_merge_and_unequal_throw_argument_error(
        HexaMergeMother.tile(8),
      );
    });

    test('should_merge_each_tile_at_most_once_per_slide_when_line_has_four_equal_tiles', () {
      // Given
      final api = HexaMergeApiTest();
      api.given_tile_line(HexaMergeMother.fourEqualTilesLine(value: 2));

      // When
      api.when_sliding_and_merging_line();

      // Then
      api.then_line_merges_each_pair_at_most_once(
        expectedLine: [
          HexaMergeMother.tile(4),
          HexaMergeMother.tile(4),
          null,
          null,
          null,
        ],
        expectedMergedTiles: [
          HexaMergeMother.tile(4),
          HexaMergeMother.tile(4),
        ],
      );
    });

    test('should_slide_and_merge_tiles_along_all_six_directions_when_move_is_valid', () {
      // Given
      final api = HexaMergeApiTest();
      api.given_center_tile_for_six_direction_probe();

      // When
      api.when_sliding_from_center_along_all_six_directions();

      // Then
      api.then_all_six_directional_slides_are_accepted();
    });

    test('should_reject_slide_without_spawning_when_board_would_not_change', () {
      // Given
      final api = HexaMergeApiTest();
      api.given_merge_engine(
        board: HexaMergeMother.boardWithTiles({
          HexaMergeMother.coord(2, 0): 2,
        }),
        spawnSequence: const [4],
        seed: 1,
      );

      // When
      api.when_sliding(HexDirection.e);

      // Then
      api.then_slide_is_rejected_without_spawning(
        retainedCoord: HexaMergeMother.coord(2, 0),
        expectedTile: HexaMergeMother.tile(2),
        expectedNonEmptyCount: 1,
      );
    });

    test('should_spawn_tile_and_score_merge_values_when_slide_succeeds', () {
      // Given
      final api = HexaMergeApiTest();
      api.given_merge_engine(
        board: HexaMergeMother.boardWithTiles({
          HexaMergeMother.coord(-1, 0): 4,
          HexaMergeMother.coord(1, 0): 4,
        }),
        spawnSequence: const [2],
        seed: 5,
      );

      // When
      api.when_sliding(HexDirection.e);

      // Then
      api.then_tiles_merge_score_and_spawn_new_tile(
        mergedCoord: HexaMergeMother.coord(2, 0),
        expectedMergedTile: HexaMergeMother.tile(8),
        expectedScore: 8,
        expectedNonEmptyCount: 2,
      );
    });

    test('should_finish_as_won_when_merge_reaches_target_value', () {
      // Given
      final api = HexaMergeApiTest();
      api.given_merge_engine(
        board: HexaMergeMother.boardWithTiles({
          HexaMergeMother.coord(-1, 0): 1024,
          HexaMergeMother.origin(): 1024,
        }),
        spawnSequence: const [2],
        seed: 3,
      );

      // When
      api.when_sliding(HexDirection.w);

      // Then
      api.then_game_finishes_as_won_at(
        targetCoord: HexaMergeMother.coord(-2, 0),
        expectedTargetTile: HexaMergeMother.tile(2048),
      );
    });

    test('should_finish_as_lost_when_board_is_full_and_no_adjacent_tiles_can_merge', () {
      // Given
      final api = HexaMergeApiTest();
      api.given_merge_engine(
        board: HexaMergeMother.deadlockedBoardAfterSingleWestMerge(),
        spawnSequence: const [512],
        seed: 1,
      );

      // When
      api.when_sliding(HexDirection.w);

      // Then
      api.then_game_finishes_as_lost();
    });

    test('should_produce_identical_boards_and_spawns_when_using_same_seed', () async {
      // Given
      final api = HexaMergeApiTest();
      api.given_merge_factory_with_seed(777);

      // When
      await api.when_starting_two_seeded_sessions_and_sliding_same_direction(777);

      // Then
      api.then_both_seeded_boards_are_identical();
    });

    test('should_allow_exactly_one_undo_step_when_playing_hexa_merge', () async {
      // Given
      final api = HexaMergeApiTest();
      await api.given_started_merge_session_with_two_applied_moves(seed: 42);

      // When
      await api.when_undoing_once();

      // Then
      api.then_single_undo_exhausts_history_under_single_step_policy();
    });
  });
}
