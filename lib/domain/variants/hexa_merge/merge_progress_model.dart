import '../../contracts/i_progress_model.dart';
import '../../engine/game_session.dart';
import '../../engine/player_progress.dart';
import 'merge_state.dart';

/// Maps Hexa Merge session scores into persistent [PlayerProgress].
final class MergeProgressModel implements IProgressModel<MergeState> {
  const MergeProgressModel();

  @override
  PlayerProgress evaluateProgress(GameSession<MergeState> session) {
    return PlayerProgress(
      gameId: 'hexa-merge',
      bestScore: session.state.score,
    );
  }
}
