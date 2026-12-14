import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_frontend/application/models/auth_session.dart';

import 'api/app_ui_api_tests.dart';
import 'mothers/widget_ui_mother.dart';

void main() {
  group('HexaBlock UI & Reusable Board Widget', () {
    testWidgets('should_render_four_variants_and_settings_when_home_screen_loads', (
      tester,
    ) async {
      // Given
      final api = HexaBlockAppUiApiTest(tester);
      api.given_isolated_app_dependencies();

      // When
      await api.when_launching_app();

      // Then
      api.then_home_screen_shows_four_variants_and_settings();
      api.then_home_shows_account_label('Guest mode');
    });

    // FR-054 / UC-051
    testWidgets('should_show_username_when_home_restores_named_session', (tester) async {
      // Given
      final api = HexaBlockAppUiApiTest(tester);
      await api.given_home_session(legacy: false);

      // When
      await api.when_launching_app();

      // Then
      api.then_home_shows_account_label(WidgetUiMother.accountUsername);
    });

    testWidgets('should_show_account_when_home_restores_legacy_session', (tester) async {
      // Given
      final api = HexaBlockAppUiApiTest(tester);
      await api.given_home_session(legacy: true);

      // When
      await api.when_launching_app();

      // Then
      api.then_home_shows_account_label('Account');
    });

    // FR-054 / UC-051
    testWidgets('should_show_account_on_auth_card_when_legacy_session_lacks_username', (tester) async {
      // Given
      final api = HexaBlockAppUiApiTest(tester);
      await api.given_home_session(legacy: true);

      // When
      await api.when_launching_app();
      await api.when_opening_auth_screen();

      // Then
      api.then_auth_screen_shows_account_identity('Account');
    });

    testWidgets('should_switch_language_between_english_and_spanish_when_toggling_in_settings', (
      tester,
    ) async {
      // Given
      final api = HexaBlockAppUiApiTest(tester);
      await api.given_launched_app();

      // When
      await api.when_opening_settings_and_selecting_language('ES');

      // Then
      api.then_spanish_settings_labels_are_displayed();

      // When
      await api.when_navigating_back_to_home();

      // Then
      api.then_spanish_home_subtitle_is_displayed();
    });

    testWidgets('should_place_piece_and_update_score_when_playing_hexa_lines_screen', (
      tester,
    ) async {
      // Given
      final api = HexaBlockAppUiApiTest(tester);
      await api.given_hexa_lines_screen_opened(linesSeed: 101);

      // When
      await api.when_tapping_hexa_lines_board_center();

      // Then
      api.then_lines_piece_is_placed_with_positive_score_and_persisted_progress(
        expectedRemainingTrayCount: 2,
      );
    });

    testWidgets('should_slide_and_undo_once_when_playing_hexa_merge_screen', (
      tester,
    ) async {
      // Given
      final api = HexaBlockAppUiApiTest(tester);
      await api.given_hexa_merge_screen_opened(mergeSeed: 42);

      // When
      await api.when_sliding_first_valid_direction_and_tapping_undo(
        WidgetUiMother.directionPadLabels(),
      );

      // Then
      api.then_merge_slide_enables_undo_and_single_undo_consumes_it();
    });

    testWidgets(
      'should_place_piece_with_live_ghost_preview_when_dragging_on_hexa_lines_screen',
      (tester) async {
        // Given
        final api = HexaBlockAppUiApiTest(tester);
        await api.given_hexa_lines_screen_opened(linesSeed: 101);

        // When
        await api.when_dragging_first_tray_piece_over_board_and_dropping();

        // Then
        api.then_ghost_preview_appeared_during_drag_and_cleared_on_commit(
          expectedRemainingTrayCount: 2,
        );
      },
    );

    testWidgets(
      'should_open_level_selector_and_play_fit_level_with_rotate_undo_redo_when_selecting_hexa_fit',
      (tester) async {
        // Given
        final api = HexaBlockAppUiApiTest(tester);
        await api.given_hexa_fit_levels_screen_opened();

        // Then
        api.then_fit_levels_screen_shows_unlocked_first_and_locked_second();

        // When
        await api.when_opening_fit_level_and_rotating_placing_undoing_redoing(
          'fit-01',
        );

        // Then
        api.then_fit_piece_is_placed_with_unlimited_undo_available('fit-01');
      },
    );

    testWidgets(
      'should_open_level_selector_and_clear_stack_goal_when_playing_hexa_sort',
      (tester) async {
        // Given
        final api = HexaBlockAppUiApiTest(tester);
        await api.given_hexa_sort_levels_screen_opened();

        // Then
        api.then_sort_levels_screen_shows_unlocked_first_and_locked_second();

        // When
        await api.when_opening_sort_level_and_placing_first_stack_at(
          'sort-01',
          WidgetUiMother.coord(1, 0),
        );

        // Then
        api.then_sort_stack_merged_goal_is_reached_with_no_undo('sort-01');
      },
    );

    testWidgets(
      'should_pause_block_moves_and_resume_when_toggling_pause_on_hexa_lines_screen',
      (tester) async {
        // Given
        final api = HexaBlockAppUiApiTest(tester);
        await api.given_hexa_lines_screen_opened(linesSeed: 101);

        // When
        await api.when_pausing_attempting_lines_tap_and_resuming();

        // Then
        api.then_lines_paused_blocked_move_and_resume_allowed_placement(
          expectedRemainingTrayCount: 2,
        );
      },
    );

    testWidgets(
      'should_pause_disable_controls_and_resume_when_toggling_pause_on_hexa_merge_screen',
      (tester) async {
        // Given
        final api = HexaBlockAppUiApiTest(tester);
        await api.given_hexa_merge_screen_opened(mergeSeed: 42);

        // When
        await api.when_pausing_and_resuming_hexa_merge();

        // Then
        api.then_merge_paused_disabled_controls_and_resume_restored_play();
      },
    );

    testWidgets(
      'should_register_persist_session_and_logout_when_using_auth_screen',
      (tester) async {
        // Given
        final api = HexaBlockAppUiApiTest(tester);
        await api.given_launched_app();

        // When
        await api.when_registering_through_auth_screen(
          email: 'arcade@hexablock.test',
          password: 'synth-password',
        );

        // Then
        api.then_auth_screen_shows_registered_username('arcade@hexablock.test');

        // When
        await api.when_logging_out_from_auth_screen();

        // Then
        api.then_auth_screen_returned_to_guest_mode();
      },
    );

    testWidgets(
      'should_display_ranked_entries_and_filter_by_variant_when_opening_leaderboard_screen',
      (tester) async {
        // Given
        final api = HexaBlockAppUiApiTest(tester);
        await api.given_launched_app(
          seededLeaderboard: WidgetUiMother.sampleLeaderboardEntries(),
        );

        // When
        await api.when_opening_leaderboard_and_switching_to_variant('hexa-fit');

        // Then
        api.then_leaderboard_shows_entry(
          expectedUsername: 'hex_architect',
          expectedScoreText: '1850 pts',
        );
      },
    );

    // FR-054 / UC-051 with the production title route.
    testWidgets(
      'should_show_username_when_title_screen_opens_home_for_signed_in_player',
      (tester) async {
        // Given
        final api = HexaBlockAppUiApiTest(tester);
        await api.given_home_session(legacy: false);

        // When
        await api.when_launching_app(showTitleScreen: true);
        await api.when_pressing_start_on_title_screen();

        // Then
        api.then_home_shows_account_label(WidgetUiMother.accountUsername);
      },
    );

    testWidgets(
      'should_transition_from_title_screen_to_home_and_start_music_when_pressing_start',
      (tester) async {
        // Given
        final api = HexaBlockAppUiApiTest(tester);
        await api.given_launched_title_screen();

        // Then
        api.then_title_screen_displays_press_to_start();

        // When
        await api.when_pressing_start_on_title_screen();

        // Then
        api.then_title_transitioned_to_home_and_started_music();
      },
    );
  });

  group('GameViewModel Post-Match Sync Hooks', () {
    test(
      'should_sync_progress_and_submit_score_when_authenticated_match_ends',
      () async {
        // Given
        final api = GameViewModelSyncApiTest();
        await api.given_fit_view_model(
          activeSession: const AuthSession(
            userId: 'user-7',
            email: 'pilot@hexablock.test',
            accessToken: 'jwt-live',
          ),
        );

        // When
        await api.when_solving_fit_level_one();

        // Then
        api.then_remote_progress_and_score_were_submitted(
          expectedToken: 'jwt-live',
          expectedLevelId: 'fit-01',
        );
      },
    );

    test(
      'should_skip_remote_calls_and_keep_local_progress_when_guest_match_ends',
      () async {
        // Given
        final api = GameViewModelSyncApiTest();
        await api.given_fit_view_model();

        // When
        await api.when_solving_fit_level_one();

        // Then
        api.then_guest_match_completed_without_remote_calls();
      },
    );
  });
}
