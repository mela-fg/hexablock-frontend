
import 'game_session.dart';

/// Represents the result of attempting a game move.
///
/// An accepted move returns the updated session.
/// A rejected move preserves the current session.
final class MoveResult<TState extends Object> {
  const MoveResult._({
    required this.accepted,
    required this.session,
    this.reason,
  });

  final bool accepted;
  final GameSession<TState> session;
  final String? reason;

  /// Creates a result for a valid move.
  factory MoveResult.accepted(GameSession<TState> session) {
    return MoveResult<TState>._(
      accepted: true,
      session: session,
    );
  }

  /// Creates a result for an invalid move.
  factory MoveResult.rejected(
    GameSession<TState> session,
    String reason,
  ) {
    return MoveResult<TState>._(
      accepted: false,
      session: session,
      reason: reason,
    );
  }
}
