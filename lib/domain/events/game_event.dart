import 'game_event_type.dart';

/// Immutable domain event emitted by the generic engine (Observer pattern).
final class GameEvent {
  GameEvent({
    required this.type,
    DateTime? timestamp,
    Map<String, Object> details = const {},
  })  : timestamp = timestamp ?? DateTime.now().toUtc(),
        details = Map<String, Object>.unmodifiable(details);

  final GameEventType type;
  final DateTime timestamp;
  final Map<String, Object> details;
}
