import '../i_use_case.dart';
import '../ports/i_level_refresher.dart';

/// Refreshes a variant's local level definitions from the backend on app open
/// when online, leaving the lastly updated local definitions intact if offline
/// (`NFR-008`).
final class RefreshLevelsUseCase implements IUseCase<String, bool> {
  RefreshLevelsUseCase({required ILevelRefresher refresher})
      : _refresher = refresher;

  final ILevelRefresher _refresher;

  @override
  Future<bool> execute(String gameId) {
    if (gameId.trim().isEmpty) {
      throw ArgumentError.value(gameId, 'gameId', 'Game ID cannot be empty.');
    }
    return _refresher.refresh(gameId);
  }
}
