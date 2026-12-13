import '../../application/ports/i_level_repository.dart';
import '../../domain/levels/level_definition.dart';
import '../../domain/variants/hexa_sort/color_stack.dart';
import '../../domain/variants/hexa_sort/sort_level_catalog.dart';

/// Local [ILevelRepository] serving Hexa Sort's 12 built-in levels (and optional
/// dynamically loaded JSON level overrides) without network coupling (`NFR-008`).
final class LocalSortLevelRepository implements ILevelRepository<ColorStack> {
  LocalSortLevelRepository({
    List<LevelDefinition<ColorStack>>? levels,
  }) : _levels = List<LevelDefinition<ColorStack>>.unmodifiable(
          levels ?? SortLevelCatalog.allLevels(),
        );

  factory LocalSortLevelRepository.fromJsonList(
    List<Map<String, dynamic>> rawLevels,
  ) {
    return LocalSortLevelRepository(
      levels: rawLevels.map(SortLevelCatalog.fromJson).toList(),
    );
  }

  final List<LevelDefinition<ColorStack>> _levels;

  @override
  Future<List<LevelDefinition<ColorStack>>> listByGame(String gameId) async {
    return _levels.where((level) => level.gameId == gameId).toList();
  }

  @override
  Future<LevelDefinition<ColorStack>> get(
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
