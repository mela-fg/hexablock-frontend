import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_frontend/domain/engine/game_status.dart';
import 'package:hexablock_frontend/domain/pieces/hex_color.dart';
import 'package:hexablock_frontend/domain/variants/hexa_sort/sort_level_catalog.dart';

import 'api/hexa_sort_api_tests.dart';
import 'mothers/hexa_sort_mother.dart';

void main() {
  group('Hexa Sort (FR-024..FR-029, FR-040, NFR-005, NFR-008)', () {
    test('should_compute_top_group_and_immutable_push_pop_when_inspecting_color_stack', () {
      // Given
      final api = HexaSortApiTest();
      api.given_color_stack(
        HexaSortMother.layeredStack([
          HexColor.blue,
          HexColor.blue,
          HexColor.red,
          HexColor.red,
          HexColor.red,
        ]),
      );

      // When
      api.when_popping_and_pushing_stack(
        pushColor: HexColor.teal,
        pushCount: 2,
      );

      // Then
      api.then_color_stack_operations_match(
        expectedTopColor: HexColor.red,
        expectedTopCount: 3,
        expectedLength: 5,
        expectedUniform: false,
        expectedAfterPop: HexaSortMother.uniformStack(HexColor.blue, 2),
        expectedAfterPush: HexaSortMother.layeredStack([
          HexColor.blue,
          HexColor.blue,
          HexColor.teal,
          HexColor.teal,
        ]),
      );
    });

    test('should_place_stack_on_empty_cell_and_refill_tray_when_last_tray_stack_is_used', () async {
      // Given
      final api = HexaSortApiTest();
      final stackA = HexaSortMother.uniformStack(HexColor.red, 2);
      final stackB = HexaSortMother.uniformStack(HexColor.blue, 2);
      final stackC = HexaSortMother.uniformStack(HexColor.green, 2);
      await api.given_started_sort_session(
        level: HexaSortMother.customLevel(
          targetGoals: 2,
          openingPieces: [stackA, stackB, stackC],
        ),
        seed: 12,
      );

      // When
      await api.when_applying_moves([
        HexaSortMother.placeMove(stackA, HexaSortMother.coord(0, 0)),
        HexaSortMother.placeMove(stackB, HexaSortMother.coord(1, 0)),
        HexaSortMother.placeMove(stackC, HexaSortMother.coord(-1, 0)),
      ]);

      // Then
      api.then_last_move_is_accepted_and_board_holds(
        expectedCells: {
          HexaSortMother.coord(0, 0): stackA,
          HexaSortMother.coord(1, 0): stackB,
          HexaSortMother.coord(-1, 0): stackC,
        },
        expectedTrayLength: 3,
      );
    });

    test('should_reject_move_when_target_is_occupied_out_of_bounds_or_stack_not_in_tray', () async {
      // Given
      final api = HexaSortApiTest();
      final initialStack = HexaSortMother.uniformStack(HexColor.teal, 3);
      final trayStack = HexaSortMother.uniformStack(HexColor.red, 2);
      await api.given_started_sort_session(
        level: HexaSortMother.customLevel(
          initialBoard: [
            SortInitialPlacement(
              coord: HexaSortMother.origin(),
              layers: initialStack.layers,
            ),
          ],
          openingPieces: [
            trayStack,
            HexaSortMother.uniformStack(HexColor.amber, 2),
            HexaSortMother.uniformStack(HexColor.blue, 2),
          ],
        ),
      );

      // When
      await api.when_applying_moves([
        HexaSortMother.placeMove(trayStack, HexaSortMother.origin()),
        HexaSortMother.placeMove(trayStack, HexaSortMother.coord(5, 5)),
        HexaSortMother.placeMove(
          HexaSortMother.uniformStack(HexColor.purple, 4),
          HexaSortMother.coord(1, 0),
        ),
      ]);

      // Then
      api.then_all_results_are_rejected_and_board_unchanged(
        expectedCells: {
          HexaSortMother.origin(): initialStack,
          HexaSortMother.coord(1, 0): null,
        },
        expectedTrayLength: 3,
      );
    });

    test('should_transfer_tiles_toward_adjacent_stack_with_highest_matching_count_when_placing_stack', () async {
      // Given
      final api = HexaSortApiTest();
      final placedStack = HexaSortMother.uniformStack(HexColor.red, 2);
      await api.given_started_sort_session(
        level: HexaSortMother.customLevel(
          targetGoals: 3,
          initialBoard: [
            SortInitialPlacement(
              coord: HexaSortMother.coord(1, 0),
              layers: List<HexColor>.filled(5, HexColor.red),
            ),
            SortInitialPlacement(
              coord: HexaSortMother.coord(-1, 0),
              layers: List<HexColor>.filled(3, HexColor.red),
            ),
          ],
          openingPieces: [
            placedStack,
            HexaSortMother.uniformStack(HexColor.blue, 2),
            HexaSortMother.uniformStack(HexColor.amber, 2),
          ],
        ),
      );

      // When
      await api.when_applying_move(
        HexaSortMother.placeMove(placedStack, HexaSortMother.origin()),
      );

      // Then
      api.then_last_move_is_accepted_and_board_holds(
        expectedCells: {
          HexaSortMother.origin(): null,
          HexaSortMother.coord(1, 0): HexaSortMother.uniformStack(
            HexColor.red,
            7,
          ),
          HexaSortMother.coord(-1, 0): HexaSortMother.uniformStack(
            HexColor.red,
            3,
          ),
        },
        expectedCascadeSteps: 1,
      );
    });

    test('should_execute_cascading_transfers_when_draining_mixed_stack_uncovers_matching_color', () async {
      // Given
      final api = HexaSortApiTest();
      final mixedStack = HexaSortMother.layeredStack([
        HexColor.blue,
        HexColor.blue,
        HexColor.red,
        HexColor.red,
      ]);
      await api.given_started_sort_session(
        level: HexaSortMother.customLevel(
          targetGoals: 3,
          initialBoard: [
            SortInitialPlacement(
              coord: HexaSortMother.coord(1, 0),
              layers: List<HexColor>.filled(4, HexColor.red),
            ),
            SortInitialPlacement(
              coord: HexaSortMother.coord(-1, 0),
              layers: List<HexColor>.filled(4, HexColor.blue),
            ),
          ],
          openingPieces: [
            mixedStack,
            HexaSortMother.uniformStack(HexColor.amber, 2),
            HexaSortMother.uniformStack(HexColor.green, 2),
          ],
        ),
      );

      // When
      await api.when_applying_move(
        HexaSortMother.placeMove(mixedStack, HexaSortMother.origin()),
      );

      // Then
      api.then_last_move_is_accepted_and_board_holds(
        expectedCells: {
          HexaSortMother.origin(): null,
          HexaSortMother.coord(1, 0): HexaSortMother.uniformStack(
            HexColor.red,
            6,
          ),
          HexaSortMother.coord(-1, 0): HexaSortMother.uniformStack(
            HexColor.blue,
            6,
          ),
        },
        expectedCascadeSteps: 2,
      );
    });

    test('should_clear_stack_emit_event_and_increment_goals_when_reaching_ten_matching_tiles', () async {
      // Given
      final api = HexaSortApiTest();
      final placedStack = HexaSortMother.uniformStack(HexColor.teal, 4);
      await api.given_started_sort_session(
        level: HexaSortMother.customLevel(
          targetGoals: 2,
          initialBoard: [
            SortInitialPlacement(
              coord: HexaSortMother.origin(),
              layers: List<HexColor>.filled(6, HexColor.teal),
            ),
          ],
          openingPieces: [
            placedStack,
            HexaSortMother.uniformStack(HexColor.red, 3),
            HexaSortMother.uniformStack(HexColor.amber, 3),
          ],
        ),
      );

      // When
      await api.when_applying_move(
        HexaSortMother.placeMove(placedStack, HexaSortMother.coord(1, 0)),
      );

      // Then
      api.then_last_move_is_accepted_and_board_holds(
        expectedCells: {
          HexaSortMother.origin(): null,
          HexaSortMother.coord(1, 0): null,
        },
        expectedGoalsReached: 1,
      );
      api.then_stack_merged_event_was_emitted(
        expectedCount: 1,
        expectedClearedTiles: 10,
      );
      api.then_session_status_is(GameStatus.playing);
    });

    test('should_cascade_after_clearing_ten_top_tiles_when_mixed_stack_uncovers_matching_layer', () async {
      // Given
      final api = HexaSortApiTest();
      final placedStack = HexaSortMother.uniformStack(HexColor.red, 4);
      await api.given_started_sort_session(
        level: HexaSortMother.customLevel(
          targetGoals: 3,
          initialBoard: [
            SortInitialPlacement(
              coord: HexaSortMother.origin(),
              layers: [
                HexColor.amber,
                HexColor.amber,
                ...List<HexColor>.filled(6, HexColor.red),
              ],
            ),
            SortInitialPlacement(
              coord: HexaSortMother.coord(-1, 0),
              layers: List<HexColor>.filled(5, HexColor.amber),
            ),
          ],
          openingPieces: [
            placedStack,
            HexaSortMother.uniformStack(HexColor.blue, 2),
            HexaSortMother.uniformStack(HexColor.green, 2),
          ],
        ),
      );

      // When
      await api.when_applying_move(
        HexaSortMother.placeMove(placedStack, HexaSortMother.coord(1, 0)),
      );

      // Then
      api.then_last_move_is_accepted_and_board_holds(
        expectedCells: {
          HexaSortMother.origin(): null,
          HexaSortMother.coord(1, 0): null,
          HexaSortMother.coord(-1, 0): HexaSortMother.uniformStack(
            HexColor.amber,
            7,
          ),
        },
        expectedGoalsReached: 1,
        expectedCascadeSteps: 2,
      );
      api.then_stack_merged_event_was_emitted(
        expectedCount: 1,
        expectedClearedTiles: 10,
      );
    });

    test('should_win_level_and_persist_stars_when_reaching_target_goals', () async {
      // Given
      final api = HexaSortApiTest();
      final firstStack = HexaSortMother.uniformStack(HexColor.teal, 4);
      final secondStack = HexaSortMother.uniformStack(HexColor.red, 5);
      await api.given_started_sort_session(
        level: SortLevelCatalog.byId('sort-01'),
      );

      // When
      await api.when_applying_moves([
        HexaSortMother.placeMove(firstStack, HexaSortMother.coord(1, 0)),
        HexaSortMother.placeMove(secondStack, HexaSortMother.coord(1, -1)),
      ]);
      api.when_evaluating_progress();

      // Then
      api.then_session_is_won_with_stars_and_progress(
        expectedLevelId: 'sort-01',
        expectedMinStars: 3,
        expectedGoalsReached: 2,
      );
    });

    test('should_lose_match_when_board_becomes_full_without_reaching_target_goals', () async {
      // Given
      final api = HexaSortApiTest();
      await api.given_started_sort_session(
        level: HexaSortMother.twoCellLossLevel(),
      );

      // When
      await api.when_applying_move(
        HexaSortMother.placeMove(
          HexaSortMother.uniformStack(HexColor.red, 2),
          HexaSortMother.coord(1, 0),
        ),
      );

      // Then
      api.then_session_status_is(GameStatus.lost);
    });

    test('should_disable_undo_when_playing_hexa_sort_with_no_undo_policy', () async {
      // Given
      final api = HexaSortApiTest();
      final stack = HexaSortMother.uniformStack(HexColor.teal, 2);
      await api.given_started_sort_session(
        level: HexaSortMother.customLevel(
          targetGoals: 2,
          openingPieces: [
            stack,
            HexaSortMother.uniformStack(HexColor.red, 2),
            HexaSortMother.uniformStack(HexColor.amber, 2),
          ],
        ),
      );
      await api.when_applying_move(
        HexaSortMother.placeMove(stack, HexaSortMother.origin()),
      );

      // When
      await api.when_attempting_undo();

      // Then
      api.then_undo_is_disabled_by_policy();
    });

    test('should_generate_identical_trays_when_starting_with_same_seed', () async {
      // Given
      final api = HexaSortApiTest();
      final level = HexaSortMother.customLevel(levelId: 'sort-seed-test');

      // When
      await api.when_starting_two_sessions_with_same_seed(
        level: level,
        seed: 2026,
      );

      // Then
      api.then_both_seeded_trays_are_identical();
    });

    test('should_expose_at_least_10_valid_levels_and_round_trip_json_when_loading_catalog', () async {
      // Given
      final api = HexaSortApiTest();

      // When
      await api.when_loading_and_round_tripping_catalog();

      // Then
      api.then_catalog_has_at_least_10_valid_levels_and_round_trips_json();
    });
  });
}
