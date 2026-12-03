import '../engine/game_session.dart';
import '../engine/player_progress.dart';

/// Maps a session state into persistent progress (high score vs. level stars).
abstract interface class IProgressModel<TState extends Object> {
  PlayerProgress evaluateProgress(GameSession<TState> session);
}
