import '../../domain/engine/player_progress.dart';
import '../i_use_case.dart';
import '../ports/i_progress_repository.dart';
import '../ports/i_progress_sync_gateway.dart';
import '../ports/i_session_store.dart';

/// Pulls remote [PlayerProgress] for each requested `gameId`, merges it
/// monotonically with local storage, and pushes any superior local guest
/// progress back to the backend (`FR-044`, `UC-053`).
final class HydrateProgressOnAuthUseCase
    implements IUseCase<List<String>, void> {
  HydrateProgressOnAuthUseCase({
    required IProgressRepository localRepository,
    required IProgressSyncGateway remoteGateway,
    required ISessionStore sessionStore,
  })  : _localRepository = localRepository,
        _remoteGateway = remoteGateway,
        _sessionStore = sessionStore;

  final IProgressRepository _localRepository;
  final IProgressSyncGateway _remoteGateway;
  final ISessionStore _sessionStore;

  @override
  Future<void> execute(List<String> gameIds) async {
    final session = await _sessionStore.getSession();
    if (session == null) {
      return;
    }

    for (final gameId in gameIds) {
      if (gameId.trim().isEmpty) {
        continue;
      }
      try {
        final local = await _localRepository.findByGame(gameId);
        final remote = await _remoteGateway.fetch(gameId, session.accessToken);

        final PlayerProgress? merged;
        if (local != null && remote != null) {
          merged = local.merge(remote);
        } else {
          merged = remote ?? local;
        }

        if (merged == null) {
          continue;
        }

        await _localRepository.save(merged);

        if (local != null && _hasProgressBeyond(merged, remote)) {
          await _remoteGateway.upsert(merged, session.accessToken);
        }
      } catch (_) {
        // Isolate per-variant network failures so login/startup stays resilient.
      }
    }
  }

  static bool _hasProgressBeyond(
    PlayerProgress merged,
    PlayerProgress? remote,
  ) {
    if (remote == null) {
      return true;
    }
    if (merged.bestScore > remote.bestScore) {
      return true;
    }
    if (!remote.completedLevels.containsAll(merged.completedLevels)) {
      return true;
    }
    for (final entry in merged.starsByLevel.entries) {
      if (entry.value > (remote.starsByLevel[entry.key] ?? 0)) {
        return true;
      }
    }
    return false;
  }
}
