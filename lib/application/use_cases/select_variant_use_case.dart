import '../i_use_case.dart';
import '../models/game_variant_descriptor.dart';

/// Canonical catalog of all four HexaBlock Suite variants (`FR-001`, `UC-001`).
const List<GameVariantDescriptor> defaultGameVariants = [
  GameVariantDescriptor(gameId: 'hexa-lines', enabled: true),
  GameVariantDescriptor(gameId: 'hexa-merge', enabled: true),
  GameVariantDescriptor(gameId: 'hexa-fit', enabled: false),
  GameVariantDescriptor(gameId: 'hexa-sort', enabled: false),
];

/// Validates and resolves a player's game variant selection (`UC-001`, `FR-002`).
///
/// Rejects blank or unknown variant slugs with [ArgumentError] and rejects
/// planned/disabled variants (Alternative Flow A1) with [StateError].
final class SelectVariantUseCase
    implements IUseCase<String, GameVariantDescriptor> {
  SelectVariantUseCase({
    List<GameVariantDescriptor> variants = defaultGameVariants,
  }) : _variants = List<GameVariantDescriptor>.unmodifiable(variants);

  final List<GameVariantDescriptor> _variants;

  /// All registered variants in launcher display order.
  List<GameVariantDescriptor> get availableVariants => _variants;

  @override
  Future<GameVariantDescriptor> execute(String gameId) async {
    final normalized = gameId.trim();
    if (normalized.isEmpty) {
      throw ArgumentError.value(gameId, 'gameId', 'Game ID cannot be empty.');
    }

    GameVariantDescriptor? match;
    for (final variant in _variants) {
      if (variant.gameId == normalized) {
        match = variant;
        break;
      }
    }

    if (match == null) {
      throw ArgumentError.value(
        gameId,
        'gameId',
        'Unknown game variant: $normalized.',
      );
    }

    if (!match.enabled) {
      throw StateError('Game variant "$normalized" is currently disabled.');
    }

    return match;
  }
}
