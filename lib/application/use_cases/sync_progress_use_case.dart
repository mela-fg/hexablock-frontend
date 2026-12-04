import '../../domain/engine/player_progress.dart';
import '../i_use_case.dart';
import '../models/sync_result.dart';
import '../ports/i_progress_sync_gateway.dart';
import '../ports/i_session_store.dart';

/// Synchronizes per-variant player progress to the backend using the active session.
final class SyncProgressUseCase implements IUseCase<PlayerProgress, SyncResult> {
  SyncProgressUseCase({
    required IProgressSyncGateway gateway,
    required ISessionStore sessionStore,
  })  : _gateway = gateway,
        _sessionStore = sessionStore;

  final IProgressSyncGateway _gateway;
  final ISessionStore _sessionStore;

  @override
  Future<SyncResult> execute(PlayerProgress request) async {
    final session = await _sessionStore.getSession();
    if (session == null) {
      throw StateError('Authentication is required before syncing progress.');
    }
    return _gateway.upsert(request, session.accessToken);
  }
}
