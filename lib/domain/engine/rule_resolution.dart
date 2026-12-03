import '../events/game_event.dart';

/// Output produced by a variant's rule resolution phase before scoring is applied.
final class RuleResolution<TState extends Object> {
  RuleResolution({
    required this.nextState,
    List<GameEvent> events = const [],
    this.clearedCount = 0,
  }) : events = List<GameEvent>.unmodifiable(events);

  final TState nextState;
  final List<GameEvent> events;
  final int clearedCount;
}
