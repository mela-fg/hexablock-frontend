import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_frontend/domain/pieces/hex_color.dart';

import 'api/hexa_lines_api_tests.dart';
import 'mothers/hexa_lines_mother.dart';

void main() {
  group('Hexa Lines', () {
    test('should_rotate_poly_hex_piece_60_degrees_when_calling_rotate', () {
      // Given
      final api = HexaLinesApiTest();
      api.given_poly_hex_piece(
        HexaLinesMother.twoCellBarPiece('bar', color: HexColor.red),
      );

      // When
      api.when_rotating_piece_one_and_six_steps();

      // Then
      api.then_rotated_offsets_match_60_degrees_and_full_turn([
        HexaLinesMother.origin(),
        HexaLinesMother.coord(0, 1),
      ]);
    });

    test('should_place_piece_and_score_placed_cells_when_move_is_valid', () {
      // Given
      final api = HexaLinesApiTest();
      api.given_lines_engine(
        trayBatches: [
          [
            HexaLinesMother.twoCellBarPiece('p1', color: HexColor.teal),
            HexaLinesMother.singleCellPiece('p2'),
            HexaLinesMother.singleCellPiece('p3'),
          ],
        ],
      );

      // When
      api.when_processing_move(
        HexaLinesMother.placeMove('p1', HexaLinesMother.origin()),
      );

      // Then
      api.then_piece_is_placed_and_scored(
        expectedCells: {
          HexaLinesMother.origin(): HexColor.teal,
          HexaLinesMother.coord(1, 0): HexColor.teal,
        },
        expectedScore: 20,
        expectedRemainingTrayIds: const ['p2', 'p3'],
      );
    });

    test('should_reject_move_when_piece_overlaps_occupied_cell_or_goes_off_board', () {
      // Given
      final api = HexaLinesApiTest();
      api.given_lines_engine(
        trayBatches: [
          [HexaLinesMother.twoCellBarPiece('p1', color: HexColor.amber)],
        ],
        occupiedCells: {HexaLinesMother.origin(): HexColor.red},
      );

      // When
      api.when_processing_moves([
        HexaLinesMother.placeMove('p1', HexaLinesMother.origin()),
        HexaLinesMother.placeMove('p1', HexaLinesMother.coord(4, 0)),
      ]);

      // Then
      api.then_all_moves_are_rejected_and_cell_stays_empty(
        HexaLinesMother.coord(1, 0),
      );
    });

    test('should_clear_three_lines_when_piece_completes_all_axes', () {
      // Given
      final api = HexaLinesApiTest();
      api.given_lines_engine(
        board: HexaLinesMother.boardWithThreeAxesReadyAroundOrigin(),
        trayBatches: [
          [
            HexaLinesMother.singleCellPiece('key'),
            HexaLinesMother.singleCellPiece('keep'),
          ],
        ],
      );

      // When
      api.when_processing_move(
        HexaLinesMother.placeMove('key', HexaLinesMother.origin()),
      );

      // Then
      api.then_three_intersecting_lines_clear_with_quadratic_combo(
        center: HexaLinesMother.origin(),
        expectedCombo: 3,
        expectedStreak: 1,
        expectedScore: 910,
      );
    });

    test('should_increment_streak_and_reset_when_consecutive_clears_break', () {
      // Given
      final api = HexaLinesApiTest();
      api.given_lines_engine(
        board: HexaLinesMother.boardWithTwoAlmostCompleteRows(),
        trayBatches: [
          [
            HexaLinesMother.singleCellPiece('p1'),
            HexaLinesMother.singleCellPiece('p2'),
            HexaLinesMother.singleCellPiece('p3'),
          ],
        ],
      );

      // When
      api.when_processing_moves([
        HexaLinesMother.placeMove('p1', HexaLinesMother.coord(1, -1)),
        HexaLinesMother.placeMove('p2', HexaLinesMother.coord(0, 1)),
        HexaLinesMother.placeMove('p3', HexaLinesMother.origin()),
      ]);

      // Then
      api.then_observed_streaks_are(const [1, 2, 0]);
    });

    test('should_refill_tray_with_three_pieces_when_last_tray_piece_is_placed', () {
      // Given
      final api = HexaLinesApiTest();
      api.given_lines_engine(
        trayBatches: [
          [
            HexaLinesMother.singleCellPiece('a1'),
            HexaLinesMother.singleCellPiece('a2'),
            HexaLinesMother.singleCellPiece('a3'),
          ],
          [
            HexaLinesMother.singleCellPiece('b1'),
            HexaLinesMother.singleCellPiece('b2'),
            HexaLinesMother.singleCellPiece('b3'),
          ],
        ],
      );

      // When
      api.when_processing_moves([
        HexaLinesMother.placeMove('a1', HexaLinesMother.origin()),
        HexaLinesMother.placeMove('a2', HexaLinesMother.coord(1, 0)),
        HexaLinesMother.placeMove('a3', HexaLinesMother.coord(0, 1)),
      ]);

      // Then
      api.then_tray_refills_with_ids(const ['b1', 'b2', 'b3']);
    });

    test('should_finish_as_lost_when_no_remaining_tray_piece_fits_on_board', () {
      // Given
      final api = HexaLinesApiTest();
      api.given_lines_engine(
        board: HexaLinesMother.nearlyFullBoardPreventingTwoCellFit(),
        trayBatches: [
          [
            HexaLinesMother.singleCellPiece('single'),
            HexaLinesMother.twoCellBarPiece('two', color: HexColor.red),
          ],
        ],
      );

      // When
      api.when_processing_move(
        HexaLinesMother.placeMove('single', HexaLinesMother.origin()),
      );

      // Then
      api.then_game_finishes_as_lost_with_game_over_event();
    });

    test('should_produce_deterministic_session_when_started_with_lines_factory_and_seed', () async {
      // Given
      final api = HexaLinesApiTest();
      api.given_lines_factory();

      // When
      await api.when_starting_two_sessions_with_seed(12345);

      // Then
      api.then_seeded_sessions_match(
        expectedCellCount: 61,
        expectedTraySize: 3,
      );
    });

    test('should_disallow_undo_when_playing_hexa_lines', () async {
      // Given
      final api = HexaLinesApiTest();
      await api.given_started_seeded_lines_session(seed: 99);

      // When
      await api.when_applying_first_tray_piece_at_origin();

      // Then
      api.then_undo_is_disabled_under_no_undo_policy();
    });
  });
}
