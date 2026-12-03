import 'game_event.dart';
import 'game_event_listener.dart';
import 'game_event_publisher.dart';

/// Synchronous in-memory Observer bus decoupling the domain engine from UI/audio.
final class GameEventBus implements IGameEventPublisher {
  final List<IGameEventListener> _listeners = [];

  @override
  void subscribe(IGameEventListener listener) {
    if (!_listeners.contains(listener)) {
      _listeners.add(listener);
    }
  }

  @override
  void unsubscribe(IGameEventListener listener) {
    _listeners.remove(listener);
  }

  @override
  void publish(GameEvent event) {
    for (final listener in List<IGameEventListener>.of(_listeners)) {
      listener.onEvent(event);
    }
  }
}
