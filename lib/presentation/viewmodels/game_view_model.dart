import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/i_use_case.dart';
import '../../application/models/auth_session.dart';
import '../../application/models/score_submission.dart';
import '../../application/models/sync_result.dart';
import '../../application/ports/i_audio_service.dart';
import '../../application/ports/i_level_repository.dart';
import '../../application/ports/i_progress_repository.dart';
import '../../application/use_cases/apply_move_use_case.dart';
import '../../application/use_cases/get_progress_use_case.dart';
import '../../application/use_cases/pause_game_use_case.dart';
import '../../application/use_cases/redo_move_use_case.dart';
import '../../application/use_cases/resume_game_use_case.dart';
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

IUseCase<TReq, TRes> _identityDecorator<TReq, TRes>(
  IUseCase<TReq, TRes> inner,
) =>
    inner;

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
    UseCaseDecorator? decorateUseCase,
    ILevelRepository<TPiece>? levelRepository,
    IUseCase<PlayerProgress, SyncResult>? syncProgressUseCase,
    IUseCase<ScoreSubmission, void>? submitScoreUseCase,
    IUseCase<NoParams, AuthSession?>? getAuthSessionUseCase,
    int? initialSeed,
  })  : _gameId = gameId,
        _factory = factory,
        _progressRepository = progressRepository,
        _audioService = audioService,
        _decorateUseCase = decorateUseCase ?? _identityDecorator,
        _levelRepository = levelRepository,
        _syncProgressUseCase = syncProgressUseCase,
        _submitScoreUseCase = submitScoreUseCase,
        _getAuthSessionUseCase = getAuthSessionUseCase,
        _initialSeed = initialSeed,
        super(const GameViewState.loading());

  final String _gameId;
  final IGameFactory<TCell, TMove, TState, TPiece> _factory;
  final IProgressRepository _progressRepository;
  final IAudioService _audioService;
  final UseCaseDecorator _decorateUseCase;
  final ILevelRepository<TPiece>? _levelRepository;
  final IUseCase<PlayerProgress, SyncResult>? _syncProgressUseCase;
  final IUseCase<ScoreSubmission, void>? _submitScoreUseCase;
  final IUseCase<NoParams, AuthSession?>? _getAuthSessionUseCase;
  final int? _initialSeed;

  String? _activeLevelId;
  StartedGame<TCell, TMove, TState>? _activeGame;
  IUseCase<TMove, MoveResult<TState>>? _applyMove;
  IUseCase<NoParams, void>? _undoMove;
  IUseCase<NoParams, MoveResult<TState>>? _redoMove;
  IUseCase<NoParams, GameSession<TState>>? _pauseGame;
  IUseCase<NoParams, GameSession<TState>>? _resumeGame;
  late final IUseCase<String, PlayerProgress?> _getProgress =
      _decorateUseCase<String, PlayerProgress?>(
    GetProgressUseCase(repository: _progressRepository),
  );
  late final IUseCase<PlayerProgress, void> _saveProgress =
      _decorateUseCase<PlayerProgress, void>(
    SaveProgressUseCase(repository: _progressRepository),
  );

  Future<void> start({String? levelId, int? seed}) async {
    _activeGame?.eventPublisher.unsubscribe(this);
    _activeLevelId = levelId;
    state = const GameViewState.loading();
    await _audioService.startMusic();

    final saved = await _getProgress.execute(_gameId);
    final startUseCase = _decorateUseCase<StartGameRequest,
        StartedGame<TCell, TMove, TState>>(
      StartGameUseCase<TCell, TMove, TState, TPiece>(
        factory: _factory,
        levels: _levelRepository,
      ),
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

    _applyMove = _decorateUseCase<TMove, MoveResult<TState>>(
      ApplyMoveUseCase<TCell, TMove, TState>(
        engine: started.engine,
        history: started.history,
      ),
    );
    _undoMove = _decorateUseCase<NoParams, void>(
      UndoMoveUseCase<TState>(history: started.history),
    );
    _redoMove = _decorateUseCase<NoParams, MoveResult<TState>>(
      RedoMoveUseCase<TState>(history: started.history),
    );
    _pauseGame = _decorateUseCase<NoParams, GameSession<TState>>(
      PauseGameUseCase<TCell, TMove, TState>(engine: started.engine),
    );
    _resumeGame = _decorateUseCase<NoParams, GameSession<TState>>(
      ResumeGameUseCase<TCell, TMove, TState>(engine: started.engine),
    );

    _publishSnapshot(
      bestScore: saved?.bestScore ?? 0,
      errorMessage: null,
    );
  }

  Future<void> submitMove(TMove move, {String? effectId}) async {
    final applyMove = _applyMove;
    final game = _activeGame;
    if (applyMove == null || game == null) return;

    final result = await applyMove.execute(move);
    if (result.accepted && result.events.isEmpty) {
      await _audioService.playEffect(effectId ?? AudioEffectIds.movePlaced);
    }
    final progress = game.progressModel.evaluateProgress(game.engine.session);
    final nextBest = progress.bestScore > state.bestScore
        ? progress.bestScore
        : state.bestScore;

    if (result.accepted &&
        (nextBest > state.bestScore || game.engine.session.status.isTerminal)) {
      final snapshotProgress = PlayerProgress(
        gameId: _gameId,
        bestScore: nextBest,
        completedLevels: progress.completedLevels,
        starsByLevel: progress.starsByLevel,
      );
      await _saveProgress.execute(snapshotProgress);

      if (game.engine.session.status.isTerminal) {
        final mergedLocal =
            await _getProgress.execute(_gameId) ?? snapshotProgress;
        await _syncRemoteOnMatchEnd(
          mergedLocal,
          matchScore: progress.bestScore,
        );
      }
    }

    _publishSnapshot(
      bestScore: nextBest,
      errorMessage: result.accepted ? null : result.errorMessage,
    );
  }

  Future<void> _syncRemoteOnMatchEnd(
    PlayerProgress mergedProgress, {
    required int matchScore,
  }) async {
    final syncProgress = _syncProgressUseCase;
    if (syncProgress != null) {
      try {
        await syncProgress.execute(mergedProgress);
      } catch (_) {
        // Offline or server errors must never disrupt local match completion.
      }
    }

    final submitScore = _submitScoreUseCase;
    final getSession = _getAuthSessionUseCase;
    if (submitScore != null && getSession != null && matchScore >= 0) {
      try {
        final session = await getSession.execute(const NoParams());
        if (session != null) {
          await submitScore.execute(
            ScoreSubmission(
              gameId: _gameId,
              score: matchScore,
              levelId: _activeLevelId,
            ),
          );
        }
      } catch (_) {
        // Score submission failures are non-fatal for offline gameplay.
      }
    }
  }

  Future<void> undo() async {
    final undoMove = _undoMove;
    final game = _activeGame;
    if (undoMove == null || game == null || !game.history.canUndo) return;

    await undoMove.execute(const NoParams());
    await _audioService.playEffect(AudioEffectIds.undo);
    _publishSnapshot(bestScore: state.bestScore, errorMessage: null);
  }

  Future<void> redo() async {
    final redoMove = _redoMove;
    final game = _activeGame;
    if (redoMove == null || game == null || !game.history.canRedo) return;

    await redoMove.execute(const NoParams());
    await _audioService.playEffect(AudioEffectIds.redo);
    _publishSnapshot(bestScore: state.bestScore, errorMessage: null);
  }

  Future<void> pause() async {
    final pauseGame = _pauseGame;
    final game = _activeGame;
    if (pauseGame == null || game == null || !game.engine.session.canMove) {
      return;
    }

    await pauseGame.execute(const NoParams());
    await _audioService.playEffect(AudioEffectIds.pause);
    _publishSnapshot(bestScore: state.bestScore, errorMessage: null);
  }

  Future<void> resume() async {
    final resumeGame = _resumeGame;
    final game = _activeGame;
    if (resumeGame == null || game == null) return;

    await resumeGame.execute(const NoParams());
    await _audioService.playEffect(AudioEffectIds.resume);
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
