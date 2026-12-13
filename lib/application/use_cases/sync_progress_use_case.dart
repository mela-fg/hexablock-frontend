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
    if (request.gameId.trim().isEmpty) {
      throw ArgumentError.value(
        request.gameId,
        'gameId',
        'Game ID cannot be empty.',
      );
    }
    final session = await _sessionStore.getSession();
    if (session == null) {
      return SyncResult(
        synced: false,
        syncedAt: DateTime.now().toUtc(),
        errorMessage: 'Guest session: remote sync skipped.',
      );
    }
    return _gateway.upsert(request, session.accessToken);
  }
}
