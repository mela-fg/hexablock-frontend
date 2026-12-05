import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/i_use_case.dart';
import '../../application/ports/i_audio_service.dart';
import '../../application/ports/i_level_repository.dart';
import '../../application/ports/i_logger.dart';
import '../../application/ports/i_progress_repository.dart';
import '../../application/use_cases/apply_move_use_case.dart';
import '../../application/use_cases/redo_move_use_case.dart';
import '../../application/use_cases/save_progress_use_case.dart';
import '../../application/use_cases/start_game_use_case.dart';
import '../../application/use_cases/undo_move_use_case.dart';
import '../../domain/board/hex_board.dart';
import '../../domain/contracts/i_game_factory.dart';
import '../../domain/engine/game_session.dart';
import '../../domain/engine/move_result.dart';
import '../../domain/engine/player_progress.dart';
import '../../domain/events/game_event.dart';
import '../../domain/events/game_event_listener.dart';
import '../../infrastructure/aop/tracing_use_case_decorator.dart';

/// Immutable UI state exposed by [GameViewModel] for any HexaBlock variant.
final class GameViewState<TCell, TState extends Object> {
  const GameViewState({
    required this.isLoading,
    required this.canUndo,
    required this.canRedo,
    required this.bestScore,
    required this.revision,
    this.board,
    this.session,
    this.errorMessage,
  });

  const GameViewState.loading()
      : isLoading = true,
        canUndo = false,
        canRedo = false,
        bestScore = 0,
        revision = 0,
        board = null,
        session = null,
        errorMessage = null;

  final bool isLoading;
  final HexBoard<TCell>? board;
  final GameSession<TState>? session;
  final bool canUndo;
  final bool canRedo;
  final int bestScore;
  final int revision;
  final String? errorMessage;
}

/// Shared MVVM ViewModel driving any game variant through Layer 2 use cases.
final class GameViewModel<TCell, TMove, TState extends Object, TPiece>
    extends StateNotifier<GameViewState<TCell, TState>>
    implements IGameEventListener {
  GameViewModel({
    required String gameId,
    required IGameFactory<TCell, TMove, TState, TPiece> factory,
    required IProgressRepository progressRepository,
    required IAudioService audioService,
    required ILogger logger,
    ILevelRepository<TPiece>? levelRepository,
    int? initialSeed,
  })  : _gameId = gameId,
        _factory = factory,
        _progressRepository = progressRepository,
        _audioService = audioService,
        _logger = logger,
        _levelRepository = levelRepository,
        _initialSeed = initialSeed,
        super(const GameViewState.loading());

  final String _gameId;
  final IGameFactory<TCell, TMove, TState, TPiece> _factory;
  final IProgressRepository _progressRepository;
  final IAudioService _audioService;
  final ILogger _logger;
  final ILevelRepository<TPiece>? _levelRepository;
  final int? _initialSeed;

  StartedGame<TCell, TMove, TState>? _activeGame;
  IUseCase<TMove, MoveResult<TState>>? _applyMove;
  IUseCase<NoParams, void>? _undoMove;
  IUseCase<NoParams, MoveResult<TState>>? _redoMove;
  late final IUseCase<PlayerProgress, void> _saveProgress =
      TracingUseCaseDecorator<PlayerProgress, void>(
    inner: SaveProgressUseCase(repository: _progressRepository),
    logger: _logger,
  );

  Future<void> start({String? levelId, int? seed}) async {
    _activeGame?.eventPublisher.unsubscribe(this);
    state = const GameViewState.loading();

    final saved = await _progressRepository.findByGame(_gameId);
    final startUseCase = TracingUseCaseDecorator<StartGameRequest,
        StartedGame<TCell, TMove, TState>>(
      inner: StartGameUseCase<TCell, TMove, TState, TPiece>(
        factory: _factory,
        levels: _levelRepository,
      ),
      logger: _logger,
    );

    final started = await startUseCase.execute(
      StartGameRequest(
        gameId: _gameId,
        levelId: levelId,
        seed: seed ?? _initialSeed,
      ),
    );
    started.eventPublisher.subscribe(this);
    _activeGame = started;

    _applyMove = TracingUseCaseDecorator<TMove, MoveResult<TState>>(
      inner: ApplyMoveUseCase<TCell, TMove, TState>(
        engine: started.engine,
        history: started.history,
      ),
      logger: _logger,
    );
    _undoMove = TracingUseCaseDecorator<NoParams, void>(
      inner: UndoMoveUseCase<TState>(history: started.history),
      logger: _logger,
    );
    _redoMove = TracingUseCaseDecorator<NoParams, MoveResult<TState>>(
      inner: RedoMoveUseCase<TState>(history: started.history),
      logger: _logger,
    );

    _publishSnapshot(
      bestScore: saved?.bestScore ?? 0,
      errorMessage: null,
    );
  }

  Future<void> submitMove(TMove move) async {
    final applyMove = _applyMove;
    final game = _activeGame;
    if (applyMove == null || game == null) return;

    final result = await applyMove.execute(move);
    final progress = game.progressModel.evaluateProgress(game.engine.session);
    final nextBest = progress.bestScore > state.bestScore
        ? progress.bestScore
        : state.bestScore;

    if (result.accepted &&
        (nextBest > state.bestScore || game.engine.session.status.isTerminal)) {
      await _saveProgress.execute(
        PlayerProgress(
          gameId: _gameId,
          bestScore: nextBest,
          completedLevels: progress.completedLevels,
          starsByLevel: progress.starsByLevel,
        ),
      );
    }

    _publishSnapshot(
      bestScore: nextBest,
      errorMessage: result.accepted ? null : result.errorMessage,
    );
  }

  Future<void> undo() async {
    final undoMove = _undoMove;
    final game = _activeGame;
    if (undoMove == null || game == null || !game.history.canUndo) return;

    await undoMove.execute(const NoParams());
    _publishSnapshot(bestScore: state.bestScore, errorMessage: null);
  }

  Future<void> redo() async {
    final redoMove = _redoMove;
    final game = _activeGame;
    if (redoMove == null || game == null || !game.history.canRedo) return;

    await redoMove.execute(const NoParams());
    _publishSnapshot(bestScore: state.bestScore, errorMessage: null);
  }

  void _publishSnapshot({
    required int bestScore,
    String? errorMessage,
  }) {
    final game = _activeGame;
    if (game == null) return;
    state = GameViewState<TCell, TState>(
      isLoading: false,
      board: game.engine.board,
      session: game.engine.session,
      canUndo: game.history.canUndo,
      canRedo: game.history.canRedo,
      bestScore: bestScore,
      revision: state.revision + 1,
      errorMessage: errorMessage,
    );
  }

  @override
  void onEvent(GameEvent event) {
    _audioService.playEffect(event.type.name);
  }

  @override
  void dispose() {
    _activeGame?.eventPublisher.unsubscribe(this);
    super.dispose();
  }
}
