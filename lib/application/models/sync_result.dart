/// Result of synchronizing local progress with the backend API.
final class SyncResult {
  const SyncResult({
    required this.synced,
    required this.syncedAt,
    this.errorMessage,
  });

  final bool synced;
  final DateTime syncedAt;
  final String? errorMessage;
}
