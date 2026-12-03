import 'game_event.dart';
import 'game_event_listener.dart';

/// Publisher port used by the domain engine to notify observers without coupling to UI/audio.
abstract interface class IGameEventPublisher {
  void subscribe(IGameEventListener listener);
  void unsubscribe(IGameEventListener listener);
  void publish(GameEvent event);
}
