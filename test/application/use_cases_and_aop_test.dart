import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_frontend/application/i_use_case.dart';
import 'package:hexablock_frontend/application/ports/i_logger.dart';
import 'package:hexablock_frontend/application/ports/i_progress_repository.dart';
import 'package:hexablock_frontend/application/use_cases/apply_move_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/redo_move_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/save_progress_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/start_game_use_case.dart';
import 'package:hexablock_frontend/application/use_cases/undo_move_use_case.dart';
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
import 'package:hexablock_frontend/infrastructure/aop/tracing_use_case_decorator.dart';

final class _FakePieceSource implements IPieceSource<String> {
  @override
  bool hasRemaining() => true;

  @override
  List<String> nextBatch() => const ['A'];
}

final class _FakeRules implements IGameRules<String, HexCoord, int> {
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
  GameStatus evaluateEnd(HexBoard<String> board, int state) => GameStatus.playing;
}

final class _FakeScoring implements IScoringPolicy<int> {
  @override
  int applyScore(int state, RuleResolution<int> resolution) => state;
}

final class _FakeProgressModel implements IProgressModel<int> {
  @override
  PlayerProgress evaluateProgress(GameSession<int> session) =>
      PlayerProgress(gameId: 'fake', bestScore: session.state);
}

final class _FakeFactory
    implements IGameFactory<String, HexCoord, int, String> {
  @override
  HexBoard<String> createBoard({
    LevelDefinition<String>? level,
    IRandomSeeded? rng,
  }) =>
      HexBoard<String>.empty(BoardShape.hexagon(1));

  @override
  IPieceSource<String> createPieceSource({
    LevelDefinition<String>? level,
    IRandomSeeded? rng,
  }) =>
      _FakePieceSource();

  @override
  IGameRules<String, HexCoord, int> createRules(
    IPieceSource<String> source,
  ) =>
      _FakeRules();

  @override
  IScoringPolicy<int> createScoringPolicy() => _FakeScoring();

  @override
  IProgressModel<int> createProgressModel() => _FakeProgressModel();

  @override
  IUndoPolicy createUndoPolicy() => const UnlimitedUndoPolicy();

  @override
  int createInitialState({
    LevelDefinition<String>? level,
    IPieceSource<String>? source,
  }) =>
      0;
}

final class _InMemoryProgressRepo implements IProgressRepository {
  final Map<String, PlayerProgress> stored = {};

  @override
  Future<PlayerProgress?> findByGame(String gameId) async => stored[gameId];

  @override
  Future<void> save(PlayerProgress progress) async {
    stored[progress.gameId] = progress;
  }
}

final class _MemoryLogger implements ILogger {
  final List<String> infoMessages = [];
  final List<String> errorMessages = [];

  @override
  void info(String message) => infoMessages.add(message);

  @override
  void error(String message, [Object? error]) =>
      errorMessages.add('$message: $error');
}

final class _FailingUseCase implements IUseCase<NoParams, void> {
  @override
  Future<void> execute(NoParams request) async {
    throw StateError('boom');
  }
}

void main() {
  group('Application Use Cases & TracingUseCaseDecorator', () {
    test('should_wire_engine_and_history_when_starting_game', () async {
      // Arrange
      final startGame = StartGameUseCase<String, HexCoord, int, String>(
        factory: _FakeFactory(),
      );

      // Act
      final started = await startGame.execute(
        const StartGameRequest(gameId: 'fake', seed: 7),
      );

      // Assert
      expect(started.engine.session.state, 0);
      expect(started.engine.board.cellCount, 7);
      expect(started.history.canUndo, isFalse);
    });

    test('should_undo_and_redo_move_when_apply_move_runs_through_history', () async {
      // Arrange
      final startGame = StartGameUseCase<String, HexCoord, int, String>(
        factory: _FakeFactory(),
      );
      final started = await startGame.execute(
        const StartGameRequest(gameId: 'fake'),
      );
      final applyMove = ApplyMoveUseCase<String, HexCoord, int>(
        engine: started.engine,
        history: started.history,
      );
      final undoMove = UndoMoveUseCase<int>(history: started.history);
      final redoMove = RedoMoveUseCase<int>(history: started.history);

      // Act
      final applied = await applyMove.execute(const HexCoord(0, 0));
      await undoMove.execute(const NoParams());
      final stateAfterUndo = started.engine.session.state;
      final redone = await redoMove.execute(const NoParams());

      // Assert
      expect(applied.accepted, isTrue);
      expect(stateAfterUndo, 0);
      expect(redone.accepted, isTrue);
      expect(started.engine.session.state, 5);
      expect(started.engine.board.getContent(const HexCoord(0, 0)), 'tile');
    });

    test('should_log_execution_and_timing_when_decorated_with_tracing_aop', () async {
      // Arrange
      final repo = _InMemoryProgressRepo();
      final logger = _MemoryLogger();
      final decorated = TracingUseCaseDecorator<PlayerProgress, void>(
        inner: SaveProgressUseCase(repository: repo),
        logger: logger,
      );
      final progress = PlayerProgress(gameId: 'hexa-lines', bestScore: 250);

      // Act
      await decorated.execute(progress);

      // Assert
      expect(repo.stored['hexa-lines']?.bestScore, 250);
      expect(logger.infoMessages, hasLength(2));
      expect(logger.errorMessages, isEmpty);
    });

    test('should_log_error_and_rethrow_when_decorated_use_case_fails', () async {
      // Arrange
      final logger = _MemoryLogger();
      final decorated = TracingUseCaseDecorator<NoParams, void>(
        inner: _FailingUseCase(),
        logger: logger,
      );

      // Act & Assert
      await expectLater(
        () => decorated.execute(const NoParams()),
        throwsStateError,
      );
      expect(logger.errorMessages, hasLength(1));
    });
  });
}
