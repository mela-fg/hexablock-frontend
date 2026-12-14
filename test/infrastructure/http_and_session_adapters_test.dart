import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_frontend/application/models/auth_failure.dart';
import 'package:hexablock_frontend/infrastructure/storage/session_local_adapter.dart';
import 'package:http/http.dart' as http;

import 'api/infrastructure_api_tests.dart';
import 'mothers/infrastructure_mother.dart';

void main() {
  group('SessionLocalAdapter', () {
    test('should_persist_and_restore_auth_session_when_saved_locally', () async {
      // Given
      final api = SessionLocalAdapterApiTest();
      final session = InfrastructureMother.session();
      api.given_mock_preferences();

      // When
      await api.when_saving_and_reading_session(session);

      // Then
      api.then_session_matches(session);
    });

    test('should_return_null_when_session_is_cleared_or_corrupt', () async {
      // Given
      final api = SessionLocalAdapterApiTest();
      final session = InfrastructureMother.session();
      api.given_mock_preferences();

      // When
      await api.when_clearing_and_reading_session(session);

      // Then
      api.then_session_is_null();

      // Given
      api.given_mock_preferences({
        SessionLocalAdapter.storageKey: '{not-valid-json',
      });

      // When
      await api.when_reading_session();

      // Then
      api.then_session_is_null();
    });
  });

  // FR-054 / UC-051
  test('should_keep_session_when_legacy_storage_omits_username', () async {
    // Given
    final api = SessionLocalAdapterApiTest();
    api.given_legacy_session();

    // When
    await api.when_reading_session();

    // Then
    api.then_session_matches(InfrastructureMother.session(username: null));
  });

  group('AuthApiAdapter', () {
    test('should_parse_session_when_register_endpoint_returns_201', () async {
      // Given
      final api = AuthApiAdapterApiTest();
      final credentials = InfrastructureMother.registrationCredentials();
      api.given_auth_server_response(
        statusCode: 201,
        body: InfrastructureMother.envelopeJson(
          success: true,
          data: InfrastructureMother.authSessionPayload(),
          message: 'User registered successfully',
        ),
      );

      // When
      await api.when_registering(credentials);

      // Then
      api.then_request_posted_to('/auth/register', credentials);
      api.then_authenticated_session_matches(
        userId: 'user-42',
        email: 'player@hexablock.test',
        accessToken: 'jwt-token-abc',
      );
    });

    // FR-054 / UC-051
    for (final (scenario, status, message, failure) in [
      ('input_is_invalid', 400, 'Invalid registration data', AuthFailure.invalidRequest),
      ('username_is_taken', 409, 'Username already registered', AuthFailure.usernameTaken),
      ('email_is_taken', 409, 'Email already registered', AuthFailure.emailTaken),
    ]) {
      test('should_return_typed_failure_when_$scenario', () async {
        // Given
        final api = AuthApiAdapterApiTest();
        api.given_auth_server_response(
          statusCode: status,
          body: InfrastructureMother.envelopeJson(success: false, data: null, message: message),
        );

        // When
        await api.when_registering(InfrastructureMother.registrationCredentials());

        // Then
        api.then_auth_failure_is(failure);
      });
    }

    test('should_throw_api_exception_when_login_credentials_are_rejected', () async {
      // Given
      final api = AuthApiAdapterApiTest();
      final credentials = InfrastructureMother.credentials();
      api.given_auth_server_response(
        statusCode: 401,
        body: InfrastructureMother.envelopeJson(
          success: false,
          data: null,
          message: 'Invalid credentials',
        ),
      );

      // When
      await api.when_logging_in(credentials);

      // Then
      api.then_request_posted_to('/auth/login', credentials);
      api.then_api_exception_was_thrown(
        expectedStatusCode: 401,
        expectedMessage: 'Invalid credentials',
      );
    });
  });

  group('ProgressSyncApiAdapter', () {
    test('should_upsert_progress_with_bearer_token_when_server_succeeds', () async {
      // Given
      final api = ProgressSyncApiAdapterApiTest();
      final progress = InfrastructureMother.progress();
      api.given_progress_server_response(
        statusCode: 200,
        body: InfrastructureMother.envelopeJson(
          success: true,
          data: InfrastructureMother.progressPayload(),
          message: 'Progress saved',
        ),
      );

      // When
      await api.when_upserting_progress(progress, 'jwt-token-abc');

      // Then
      api.then_upsert_sent_bearer_token_and_succeeded('jwt-token-abc');
    });

    test('should_return_unsynced_result_when_progress_upsert_fails', () async {
      // Given
      final api = ProgressSyncApiAdapterApiTest();
      final progress = InfrastructureMother.progress();
      api.given_progress_server_response(
        statusCode: 401,
        body: InfrastructureMother.envelopeJson(
          success: false,
          data: null,
          message: 'Unauthorized',
        ),
      );

      // When
      await api.when_upserting_progress(progress, 'expired-token');

      // Then
      api.then_upsert_returned_failure_with_message('Unauthorized');
    });

    test('should_fetch_progress_and_handle_null_record_when_querying_by_game', () async {
      // Given
      final api = ProgressSyncApiAdapterApiTest();
      api.given_progress_server_response(
        statusCode: 200,
        body: InfrastructureMother.envelopeJson(
          success: true,
          data: InfrastructureMother.progressPayload(),
          message: 'Progress found',
        ),
      );

      // When
      await api.when_fetching_progress('hexa-fit', 'jwt-token-abc');

      // Then
      api.then_fetched_progress_matches(
        gameId: 'hexa-fit',
        bestScore: 1500,
        completedLevels: const {'fit-01', 'fit-02'},
        starsByLevel: const {'fit-01': 3, 'fit-02': 2},
      );

      // Given
      api.given_progress_server_response(
        statusCode: 200,
        body: InfrastructureMother.envelopeJson(
          success: true,
          data: null,
          message: 'No progress found',
        ),
      );

      // When
      await api.when_fetching_progress('hexa-merge', 'jwt-token-abc');

      // Then
      api.then_fetched_progress_is_null();
    });
  });

  group('LeaderboardApiAdapter', () {
    test('should_map_sorted_scores_to_ranked_entries_when_fetching_leaderboard', () async {
      // Given
      final api = LeaderboardApiAdapterApiTest();
      api.given_leaderboard_server_response(
        statusCode: 200,
        body: InfrastructureMother.envelopeJson(
          success: true,
          data: InfrastructureMother.leaderboardPayload(),
          message: 'Leaderboard retrieved',
        ),
      );

      // When
      await api.when_fetching_top_scores(gameId: 'hexa-fit', levelId: 'fit-01');

      // Then
      api.then_ranked_entries_are_returned(
        expectedGameId: 'hexa-fit',
        expectedLevelId: 'fit-01',
      );
    });

    test('should_omit_null_level_id_when_submitting_endless_score', () async {
      // Given
      final api = LeaderboardApiAdapterApiTest();
      final submission = InfrastructureMother.scoreSubmission(
        gameId: 'hexa-lines',
        score: 2400,
      );
      api.given_leaderboard_server_response(
        statusCode: 201,
        body: InfrastructureMother.envelopeJson(
          success: true,
          data: {'id': 'score-99'},
          message: 'Score submitted',
        ),
      );

      // When
      await api.when_submitting_score(submission, 'jwt-token-abc');

      // Then
      api.then_score_submission_posted_with_bearer_and_optional_level(
        expectedToken: 'jwt-token-abc',
        expectsLevelIdKey: false,
      );
    });
  });

  group('LevelApiAdapter', () {
    test('should_parse_remote_levels_and_refresh_cache_when_version_increases', () async {
      // Given
      final api = LevelApiAdapterApiTest();
      var currentVersion = 1;
      var currentParSeconds = 30;
      api.given_level_server_handler((request) async {
        if (request.url.path == '/levels') {
          return http.Response(
            InfrastructureMother.envelopeJson(
              success: true,
              data: [
                InfrastructureMother.fitLevelRecordPayload(
                  version: currentVersion,
                  parSecondsOverride: currentParSeconds,
                ),
              ],
              message: 'Levels retrieved',
            ),
            200,
          );
        }
        return http.Response(
          InfrastructureMother.envelopeJson(
            success: true,
            data: InfrastructureMother.fitLevelRecordPayload(
              version: currentVersion,
              parSecondsOverride: currentParSeconds,
            ),
            message: 'Level retrieved',
          ),
          200,
        );
      });

      // When
      await api.when_listing_levels('hexa-fit');

      // Then
      api.then_remote_levels_were_parsed_and_cached(
        expectedLevelId: 'fit-01',
        expectedVersion: 1,
        expectedParSeconds: 30,
      );

      // When (newer version arrives from backend)
      currentVersion = 2;
      currentParSeconds = 45;
      await api.when_fetching_level('hexa-fit', 'fit-01');

      // Then
      api.then_single_level_has_version_and_par_seconds(
        expectedLevelId: 'fit-01',
        expectedVersion: 2,
        expectedParSeconds: 45,
      );
    });

    test('should_fall_back_to_local_levels_when_remote_catalog_is_unavailable', () async {
      // Given
      final api = LevelApiAdapterApiTest();
      api.given_level_server_handler(
        (_) async => http.Response(
          InfrastructureMother.envelopeJson(
            success: false,
            data: null,
            message: 'Service unavailable',
          ),
          503,
        ),
        withLocalFallback: true,
      );

      // When
      await api.when_listing_levels('hexa-fit');

      // Then
      api.then_fallback_local_catalog_was_returned(15);
    });

    test(
      'should_persist_refreshed_levels_and_serve_last_updated_catalog_when_offline',
      () async {
        // Given (online launch refreshes catalog to v2 with parSeconds=55)
        final api = OfflineFirstLevelSyncApiTest();
        api.given_persistent_cache_with_server(
          (_) async => http.Response(
            InfrastructureMother.envelopeJson(
              success: true,
              data: [
                InfrastructureMother.fitLevelRecordPayload(
                  version: 2,
                  parSecondsOverride: 55,
                ),
              ],
              message: 'Levels retrieved',
            ),
            200,
          ),
        );

        // When
        await api.when_refreshing_and_listing('hexa-fit');

        // Then
        api.then_refresh_result_and_level_par_seconds_match(
          expectedRefreshed: true,
          expectedCount: 1,
          expectedFirstParSeconds: 55,
        );

        // Given (subsequent offline restart with same SharedPreferences cache)
        api.given_persistent_cache_with_server(
          (_) async => http.Response('offline', 503),
          resetPreferences: false,
        );

        // When
        await api.when_refreshing_and_listing('hexa-fit');

        // Then (still serves the lastly updated persisted definition)
        api.then_refresh_result_and_level_par_seconds_match(
          expectedRefreshed: false,
          expectedCount: 1,
          expectedFirstParSeconds: 55,
        );
      },
    );

    test(
      'should_fall_back_to_bundled_levels_when_first_launch_is_offline',
      () async {
        // Given
        final api = OfflineFirstLevelSyncApiTest();
        api.given_persistent_cache_with_server(
          (_) async => http.Response('offline', 503),
        );

        // When
        await api.when_refreshing_and_listing('hexa-fit');

        // Then
        api.then_refresh_result_and_level_par_seconds_match(
          expectedRefreshed: false,
          expectedCount: 15,
          expectedFirstParSeconds: 30,
        );
      },
    );
  });
}
