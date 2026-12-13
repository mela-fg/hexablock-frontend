import '../../contracts/i_progress_model.dart';
import '../../engine/game_session.dart';
import '../../engine/game_status.dart';
import '../../engine/player_progress.dart';
import 'fit_state.dart';

/// Maps won Hexa Fit sessions into persistent completed levels & stars (`FR-023`, `FR-040`).
final class FitProgressModel implements IProgressModel<FitState> {
  const FitProgressModel();

  @override
  PlayerProgress evaluateProgress(GameSession<FitState> session) {
    final state = session.state;
    if (session.status != GameStatus.won) {
      return PlayerProgress(
        gameId: 'hexa-fit',
        bestScore: 0,
      );
    }

    return PlayerProgress(
      gameId: 'hexa-fit',
      bestScore: state.score,
      completedLevels: {state.levelId},
      starsByLevel: {state.levelId: state.starsEarned},
    );
  }
}
