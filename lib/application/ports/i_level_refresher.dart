/// Output port for refreshing a variant's locally persisted level definitions
/// from the remote backend when internet access is available (`NFR-008`).
abstract interface class ILevelRefresher {
  /// Attempts to fetch the latest catalog for [gameId] from the backend and
  /// update the local cache. Returns `true` when at least one level was added
  /// or upgraded to a newer version, or `false` when offline or unchanged.
  Future<bool> refresh(String gameId);
}
