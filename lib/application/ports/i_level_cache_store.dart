/// Output port for persisting and reading the lastly updated level catalog
/// per `gameId` so offline sessions reuse the latest definitions synced from
/// the backend (`NFR-008`).
abstract interface class ILevelCacheStore {
  /// Returns the cached raw level records (`{ gameId, levelId, version, definition }`)
  /// for [gameId], or `null` when no catalog has been persisted yet.
  Future<List<Map<String, dynamic>>?> readCatalog(String gameId);

  /// Persists the latest raw level records for [gameId].
  Future<void> writeCatalog(
    String gameId,
    List<Map<String, dynamic>> records,
  );
}
