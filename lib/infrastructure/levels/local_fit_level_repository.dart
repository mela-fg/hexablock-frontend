import '../../application/ports/i_level_repository.dart';
import '../../domain/levels/level_definition.dart';
import '../../domain/pieces/poly_hex_piece.dart';
import '../../domain/variants/hexa_fit/fit_level_catalog.dart';

/// Local [ILevelRepository] serving Hexa Fit's 15 built-in levels (and optional
/// dynamically loaded JSON level overrides) without network coupling (`NFR-008`).
final class LocalFitLevelRepository implements ILevelRepository<PolyHexPiece> {
  LocalFitLevelRepository({
    List<LevelDefinition<PolyHexPiece>>? levels,
  }) : _levels = List<LevelDefinition<PolyHexPiece>>.unmodifiable(
          levels ?? FitLevelCatalog.allLevels(),
        );

  factory LocalFitLevelRepository.fromJsonList(
    List<Map<String, dynamic>> rawLevels,
  ) {
    return LocalFitLevelRepository(
      levels: rawLevels.map(FitLevelCatalog.fromJson).toList(),
    );
  }

  final List<LevelDefinition<PolyHexPiece>> _levels;

  @override
  Future<List<LevelDefinition<PolyHexPiece>>> listByGame(String gameId) async {
    return _levels.where((level) => level.gameId == gameId).toList();
  }

  @override
  Future<LevelDefinition<PolyHexPiece>> get(
    String gameId,
    String levelId,
  ) async {
    for (final level in _levels) {
      if (level.gameId == gameId && level.levelId == levelId) {
        return level;
      }
    }
    throw StateError('Level "$levelId" not found for game "$gameId".');
  }
}
