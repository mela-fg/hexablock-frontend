import '../board/hex_board.dart';
import 'game_session.dart';

/// Immutable point-in-time snapshot of board and session for atomic turns and undo/redo.
final class GameSnapshot<TCell, TState extends Object> {
  GameSnapshot._({
    required this.board,
    required this.session,
    required this.timestamp,
  });

  /// Captures an isolated copy of [board] so subsequent mutations do not alter this snapshot.
  factory GameSnapshot.capture({
    required HexBoard<TCell> board,
    required GameSession<TState> session,
    DateTime? timestamp,
  }) {
    return GameSnapshot._(
      board: board.clone(),
      session: session,
      timestamp: timestamp ?? DateTime.now().toUtc(),
    );
  }

  final HexBoard<TCell> board;
  final GameSession<TState> session;
  final DateTime timestamp;
}
