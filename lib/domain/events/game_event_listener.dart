import 'game_event.dart';

/// Subscriber contract for domain events published by the game engine.
abstract interface class IGameEventListener {
  void onEvent(GameEvent event);
}
