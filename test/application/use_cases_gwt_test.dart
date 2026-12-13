import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_frontend/domain/engine/game_status.dart';

import 'api/use_case_api_tests.dart';
import 'mothers/use_case_mother.dart';

void main() {
  group('Application Use Cases (GWT + Test API + Object Mother)', () {
    test('should_merge_progress_monotonically_when_saving_lower_score_and_new_level', () async {
      // Given
      final api = ProgressUseCasesApiTest();
      await api.given_existing_local_progress(
        UseCaseMother.progress(
          bestScore: 900,
          completedLevels: const {'fit-01'},
          starsByLevel: const {'fit-01': 3},
        ),
      );

      // When
      await api.when_saving_progress(
        UseCaseMother.progress(
          bestScore: 400,
          completedLevels: const {'fit-02'},
          starsByLevel: const {'fit-01': 1, 'fit-02': 2},
        ),
      );
      await api.when_loading_progress('hexa-fit');

      // Then
      api.then_progress_merges_monotonically(
        expectedBestScore: 900,
        expectedCompletedLevels: const {'fit-01', 'fit-02'},
        expectedStars: const {'fit-01': 3, 'fit-02': 2},
      );
    });

    test('should_fetch_remote_progress_when_session_is_authenticated', () async {
      // Given
      final api = RemoteProgressUseCasesApiTest();
      await api.given_active_session_with_remote_progress(
        UseCaseMother.progress(gameId: 'hexa-lines', bestScore: 1200),
      );

      // When
      await api.when_fetching_remote_progress('hexa-lines');

      // Then
      api.then_remote_progress_is_returned(1200);
    });

    test('should_return_null_without_calling_gateway_when_fetching_progress_as_guest', () async {
      // Given
      final api = RemoteProgressUseCasesApiTest();
      api.given_guest_session();

      // When
      await api.when_fetching_remote_progress('hexa-lines');

      // Then
      api.then_guest_fetch_returns_null_without_calling_gateway();
    });

    test('should_skip_sync_gracefully_when_syncing_progress_as_guest', () async {
      // Given
      final api = RemoteProgressUseCasesApiTest();
      api.given_guest_session();

      // When
      await api.when_syncing_progress(UseCaseMother.progress(gameId: 'hexa-lines'));

      // Then
      api.then_guest_sync_skips_gracefully();
    });

    test('should_clear_session_when_logging_out_authenticated_user', () async {
      // Given
      final api = AuthSessionUseCasesApiTest();
      await api.given_saved_session();

      // When
      await api.when_logging_out();
      await api.when_getting_session();

      // Then
      api.then_session_is_null();
    });

    test('should_throw_argument_error_when_registering_with_password_shorter_than_8_chars', () async {
      // Given
      final api = AuthSessionUseCasesApiTest();
      api.given_empty_session_store();

      // When
      await api.when_registering_with(UseCaseMother.shortPasswordCredentials());

      // Then
      api.then_argument_error_is_thrown();
    });

    test('should_list_all_levels_for_game_when_calling_list_levels_use_case', () async {
      // Given
      final api = LevelUseCasesApiTest();
      api.given_levels([
        UseCaseMother.level(gameId: 'hexa-fit', levelId: 'fit-01'),
        UseCaseMother.level(gameId: 'hexa-fit', levelId: 'fit-02'),
        UseCaseMother.level(gameId: 'hexa-sort', levelId: 'sort-01'),
      ]);

      // When
      await api.when_listing_levels('hexa-fit');

      // Then
      api.then_levels_count_is(2);
    });

    test('should_pause_and_resume_session_when_invoking_pause_and_resume_use_cases', () async {
      // Given
      final api = PauseResumeUseCasesApiTest();
      await api.given_started_merge_game();

      // When
      await api.when_pausing_game();

      // Then
      api.then_status_is(GameStatus.paused);

      // When
      await api.when_resuming_game();

      // Then
      api.then_status_is(GameStatus.playing);
    });

    test('should_produce_identical_initial_merge_boards_when_request_seed_matches', () async {
      // Given
      final api = SeededStartGameApiTest();
      api.given_merge_factory_with_default_seed();

      // When
      await api.when_starting_two_games_with_request_seed(4242);

      // Then
      api.then_initial_boards_are_identical();
    });

    test('should_throw_argument_error_when_submitting_negative_score', () async {
      // Given
      final api = LeaderboardUseCasesApiTest();
      await api.given_authenticated_session();

      // When
      await api.when_submitting_score(UseCaseMother.negativeScoreSubmission());

      // Then
      api.then_argument_error_is_thrown();
    });

    test('should_throw_argument_error_when_querying_leaderboard_with_blank_game_id', () async {
      // Given
      final api = LeaderboardUseCasesApiTest();
      api.given_leaderboard_gateway();

      // When
      await api.when_querying_leaderboard(
        UseCaseMother.blankGameLeaderboardQuery(),
      );

      // Then
      api.then_argument_error_is_thrown();
    });

    test('should_expose_all_four_canonical_variants_when_initializing_select_variant_use_case', () {
      // Given
      final api = SelectVariantUseCaseApiTest();
      api.given_default_variant_catalog();

      // When
      api.when_listing_available_variants();

      // Then
      api.then_all_four_variants_are_exposed();
    });

    test('should_return_descriptor_when_selecting_enabled_variant', () async {
      // Given
      final api = SelectVariantUseCaseApiTest();
      api.given_default_variant_catalog();

      // When
      await api.when_selecting_variant(UseCaseMother.enabledVariantId());

      // Then
      api.then_selected_variant_is(UseCaseMother.enabledVariantId());
    });

    test('should_throw_state_error_when_selecting_disabled_variant', () async {
      // Given
      final api = SelectVariantUseCaseApiTest();
      api.given_catalog_with_disabled_variant(UseCaseMother.disabledVariantId());

      // When
      await api.when_selecting_variant(UseCaseMother.disabledVariantId());

      // Then
      api.then_state_error_is_thrown();
    });

    test('should_throw_argument_error_when_selecting_unknown_variant', () async {
      // Given
      final api = SelectVariantUseCaseApiTest();
      api.given_default_variant_catalog();

      // When
      await api.when_selecting_variant(UseCaseMother.unknownVariantId());

      // Then
      api.then_argument_error_is_thrown();
    });

    test('should_throw_argument_error_when_selecting_blank_variant_id', () async {
      // Given
      final api = SelectVariantUseCaseApiTest();
      api.given_default_variant_catalog();

      // When
      await api.when_selecting_variant(UseCaseMother.blankVariantId());

      // Then
      api.then_argument_error_is_thrown();
    });

    test(
      'should_pull_merge_remote_and_push_guest_progress_when_hydrating_on_auth',
      () async {
        // Given
        final api = HydrateProgressOnAuthUseCaseApiTest();
        await api.given_local_and_remote_progress(
          session: UseCaseMother.activeSession(),
          localProgress: UseCaseMother.progress(
            gameId: 'hexa-fit',
            bestScore: 900,
            completedLevels: const {'fit-01'},
            starsByLevel: const {'fit-01': 3},
          ),
          remoteProgress: UseCaseMother.progress(
            gameId: 'hexa-fit',
            bestScore: 1200,
            completedLevels: const {'fit-02'},
            starsByLevel: const {'fit-01': 2, 'fit-02': 3},
          ),
        );

        // When
        await api.when_hydrating_games(const ['hexa-fit']);

        // Then
        api.then_local_and_remote_progress_are_merged(
          gameId: 'hexa-fit',
          expectedBestScore: 1200,
          expectedCompletedLevels: const {'fit-01', 'fit-02'},
          expectedStars: const {'fit-01': 3, 'fit-02': 3},
          expectedUpsertCalls: 1,
        );
      },
    );

    test(
      'should_skip_remote_hydration_when_session_is_guest',
      () async {
        // Given
        final api = HydrateProgressOnAuthUseCaseApiTest();
        await api.given_local_and_remote_progress(
          localProgress: UseCaseMother.progress(gameId: 'hexa-fit', bestScore: 500),
        );

        // When
        await api.when_hydrating_games(const ['hexa-fit']);

        // Then
        api.then_remote_gateway_was_not_called();
      },
    );
  });
}
