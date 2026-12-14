import 'package:flutter_test/flutter_test.dart';

import 'api/use_case_api_tests.dart';
import 'mothers/use_case_mother.dart';

void main() {
  group('Remote, Auth, Leaderboard & Level Use Cases', () {
    test('should_register_and_persist_session_when_credentials_are_valid', () async {
      // Given
      final api = AuthSessionUseCasesApiTest();
      api.given_empty_session_store();

      // When
      await api.when_registering_with(UseCaseMother.registrationCredentials());

      // Then
      api.then_username_is_saved();
      api.then_session_is_returned_and_persisted(
        expectedUserId: 'user-reg',
        expectedAccessToken: 'jwt-register',
      );
    });

    // FR-054 / UC-051
    for (final (condition, username) in [
      ('blank', '   '),
      ('too_short', 'ab'),
      ('too_long', 'abcdefghijklmnopqrstu'),
      ('non_ascii', '\u212Aate'),
      ('punctuated', 'hexa-player'),
    ]) {
      test('should_reject_registration_when_username_is_$condition', () async {
        // Given
        final api = AuthSessionUseCasesApiTest();
        api.given_empty_session_store();

        // When
        await api.when_registering_with(
          UseCaseMother.registrationCredentials(username: username),
        );

        // Then
        api.then_invalid_username_leaves_session_empty();
      });
    }

    test('should_login_and_persist_session_when_credentials_are_valid', () async {
      // Given
      final api = AuthSessionUseCasesApiTest();
      api.given_empty_session_store();

      // When
      await api.when_logging_in_with(UseCaseMother.validCredentials());

      // Then
      api.then_session_is_returned_and_persisted(
        expectedUserId: 'user-login',
        expectedAccessToken: 'jwt-login',
      );
    });

    test('should_throw_argument_error_when_auth_credentials_are_blank', () async {
      // Given
      final api = AuthSessionUseCasesApiTest();
      api.given_empty_session_store();

      // When
      await api.when_logging_in_with(UseCaseMother.blankEmailCredentials());
      await api.when_logging_in_with(UseCaseMother.blankPasswordCredentials());

      // Then
      api.then_argument_error_is_thrown();
    });

    test('should_sync_progress_with_token_when_session_is_active', () async {
      // Given
      final api = RemoteProgressUseCasesApiTest();
      await api.given_active_session(
        session: UseCaseMother.activeSession(
          userId: 'u1',
          email: 'dev@hexablock.app',
          accessToken: 'jwt-sync',
        ),
      );

      // When
      await api.when_syncing_progress(
        UseCaseMother.progress(gameId: 'hexa-lines', bestScore: 910),
      );

      // Then
      api.then_progress_synced_to_remote_gateway(
        expectedToken: 'jwt-sync',
        expectedBestScore: 910,
      );
    });

    test('should_skip_sync_gracefully_when_syncing_progress_without_session', () async {
      // Given
      final api = RemoteProgressUseCasesApiTest();
      api.given_guest_session();

      // When
      await api.when_syncing_progress(
        UseCaseMother.progress(gameId: 'hexa-lines', bestScore: 10),
      );

      // Then
      api.then_guest_sync_skips_gracefully();
    });

    test('should_fetch_leaderboard_filtered_by_game_and_level_when_querying', () async {
      // Given
      final api = LeaderboardUseCasesApiTest();
      api.given_leaderboard_gateway();

      // When
      await api.when_querying_leaderboard(
        UseCaseMother.leaderboardQuery(gameId: 'hexa-fit', levelId: 'fit-03'),
      );

      // Then
      api.then_leaderboard_entries_are_returned(
        expectedGameId: 'hexa-fit',
        expectedLevelId: 'fit-03',
        expectedTopScore: 1500,
      );
    });

    test('should_submit_score_with_token_when_session_is_active', () async {
      // Given
      final api = LeaderboardUseCasesApiTest();
      await api.given_authenticated_session(
        session: UseCaseMother.activeSession(
          userId: 'u1',
          email: 'dev@hexablock.app',
          accessToken: 'jwt-score',
        ),
      );

      // When
      await api.when_submitting_score(
        UseCaseMother.scoreSubmission(gameId: 'hexa-merge', score: 2048),
      );

      // Then
      api.then_score_was_submitted_with_token(
        expectedToken: 'jwt-score',
        expectedGameId: 'hexa-merge',
        expectedScore: 2048,
      );
    });

    test('should_fetch_typed_level_definition_when_calling_get_level_use_case', () async {
      // Given
      final api = LevelUseCasesApiTest();
      api.given_levels([
        UseCaseMother.level(
          gameId: 'hexa-fit',
          levelId: 'fit-01',
          radius: 2,
          pieces: const ['piece_a', 'piece_b'],
          goals: const {'targetMoves': 10},
        ),
      ]);

      // When
      await api.when_getting_level(
        UseCaseMother.levelQuery(gameId: 'hexa-fit', levelId: 'fit-01'),
      );

      // Then
      api.then_fetched_level_matches(
        expectedGameId: 'hexa-fit',
        expectedLevelId: 'fit-01',
        expectedPieces: const ['piece_a', 'piece_b'],
      );
    });
  });
}
