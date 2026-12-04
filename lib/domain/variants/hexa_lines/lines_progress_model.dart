import '../../contracts/i_progress_model.dart';
import '../../engine/game_session.dart';
import '../../engine/player_progress.dart';
import 'lines_state.dart';

/// Maps Hexa Lines session scores into persistent [PlayerProgress].
final class LinesProgressModel implements IProgressModel<LinesState> {
  const LinesProgressModel();

  @override
  PlayerProgress evaluateProgress(GameSession<LinesState> session) {
    return PlayerProgress(
      gameId: 'hexa-lines',
      bestScore: session.state.score,
    );
  }
}
