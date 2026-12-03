import '../events/game_event.dart';
import 'game_session.dart';

/// Outcome returned by processing or replaying a move on [GameEngine].
final class MoveResult<TState extends Object> {
  MoveResult._({
    required this.accepted,
    required this.session,
    required List<GameEvent> events,
    this.errorMessage,
  }) : events = List<GameEvent>.unmodifiable(events);

  factory MoveResult.accepted({
    required GameSession<TState> session,
    List<GameEvent> events = const [],
  }) {
    return MoveResult._(
      accepted: true,
      session: session,
      events: events,
    );
  }

  factory MoveResult.rejected({
    required GameSession<TState> session,
    required String errorMessage,
    List<GameEvent> events = const [],
  }) {
    return MoveResult._(
      accepted: false,
      session: session,
      events: events,
      errorMessage: errorMessage,
    );
  }

  final bool accepted;
  final GameSession<TState> session;
  final List<GameEvent> events;
  final String? errorMessage;
}
