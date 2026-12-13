import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_frontend/domain/variants/hexa_fit/fit_level_catalog.dart';

import 'api/hexa_fit_api_tests.dart';
import 'mothers/hexa_fit_mother.dart';

void main() {
  group('Hexa Fit (FR-017..FR-023, NFR-008)', () {
    test('should_build_level_definition_when_using_level_builder', () {
      // Given
      final api = HexaFitApiTest();

      // When
      api.when_building_level_with_builder(
        gameId: 'hexa-fit',
        levelId: 'fit-custom',
        shape: HexaFitMother.threeCellTriangleShape(),
        pieces: [
          HexaFitMother.barPiece('p1'),
          HexaFitMother.singlePiece('p2'),
        ],
        goals: const {'parMoves': 2, 'parSeconds': 20},
      );

      // Then
      api.then_built_level_matches(
        expectedGameId: 'hexa-fit',
        expectedLevelId: 'fit-custom',
        expectedShapeSize: 3,
        expectedPieceCount: 2,
      );
    });

    test('should_throw_state_error_when_building_level_without_required_fields', () {
      // Given
      final api = HexaFitApiTest();

      // When
      api.when_building_incomplete_level();

      // Then
      api.then_state_error_is_thrown();
    });

    test('should_place_piece_on_exact_cells_when_fit_move_is_valid', () async {
      // Given
      final api = HexaFitApiTest();
      await api.given_started_fit_session(
        level: HexaFitMother.compactTwoPieceLevel(),
      );

      // When
      await api.when_applying_move(
        HexaFitMother.placeMove('p1', HexaFitMother.origin()),
      );

      // Then
      api.then_last_move_is_accepted_and_board_holds(
        expectedCells: {
          HexaFitMother.origin(): HexaFitMother.pieceId('p1'),
          HexaFitMother.coord(1, 0): HexaFitMother.pieceId('p1'),
          HexaFitMother.coord(0, 1): null,
        },
        expectedMoveCount: 1,
        expectedRemainingCount: 1,
      );
    });

    test('should_reject_placement_when_piece_overlaps_or_exceeds_target_shape', () async {
      // Given
      final api = HexaFitApiTest();
      await api.given_started_fit_session(
        level: HexaFitMother.compactTwoPieceLevel(),
      );

      // When
      await api.when_applying_moves([
        HexaFitMother.placeMove('p1', HexaFitMother.coord(1, 0)),
        HexaFitMother.placeMove('p1', HexaFitMother.coord(0, 1)),
      ]);

      // Then
      api.then_all_results_are_rejected_and_board_is_unchanged(
        emptyCoords: [
          HexaFitMother.origin(),
          HexaFitMother.coord(1, 0),
          HexaFitMother.coord(0, 1),
        ],
      );
    });

    test('should_rotate_tray_piece_by_60_degrees_when_applying_rotate_move', () async {
      // Given
      final api = HexaFitApiTest();
      await api.given_started_fit_session(
        level: HexaFitMother.compactTwoPieceLevel(),
      );

      // When
      await api.when_applying_move(
        HexaFitMother.rotateMove('p1', steps: 1),
      );

      // Then
      api.then_tray_piece_offsets_match(
        pieceId: HexaFitMother.pieceId('p1'),
        expectedOffsets: [
          HexaFitMother.origin(),
          HexaFitMother.coord(0, 1),
        ],
      );
    });

    test('should_remove_and_relocate_placed_piece_when_applying_remove_move', () async {
      // Given
      final api = HexaFitApiTest();
      await api.given_started_fit_session(
        level: HexaFitMother.compactTwoPieceLevel(),
      );
      await api.when_applying_move(
        HexaFitMother.placeMove('p1', HexaFitMother.origin()),
      );

      // When
      await api.when_applying_move(HexaFitMother.removeMove('p1'));

      // Then
      api.then_last_move_is_accepted_and_board_holds(
        expectedCells: {
          HexaFitMother.origin(): null,
          HexaFitMother.coord(1, 0): null,
        },
        expectedMoveCount: 2,
        expectedRemainingCount: 2,
      );
    });

    test('should_support_unlimited_undo_and_redo_when_playing_hexa_fit', () async {
      // Given
      final api = HexaFitApiTest();
      await api.given_started_fit_session(
        level: HexaFitMother.compactTwoPieceLevel(),
      );
      await api.when_applying_moves([
        HexaFitMother.rotateMove('p1', steps: 1),
        HexaFitMother.rotateMove('p1', steps: 5),
        HexaFitMother.placeMove('p1', HexaFitMother.origin()),
        HexaFitMother.removeMove('p1'),
      ]);

      // When
      await api.when_undoing_steps(4);

      // Then
      api.then_history_state_is(
        expectedCanUndo: false,
        expectedCanRedo: true,
        expectedMoveCount: 0,
        expectedRemainingCount: 2,
      );

      // When
      await api.when_redoing_steps(3);

      // Then
      api.then_history_state_is(
        expectedCanUndo: true,
        expectedCanRedo: true,
        expectedMoveCount: 1,
        expectedRemainingCount: 1,
      );
    });

    test('should_win_and_award_three_stars_when_solving_within_par_moves_and_time', () async {
      // Given
      final api = HexaFitApiTest();
      await api.given_started_fit_session(
        level: HexaFitMother.compactTwoPieceLevel(parMoves: 2, parSeconds: 20),
      );

      // When
      await api.when_applying_moves([
        HexaFitMother.placeMove('p1', HexaFitMother.origin(), elapsedSeconds: 5),
        HexaFitMother.placeMove('p2', HexaFitMother.coord(0, 1), elapsedSeconds: 12),
      ]);

      // Then
      api.then_session_is_won_with_stars(
        expectedStars: 3,
        expectPositiveScore: true,
      );
    });

    test('should_award_two_stars_when_exceeding_par_moves_within_grace_window', () async {
      // Given
      final api = HexaFitApiTest();
      await api.given_started_fit_session(
        level: HexaFitMother.compactTwoPieceLevel(parMoves: 2, parSeconds: 20),
      );

      // When
      await api.when_applying_moves([
        HexaFitMother.placeMove('p1', HexaFitMother.origin(), elapsedSeconds: 5),
        HexaFitMother.removeMove('p1', elapsedSeconds: 10),
        HexaFitMother.placeMove('p1', HexaFitMother.origin(), elapsedSeconds: 15),
        HexaFitMother.placeMove('p2', HexaFitMother.coord(0, 1), elapsedSeconds: 25),
      ]);

      // Then
      api.then_session_is_won_with_stars(
        expectedStars: 2,
        expectPositiveScore: true,
      );
    });

    test('should_award_one_star_when_exceeding_two_star_thresholds', () async {
      // Given
      final api = HexaFitApiTest();
      await api.given_started_fit_session(
        level: HexaFitMother.compactTwoPieceLevel(parMoves: 2, parSeconds: 10),
      );

      // When
      await api.when_applying_moves([
        HexaFitMother.placeMove('p1', HexaFitMother.origin(), elapsedSeconds: 30),
        HexaFitMother.placeMove('p2', HexaFitMother.coord(0, 1), elapsedSeconds: 95),
      ]);

      // Then
      api.then_session_is_won_with_stars(
        expectedStars: 1,
        expectPositiveScore: true,
      );
    });

    test('should_map_won_session_to_completed_level_and_stars_when_evaluating_progress', () async {
      // Given
      final api = HexaFitApiTest();
      await api.given_started_fit_session(
        level: HexaFitMother.compactTwoPieceLevel(
          levelId: 'fit-99',
          parMoves: 2,
          parSeconds: 20,
        ),
      );
      await api.when_applying_moves([
        HexaFitMother.placeMove('p1', HexaFitMother.origin(), elapsedSeconds: 4),
        HexaFitMother.placeMove('p2', HexaFitMother.coord(0, 1), elapsedSeconds: 9),
      ]);

      // When
      api.when_evaluating_progress();

      // Then
      api.then_progress_records_completed_level(
        expectedLevelId: 'fit-99',
        expectedStars: 3,
      );
    });

    test('should_provide_at_least_15_solvable_levels_when_loading_fit_catalog', () async {
      // Given
      final api = HexaFitApiTest();
      api.given_all_catalog_levels();

      // When
      await api.when_solving_every_catalog_level();

      // Then
      api.then_all_catalog_levels_are_at_least_15_and_solvable();
    });

    test('should_round_trip_level_definition_json_when_loading_external_config', () {
      // Given
      final api = HexaFitApiTest();
      final original = FitLevelCatalog.byId('fit-06');

      // When
      api.when_round_tripping_level_json(original);

      // Then
      api.then_round_tripped_level_matches(original);
    });
  });
}
