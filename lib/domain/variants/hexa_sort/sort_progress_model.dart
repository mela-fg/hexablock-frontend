import '../../contracts/i_progress_model.dart';
import '../../engine/game_session.dart';
import '../../engine/game_status.dart';
import '../../engine/player_progress.dart';
import 'sort_state.dart';

/// Maps Hexa Sort sessions into persistent completed levels, stars & high score (`FR-040`).
final class SortProgressModel implements IProgressModel<SortState> {
  const SortProgressModel();

  @override
  PlayerProgress evaluateProgress(GameSession<SortState> session) {
    final state = session.state;
    if (session.status != GameStatus.won) {
      return PlayerProgress(
        gameId: 'hexa-sort',
        bestScore: state.score,
      );
    }

    return PlayerProgress(
      gameId: 'hexa-sort',
      bestScore: state.score,
      completedLevels: {state.levelId},
      starsByLevel: {state.levelId: state.starsEarned},
    );
  }
}
