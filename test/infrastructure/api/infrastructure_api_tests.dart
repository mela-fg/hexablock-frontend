// ignore_for_file: non_constant_identifier_names

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_frontend/application/models/auth_credentials.dart';
import 'package:hexablock_frontend/application/models/auth_session.dart';
import 'package:hexablock_frontend/application/models/auth_failure.dart';
import 'package:hexablock_frontend/application/models/leaderboard_entry.dart';
import 'package:hexablock_frontend/application/models/score_submission.dart';
import 'package:hexablock_frontend/application/models/sync_result.dart';
import 'package:hexablock_frontend/application/ports/i_level_repository.dart';
import 'package:hexablock_frontend/domain/engine/player_progress.dart';
import 'package:hexablock_frontend/domain/levels/level_definition.dart';
import 'package:hexablock_frontend/domain/pieces/poly_hex_piece.dart';
import 'package:hexablock_frontend/domain/variants/hexa_fit/fit_level_catalog.dart';
import 'package:hexablock_frontend/infrastructure/api/auth_api_adapter.dart';
import 'package:hexablock_frontend/infrastructure/api/leaderboard_api_adapter.dart';
import 'package:hexablock_frontend/infrastructure/api/level_api_adapter.dart';
import 'package:hexablock_frontend/infrastructure/api/progress_sync_api_adapter.dart';
import 'package:hexablock_frontend/infrastructure/levels/local_fit_level_repository.dart';
import 'package:hexablock_frontend/infrastructure/network/api_exception.dart';
import 'package:hexablock_frontend/infrastructure/network/http_client_driver.dart';
import 'package:hexablock_frontend/infrastructure/storage/session_local_adapter.dart';
import 'package:hexablock_frontend/infrastructure/storage/shared_preferences_level_cache_store.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../mothers/infrastructure_mother.dart';

/// Test API for [SessionLocalAdapter].
final class SessionLocalAdapterApiTest {
  late SessionLocalAdapter _adapter;
  AuthSession? _readSession;

  void given_mock_preferences([Map<String, Object> initialValues = const {}]) {
    SharedPreferences.setMockInitialValues(initialValues);
    _adapter = SessionLocalAdapter(
      preferences: SharedPreferences.getInstance(),
    );
  }

  void given_legacy_session() => given_mock_preferences({
        SessionLocalAdapter.storageKey: InfrastructureMother.legacySessionJson(),
      });

  Future<void> when_saving_and_reading_session(AuthSession session) async {
    await _adapter.saveSession(session);
    _readSession = await _adapter.getSession();
  }

  Future<void> when_clearing_and_reading_session(AuthSession session) async {
    await _adapter.saveSession(session);
    await _adapter.clearSession();
    _readSession = await _adapter.getSession();
  }

  Future<void> when_reading_session() async {
    _readSession = await _adapter.getSession();
  }

  void then_session_matches(AuthSession expected) {
    expect(_readSession, isNotNull);
    expect(_readSession!.userId, expected.userId);
    expect(_readSession!.email, expected.email);
    expect(_readSession!.username, expected.username);
    expect(_readSession!.accessToken, expected.accessToken);
  }

  void then_session_is_null() {
    expect(_readSession, isNull);
  }
}

/// Test API for [AuthApiAdapter] backed by an in-memory [MockClient].
final class AuthApiAdapterApiTest {
  late AuthApiAdapter _adapter;
  http.Request? _capturedRequest;
  AuthSession? _session;
  Object? _thrownError;

  void given_auth_server_response({
    required int statusCode,
    required String body,
  }) {
    final client = MockClient((request) async {
      _capturedRequest = request;
      return http.Response(body, statusCode);
    });
    _adapter = AuthApiAdapter(
      httpClient: HttpClientDriver(
        baseUrl: InfrastructureMother.baseUrl,
        client: client,
      ),
    );
  }

  Future<void> when_registering(RegistrationCredentials credentials) async {
    try {
      _session = await _adapter.register(credentials);
    } catch (error) {
      _thrownError = error;
    }
  }

  Future<void> when_logging_in(AuthCredentials credentials) async {
    try {
      _session = await _adapter.login(credentials);
    } catch (error) {
      _thrownError = error;
    }
  }

  void then_request_posted_to(String expectedPath, AuthCredentials expected) {
    expect(_capturedRequest, isNotNull);
    expect(_capturedRequest!.method, 'POST');
    expect(_capturedRequest!.url.path, expectedPath);
    final decoded = jsonDecode(_capturedRequest!.body) as Map<String, dynamic>;
    expect(decoded['email'], expected.email);
    expect(decoded['password'], expected.password);
    if (expected is RegistrationCredentials) {
      expect(decoded['username'], expected.username);
    } else {
      expect(decoded, isNot(contains('username')));
    }
  }

  void then_authenticated_session_matches({
    required String userId,
    required String email,
    required String accessToken,
  }) {
    expect(_thrownError, isNull);
    expect(_session, isNotNull);
    expect(_session!.userId, userId);
    expect(_session!.email, email);
    expect(_session!.username, 'player_01');
    expect(_session!.accessToken, accessToken);
  }

  void then_auth_failure_is(AuthFailure expected) {
    expect(_thrownError, expected);
    expect(_session, isNull);
  }

  void then_api_exception_was_thrown({
    required int expectedStatusCode,
    required String expectedMessage,
  }) {
    expect(_thrownError, isA<ApiException>());
    final exception = _thrownError! as ApiException;
    expect(exception.statusCode, expectedStatusCode);
    expect(exception.message, expectedMessage);
  }
}

/// Test API for [ProgressSyncApiAdapter].
final class ProgressSyncApiAdapterApiTest {
  late ProgressSyncApiAdapter _adapter;
  http.Request? _capturedRequest;
  SyncResult? _syncResult;
  PlayerProgress? _fetchedProgress;

  void given_progress_server_response({
    required int statusCode,
    required String body,
  }) {
    final client = MockClient((request) async {
      _capturedRequest = request;
      return http.Response(body, statusCode);
    });
    _adapter = ProgressSyncApiAdapter(
      httpClient: HttpClientDriver(
        baseUrl: InfrastructureMother.baseUrl,
        client: client,
      ),
    );
  }

  Future<void> when_upserting_progress(
    PlayerProgress progress,
    String accessToken,
  ) async {
    _syncResult = await _adapter.upsert(progress, accessToken);
  }

  Future<void> when_fetching_progress(String gameId, String accessToken) async {
    _fetchedProgress = await _adapter.fetch(gameId, accessToken);
  }

  void then_upsert_sent_bearer_token_and_succeeded(String expectedToken) {
    expect(_capturedRequest, isNotNull);
    expect(_capturedRequest!.method, 'PUT');
    expect(_capturedRequest!.url.path, '/progress');
    expect(_capturedRequest!.headers['Authorization'], 'Bearer $expectedToken');
    expect(_syncResult, isNotNull);
    expect(_syncResult!.synced, isTrue);
    expect(_syncResult!.errorMessage, isNull);
  }

  void then_upsert_returned_failure_with_message(String expectedMessage) {
    expect(_syncResult, isNotNull);
    expect(_syncResult!.synced, isFalse);
    expect(_syncResult!.errorMessage, expectedMessage);
  }

  void then_fetched_progress_matches({
    required String gameId,
    required int bestScore,
    required Set<String> completedLevels,
    required Map<String, int> starsByLevel,
  }) {
    expect(_capturedRequest!.method, 'GET');
    expect(_capturedRequest!.url.queryParameters['gameId'], gameId);
    expect(_fetchedProgress, isNotNull);
    expect(_fetchedProgress!.gameId, gameId);
    expect(_fetchedProgress!.bestScore, bestScore);
    expect(_fetchedProgress!.completedLevels, completedLevels);
    expect(_fetchedProgress!.starsByLevel, starsByLevel);
  }

  void then_fetched_progress_is_null() {
    expect(_fetchedProgress, isNull);
  }
}

/// Test API for [LeaderboardApiAdapter].
final class LeaderboardApiAdapterApiTest {
  late LeaderboardApiAdapter _adapter;
  http.Request? _capturedRequest;
  List<LeaderboardEntry>? _entries;

  void given_leaderboard_server_response({
    required int statusCode,
    required String body,
  }) {
    final client = MockClient((request) async {
      _capturedRequest = request;
      return http.Response(body, statusCode);
    });
    _adapter = LeaderboardApiAdapter(
      httpClient: HttpClientDriver(
        baseUrl: InfrastructureMother.baseUrl,
        client: client,
      ),
    );
  }

  Future<void> when_fetching_top_scores({
    required String gameId,
    String? levelId,
  }) async {
    _entries = await _adapter.getTop(gameId: gameId, levelId: levelId);
  }

  Future<void> when_submitting_score(
    ScoreSubmission submission,
    String accessToken,
  ) async {
    await _adapter.submitScore(submission, accessToken);
  }

  void then_ranked_entries_are_returned({
    required String expectedGameId,
    required String? expectedLevelId,
  }) {
    expect(_capturedRequest!.method, 'GET');
    expect(_capturedRequest!.url.path, '/leaderboard');
    expect(_capturedRequest!.url.queryParameters['gameId'], expectedGameId);
    expect(_capturedRequest!.url.queryParameters['levelId'], expectedLevelId);
    expect(_entries, hasLength(2));
    expect(_entries![0].rank, 1);
    expect(_entries![0].userId, 'user-top');
    expect(_entries![0].username, 'neon_top');
    expect(_entries![0].score, 3200);
    expect(_entries![1].rank, 2);
    expect(_entries![1].username, 'neon_ace');
    expect(_entries![1].score, 2800);
  }

  void then_score_submission_posted_with_bearer_and_optional_level({
    required String expectedToken,
    required bool expectsLevelIdKey,
  }) {
    expect(_capturedRequest!.method, 'POST');
    expect(_capturedRequest!.url.path, '/leaderboard');
    expect(_capturedRequest!.headers['Authorization'], 'Bearer $expectedToken');
    final body = jsonDecode(_capturedRequest!.body) as Map<String, dynamic>;
    expect(body.containsKey('levelId'), expectsLevelIdKey);
  }
}

/// Test API for [LevelApiAdapter] covering dynamic parsing, versioned caching,
/// and offline local fallback.
final class LevelApiAdapterApiTest {
  late LevelApiAdapter<PolyHexPiece> _adapter;
  final List<http.Request> _capturedRequests = [];
  List<LevelDefinition<PolyHexPiece>>? _listedLevels;
  LevelDefinition<PolyHexPiece>? _singleLevel;

  void given_level_server_handler(
    Future<http.Response> Function(http.Request request) handler, {
    bool withLocalFallback = false,
  }) {
    _capturedRequests.clear();
    final client = MockClient((request) async {
      _capturedRequests.add(request);
      return handler(request);
    });
    final ILevelRepository<PolyHexPiece>? fallback =
        withLocalFallback ? LocalFitLevelRepository() : null;
    _adapter = LevelApiAdapter<PolyHexPiece>(
      httpClient: HttpClientDriver(
        baseUrl: InfrastructureMother.baseUrl,
        client: client,
      ),
      parser: FitLevelCatalog.fromJson,
      fallbackRepository: fallback,
    );
  }

  Future<void> when_listing_levels(String gameId) async {
    _listedLevels = await _adapter.listByGame(gameId);
  }

  Future<void> when_fetching_level(String gameId, String levelId) async {
    _singleLevel = await _adapter.get(gameId, levelId);
  }

  void then_remote_levels_were_parsed_and_cached({
    required String expectedLevelId,
    required int expectedVersion,
    required int expectedParSeconds,
  }) {
    expect(_listedLevels, hasLength(1));
    expect(_listedLevels!.first.levelId, expectedLevelId);
    expect(_listedLevels!.first.goals['parSeconds'], expectedParSeconds);
    expect(_adapter.cachedVersion('hexa-fit', expectedLevelId), expectedVersion);
  }

  void then_single_level_has_version_and_par_seconds({
    required String expectedLevelId,
    required int expectedVersion,
    required int expectedParSeconds,
  }) {
    expect(_singleLevel, isNotNull);
    expect(_singleLevel!.levelId, expectedLevelId);
    expect(_singleLevel!.goals['parSeconds'], expectedParSeconds);
    expect(_adapter.cachedVersion('hexa-fit', expectedLevelId), expectedVersion);
  }

  void then_fallback_local_catalog_was_returned(int expectedCount) {
    expect(_listedLevels, hasLength(expectedCount));
  }
}

/// Test API verifying offline-first persistent level refresh across restarts
/// (`SharedPreferencesLevelCacheStore` + `LevelApiAdapter`).
final class OfflineFirstLevelSyncApiTest {
  late SharedPreferencesLevelCacheStore _cacheStore;
  late LevelApiAdapter<PolyHexPiece> _adapter;
  bool? _lastRefreshChanged;
  List<LevelDefinition<PolyHexPiece>>? _loadedLevels;

  void given_persistent_cache_with_server(
    Future<http.Response> Function(http.Request request) handler, {
    bool resetPreferences = true,
  }) {
    if (resetPreferences) {
      SharedPreferences.setMockInitialValues(const {});
    }
    _cacheStore = SharedPreferencesLevelCacheStore(
      preferences: SharedPreferences.getInstance(),
    );
    _adapter = LevelApiAdapter<PolyHexPiece>(
      httpClient: HttpClientDriver(
        baseUrl: InfrastructureMother.baseUrl,
        client: MockClient(handler),
      ),
      parser: FitLevelCatalog.fromJson,
      cacheStore: _cacheStore,
      fallbackRepository: LocalFitLevelRepository(),
    );
  }

  Future<void> when_refreshing_and_listing(String gameId) async {
    _lastRefreshChanged = await _adapter.refresh(gameId);
    _loadedLevels = await _adapter.listByGame(gameId);
  }

  void then_refresh_result_and_level_par_seconds_match({
    required bool expectedRefreshed,
    required int expectedCount,
    required int expectedFirstParSeconds,
  }) {
    expect(_lastRefreshChanged, expectedRefreshed);
    expect(_loadedLevels, hasLength(expectedCount));
    expect(_loadedLevels!.first.goals['parSeconds'], expectedFirstParSeconds);
  }
}
