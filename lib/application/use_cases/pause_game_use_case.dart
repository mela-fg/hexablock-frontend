import '../../domain/engine/game_engine.dart';
import '../../domain/engine/game_session.dart';
import '../i_use_case.dart';

/// Transitions an active playing session to `GameStatus.paused` (`UC-005`).
final class PauseGameUseCase<TCell, TMove, TState extends Object>
    implements IUseCase<NoParams, GameSession<TState>> {
  PauseGameUseCase({required GameEngine<TCell, TMove, TState> engine})
      : _engine = engine;

  final GameEngine<TCell, TMove, TState> _engine;

  @override
  Future<GameSession<TState>> execute(NoParams request) async {
    _engine.pause();
    return _engine.session;
  }
}
