import '../../domain/engine/game_engine.dart';
import '../../domain/engine/game_session.dart';
import '../i_use_case.dart';

/// Transitions a paused session back to `GameStatus.playing` (`UC-005`).
final class ResumeGameUseCase<TCell, TMove, TState extends Object>
    implements IUseCase<NoParams, GameSession<TState>> {
  ResumeGameUseCase({required GameEngine<TCell, TMove, TState> engine})
      : _engine = engine;

  final GameEngine<TCell, TMove, TState> _engine;

  @override
  Future<GameSession<TState>> execute(NoParams request) async {
    _engine.resume();
    return _engine.session;
  }
}
