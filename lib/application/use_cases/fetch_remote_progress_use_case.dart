import '../../domain/engine/player_progress.dart';
import '../i_use_case.dart';
import '../ports/i_progress_sync_gateway.dart';
import '../ports/i_session_store.dart';

/// Fetches remote [PlayerProgress] for a `gameId` when authenticated (`UC-053`).
///
/// Returns `null` gracefully for guest sessions without calling the gateway.
final class FetchRemoteProgressUseCase
    implements IUseCase<String, PlayerProgress?> {
  FetchRemoteProgressUseCase({
    required IProgressSyncGateway gateway,
    required ISessionStore sessionStore,
  })  : _gateway = gateway,
        _sessionStore = sessionStore;

  final IProgressSyncGateway _gateway;
  final ISessionStore _sessionStore;

  @override
  Future<PlayerProgress?> execute(String gameId) async {
    if (gameId.trim().isEmpty) {
      throw ArgumentError.value(gameId, 'gameId', 'Game ID cannot be empty.');
    }
    final session = await _sessionStore.getSession();
    if (session == null) {
      return null;
    }
    return _gateway.fetch(gameId, session.accessToken);
  }
}
