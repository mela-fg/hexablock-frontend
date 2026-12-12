import '../../domain/commands/command_history.dart';
import '../../domain/contracts/i_game_factory.dart';
import '../../domain/contracts/i_progress_model.dart';
import '../../domain/contracts/i_random_seeded.dart';
import '../../domain/engine/game_engine.dart';
import '../../domain/engine/seeded_random.dart';
import '../../domain/events/game_event_bus.dart';
import '../../domain/events/game_event_publisher.dart';
import '../../domain/levels/level_definition.dart';
import '../i_use_case.dart';
import '../ports/i_level_repository.dart';

/// Input parameters for starting a new session of any HexaBlock variant.
final class StartGameRequest {
  const StartGameRequest({
    required this.gameId,
    this.levelId,
    this.seed,
  });

  final String gameId;
  final String? levelId;
  final int? seed;
}

/// Bundle returned when a session is instantiated via [StartGameUseCase].
final class StartedGame<TCell, TMove, TState extends Object> {
  const StartedGame({
    required this.engine,
    required this.history,
    required this.progressModel,
    required this.eventPublisher,
  });

  final GameEngine<TCell, TMove, TState> engine;
  final CommandHistory<TState> history;
  final IProgressModel<TState> progressModel;
  final IGameEventPublisher eventPublisher;
}

/// Generic use case assembling a per-session [GameEngine] and [CommandHistory]
/// via the variant's [IGameFactory].
final class StartGameUseCase<TCell, TMove, TState extends Object, TPiece>
    implements IUseCase<StartGameRequest, StartedGame<TCell, TMove, TState>> {
  StartGameUseCase({
    required IGameFactory<TCell, TMove, TState, TPiece> factory,
    ILevelRepository<TPiece>? levels,
    IGameEventPublisher Function()? publisherFactory,
    IRandomSeeded? rng,
  })  : _factory = factory,
        _levels = levels,
        _publisherFactory = publisherFactory ?? GameEventBus.new,
        _rng = rng;

  final IGameFactory<TCell, TMove, TState, TPiece> _factory;
  final ILevelRepository<TPiece>? _levels;
  final IGameEventPublisher Function() _publisherFactory;
  final IRandomSeeded? _rng;

  @override
  Future<StartedGame<TCell, TMove, TState>> execute(
    StartGameRequest request,
  ) async {
    LevelDefinition<TPiece>? level;
    if (request.levelId != null) {
      final levelRepo = _levels;
      if (levelRepo == null) {
        throw StateError(
          'An ILevelRepository is required when levelId is provided.',
        );
      }
      level = await levelRepo.get(request.gameId, request.levelId!);
    }

    final effectiveRng =
        request.seed != null ? SeededRandom(request.seed!) : _rng;
    final board = _factory.createBoard(level: level, rng: effectiveRng);
    final pieceSource = _factory.createPieceSource(
      level: level,
      rng: effectiveRng,
    );
    final rules = _factory.createRules(pieceSource);
    final scoringPolicy = _factory.createScoringPolicy();
    final progressModel = _factory.createProgressModel();
    final undoPolicy = _factory.createUndoPolicy();
    final initialState = _factory.createInitialState(
      level: level,
      source: pieceSource,
    );
    final eventPublisher = _publisherFactory();

    final engine = GameEngine<TCell, TMove, TState>(
      board: board,
      rules: rules,
      scoringPolicy: scoringPolicy,
      eventPublisher: eventPublisher,
      initialState: initialState,
    );
    final history = CommandHistory<TState>(policy: undoPolicy);

    return StartedGame<TCell, TMove, TState>(
      engine: engine,
      history: history,
      progressModel: progressModel,
      eventPublisher: eventPublisher,
    );
  }
}
