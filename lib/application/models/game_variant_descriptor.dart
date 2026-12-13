/// Pure-Dart descriptor representing a game variant in the launcher catalog (`UC-001`).
final class GameVariantDescriptor {
  const GameVariantDescriptor({
    required this.gameId,
    required this.enabled,
  });

  final String gameId;
  final bool enabled;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GameVariantDescriptor &&
          other.gameId == gameId &&
          other.enabled == enabled;

  @override
  int get hashCode => Object.hash(gameId, enabled);

  @override
  String toString() =>
      'GameVariantDescriptor(gameId: $gameId, enabled: $enabled)';
}
