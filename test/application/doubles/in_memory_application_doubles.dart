import 'package:hexablock_frontend/application/i_use_case.dart';
import 'package:hexablock_frontend/application/models/auth_credentials.dart';
import 'package:hexablock_frontend/application/models/auth_session.dart';
import 'package:hexablock_frontend/application/models/leaderboard_entry.dart';
import 'package:hexablock_frontend/application/models/score_submission.dart';
import 'package:hexablock_frontend/application/models/sync_result.dart';
import 'package:hexablock_frontend/application/ports/i_audio_service.dart';
import 'package:hexablock_frontend/application/ports/i_auth_gateway.dart';
import 'package:hexablock_frontend/application/ports/i_leaderboard_gateway.dart';
import 'package:hexablock_frontend/application/ports/i_level_cache_store.dart';
import 'package:hexablock_frontend/application/ports/i_level_repository.dart';
import 'package:hexablock_frontend/application/ports/i_logger.dart';
import 'package:hexablock_frontend/application/ports/i_progress_repository.dart';
import 'package:hexablock_frontend/application/ports/i_progress_sync_gateway.dart';
import 'package:hexablock_frontend/application/ports/i_session_store.dart';
import 'package:hexablock_frontend/domain/board/hex_board.dart';
import 'package:hexablock_frontend/domain/commands/undo_policies.dart';
import 'package:hexablock_frontend/domain/contracts/i_game_factory.dart';
import 'package:hexablock_frontend/domain/contracts/i_game_rules.dart';
import 'package:hexablock_frontend/domain/contracts/i_piece_source.dart';
import 'package:hexablock_frontend/domain/contracts/i_progress_model.dart';
import 'package:hexablock_frontend/domain/contracts/i_random_seeded.dart';
import 'package:hexablock_frontend/domain/contracts/i_scoring_policy.dart';
import 'package:hexablock_frontend/domain/contracts/i_undo_policy.dart';
import 'package:hexablock_frontend/domain/engine/game_session.dart';
import 'package:hexablock_frontend/domain/engine/game_status.dart';
import 'package:hexablock_frontend/domain/engine/player_progress.dart';
import 'package:hexablock_frontend/domain/engine/rule_resolution.dart';
import 'package:hexablock_frontend/domain/geometry/board_shape.dart';
import 'package:hexablock_frontend/domain/geometry/hex_coord.dart';
import 'package:hexablock_frontend/domain/levels/level_definition.dart';

/// Isolated in-memory [IProgressRepository] fake replacing `SharedPreferences`.
final class InMemoryProgressRepository implements IProgressRepository {
  final Map<String, PlayerProgress> _store = {};

  PlayerProgress? peek(String gameId) => _store[gameId];

  @override
  Future<PlayerProgress?> findByGame(String gameId) async => _store[gameId];

  @override
  Future<void> save(PlayerProgress progress) async {
    _store[progress.gameId] = progress;
  }
}

/// Isolated in-memory [ISessionStore] fake replacing persistent token storage.
final class InMemorySessionStore implements ISessionStore {
  AuthSession? _current;

  AuthSession? get current => _current;

  @override
  Future<void> clearSession() async {
    _current = null;
  }

  @override
  Future<AuthSession?> getSession() async => _current;

  @override
  Future<void> saveSession(AuthSession session) async {
    _current = session;
  }
}

/// Out-of-process HTTP boundary fake for [IAuthGateway].
final class FakeAuthGateway implements IAuthGateway {
  @override
  Future<AuthSession> register(RegistrationCredentials credentials) async {
    return AuthSession(
      userId: 'user-reg',
      email: credentials.email,
      accessToken: 'jwt-register',
      username: credentials.username,
    );
  }

  @override
  Future<AuthSession> login(AuthCredentials credentials) async {
    return AuthSession(
      userId: 'user-login',
      email: credentials.email,
      accessToken: 'jwt-login',
      username: 'player_01',
    );
  }
}

/// Out-of-process HTTP boundary fake for [IProgressSyncGateway].
final class FakeProgressSyncGateway implements IProgressSyncGateway {
  PlayerProgress? remoteProgress;
  String? lastAccessToken;
  int fetchCallCount = 0;
  int upsertCallCount = 0;

  @override
  Future<PlayerProgress?> fetch(String gameId, String accessToken) async {
    fetchCallCount++;
    lastAccessToken = accessToken;
    return remoteProgress;
  }

  @override
  Future<SyncResult> upsert(
    PlayerProgress progress,
    String accessToken,
  ) async {
    upsertCallCount++;
    remoteProgress = progress;
    lastAccessToken = accessToken;
    return SyncResult(
      synced: true,
      syncedAt: DateTime.utc(2026, 12, 12, 10, 45),
    );
  }
}

/// Out-of-process HTTP boundary fake for [ILeaderboardGateway].
final class FakeLeaderboardGateway implements ILeaderboardGateway {
  final List<LeaderboardEntry> seededEntries = [];
  String? lastQueryGameId;
  String? lastQueryLevelId;
  ScoreSubmission? lastSubmission;
  String? lastAccessToken;

  @override
  Future<List<LeaderboardEntry>> getTop({
    required String gameId,
    String? levelId,
  }) async {
    lastQueryGameId = gameId;
    lastQueryLevelId = levelId;
    if (seededEntries.isNotEmpty) {
      return seededEntries
          .where(
            (e) =>
                e.gameId == gameId &&
                (levelId == null || e.levelId == levelId),
          )
          .toList();
    }
    return [
      LeaderboardEntry(
        rank: 1,
        userId: 'u1',
        username: 'Player1',
        gameId: gameId,
        score: 1500,
        levelId: levelId,
      ),
    ];
  }

  @override
  Future<void> submitScore(
    ScoreSubmission submission,
    String accessToken,
  ) async {
    lastSubmission = submission;
    lastAccessToken = accessToken;
  }
}

/// Isolated in-memory [ILevelCacheStore] fake replacing `SharedPreferences`.
final class InMemoryLevelCacheStore implements ILevelCacheStore {
  final Map<String, List<Map<String, dynamic>>> _catalogs = {};

  @override
  Future<List<Map<String, dynamic>>?> readCatalog(String gameId) async {
    final items = _catalogs[gameId];
    return items == null ? null : List<Map<String, dynamic>>.of(items);
  }

  @override
  Future<void> writeCatalog(
    String gameId,
    List<Map<String, dynamic>> records,
  ) async {
    _catalogs[gameId] = List<Map<String, dynamic>>.of(records);
  }
}

/// Isolated in-memory [ILevelRepository] fake replacing JSON asset / HTTP loading.
final class InMemoryLevelRepository<TPiece>
    implements ILevelRepository<TPiece> {
  InMemoryLevelRepository([Iterable<LevelDefinition<TPiece>> initial = const []])
      : _items = List<LevelDefinition<TPiece>>.of(initial);

  final List<LevelDefinition<TPiece>> _items;

  void put(LevelDefinition<TPiece> level) {
    _items.removeWhere(
      (e) => e.gameId == level.gameId && e.levelId == level.levelId,
    );
    _items.add(level);
  }

  @override
  Future<LevelDefinition<TPiece>> get(String gameId, String levelId) async {
    return _items.firstWhere(
      (e) => e.gameId == gameId && e.levelId == levelId,
    );
  }

  @override
  Future<List<LevelDefinition<TPiece>>> listByGame(String gameId) async {
    return _items.where((e) => e.gameId == gameId).toList();
  }
}

/// Isolated in-memory [ILogger] fake replacing `debugPrint` console output.
final class InMemoryLogger implements ILogger {
  final List<String> infoMessages = [];
  final List<String> errorMessages = [];

  @override
  void info(String message) => infoMessages.add(message);

  @override
  void error(String message, [Object? error]) =>
      errorMessages.add('$message: $error');
}

/// Isolated in-memory [IAudioService] fake avoiding platform `SystemSound` channels.
final class FakeAudioService implements IAudioService {
  bool _muted = false;
  bool _musicRequested = false;
  bool _musicPlaying = false;
  int musicStartCount = 0;
  int musicStopCount = 0;
  final List<String> playedEffects = [];

  @override
  bool get isMuted => _muted;

  @override
  bool get isMusicPlaying => _musicPlaying;

  @override
  Future<void> setMuted(bool muted) async {
    _muted = muted;
    if (_muted) {
      _musicPlaying = false;
    } else if (_musicRequested) {
      _musicPlaying = true;
    }
  }

  @override
  Future<void> startMusic() async {
    _musicRequested = true;
    musicStartCount++;
    if (!_muted) {
      _musicPlaying = true;
    }
  }

  @override
  Future<void> stopMusic() async {
    _musicRequested = false;
    _musicPlaying = false;
    musicStopCount++;
  }

  @override
  Future<void> playEffect(String effectId) async {
    if (_muted) return;
    playedEffects.add(effectId);
  }
}

/// Failing [IUseCase] stub for testing error propagation in AOP decorators.
final class FailingUseCase implements IUseCase<NoParams, void> {
  FailingUseCase([this.message = 'boom']);

  final String message;

  @override
  Future<void> execute(NoParams request) async {
    throw StateError(message);
  }
}

/// Variant-independent fake piece source for generic Layer 2 use-case tests.
final class FakeStringPieceSource implements IPieceSource<String> {
  @override
  bool hasRemaining() => true;

  @override
  List<String> nextBatch() => const ['A'];
}

/// Variant-independent fake rules for generic Layer 2 use-case tests.
final class FakeStringRules implements IGameRules<String, HexCoord, int> {
  @override
  bool isValid(HexBoard<String> board, HexCoord move, int state) =>
      board.getCell(move)?.isEmpty ?? false;

  @override
  int apply(HexBoard<String> board, HexCoord move, int state) {
    board.setContent(move, 'tile');
    return state + 5;
  }

  @override
  RuleResolution<int> resolve(HexBoard<String> board, int state) =>
      RuleResolution<int>(nextState: state);

  @override
  GameStatus evaluateEnd(HexBoard<String> board, int state) =>
      GameStatus.playing;
}

/// Variant-independent fake scoring policy for generic Layer 2 use-case tests.
final class FakeIntScoringPolicy implements IScoringPolicy<int> {
  @override
  int applyScore(int state, RuleResolution<int> resolution) => state;
}

/// Variant-independent fake progress model for generic Layer 2 use-case tests.
final class FakeIntProgressModel implements IProgressModel<int> {
  @override
  PlayerProgress evaluateProgress(GameSession<int> session) =>
      PlayerProgress(gameId: 'fake', bestScore: session.state);
}

/// Variant-independent [IGameFactory] double proving `StartGameUseCase` &
/// `ApplyMoveUseCase` have zero coupling to concrete variants.
final class FakeVariantGameFactory
    implements IGameFactory<String, HexCoord, int, String> {
  @override
  HexBoard<String> createBoard({
    LevelDefinition<String>? level,
    IRandomSeeded? rng,
  }) =>
      HexBoard<String>.empty(level?.shape ?? BoardShape.hexagon(1));

  @override
  IPieceSource<String> createPieceSource({
    LevelDefinition<String>? level,
    IRandomSeeded? rng,
  }) =>
      FakeStringPieceSource();

  @override
  IGameRules<String, HexCoord, int> createRules(
    IPieceSource<String> source,
  ) =>
      FakeStringRules();

  @override
  IScoringPolicy<int> createScoringPolicy() => FakeIntScoringPolicy();

  @override
  IProgressModel<int> createProgressModel() => FakeIntProgressModel();

  @override
  IUndoPolicy createUndoPolicy() => const UnlimitedUndoPolicy();

  @override
  int createInitialState({
    LevelDefinition<String>? level,
    IPieceSource<String>? source,
  }) =>
      0;
}
