import '../../application/ports/i_level_cache_store.dart';
import '../../application/ports/i_level_refresher.dart';
import '../../application/ports/i_level_repository.dart';
import '../../domain/levels/level_definition.dart';
import '../network/api_exception.dart';
import '../network/http_client_driver.dart';

/// Variant-specific parser converting a JSON level payload into a domain
/// [LevelDefinition].
typedef LevelDefinitionParser<TPiece> = LevelDefinition<TPiece> Function(
  Map<String, dynamic> json,
);

final class _CachedLevel<TPiece> {
  const _CachedLevel({required this.version, required this.level});

  final int version;
  final LevelDefinition<TPiece> level;
}

/// Generic HTTP adapter implementing [ILevelRepository] and [ILevelRefresher]
/// against `GET /levels?gameId=...` and `GET /levels/:id?gameId=...` (`NFR-008`).
///
/// When configured with an [ILevelCacheStore], operates in **offline-first**
/// mode:
/// - Reads (`listByGame` / `get`) serve immediately from the lastly updated
///   persisted catalog, falling back to [fallbackRepository] only before the
///   first successful remote sync.
/// - [refresh] fetches the latest definitions from the backend on app open and
///   persists any new or higher-versioned records; if offline, the previously
///   persisted definitions remain untouched.
final class LevelApiAdapter<TPiece>
    implements ILevelRepository<TPiece>, ILevelRefresher {
  LevelApiAdapter({
    required HttpClientDriver httpClient,
    required LevelDefinitionParser<TPiece> parser,
    ILevelCacheStore? cacheStore,
    ILevelRepository<TPiece>? fallbackRepository,
  })  : _httpClient = httpClient,
        _parser = parser,
        _cacheStore = cacheStore,
        _fallbackRepository = fallbackRepository;

  final HttpClientDriver _httpClient;
  final LevelDefinitionParser<TPiece> _parser;
  final ILevelCacheStore? _cacheStore;
  final ILevelRepository<TPiece>? _fallbackRepository;
  final Map<String, _CachedLevel<TPiece>> _cache = {};

  @override
  Future<bool> refresh(String gameId) async {
    try {
      final data = await _httpClient.getJson(
        '/levels',
        queryParameters: {'gameId': gameId},
      );
      if (data is! List<dynamic> || data.isEmpty) {
        return false;
      }

      final cacheStore = _cacheStore;
      final existingRaw =
          cacheStore != null ? await cacheStore.readCatalog(gameId) : null;
      final mergedById = <String, Map<String, dynamic>>{};
      if (existingRaw != null) {
        for (final record in existingRaw) {
          final id = record['levelId'] as String?;
          if (id != null && id.trim().isNotEmpty) {
            mergedById[id] = record;
          }
        }
      }

      var changed = false;
      for (final item in data) {
        if (item is! Map<String, dynamic>) {
          continue;
        }
        final levelId = item['levelId'] as String?;
        final definition = item['definition'];
        if (levelId == null ||
            levelId.trim().isEmpty ||
            definition is! Map<String, dynamic>) {
          continue;
        }
        final incomingVersion = (item['version'] as num?)?.toInt() ?? 1;
        final existing = mergedById[levelId];
        final existingVersion =
            existing != null ? (existing['version'] as num?)?.toInt() ?? 0 : 0;

        // Validate that the definition parses cleanly before persisting.
        _parseAndCacheRecord(item, expectedGameId: gameId);
        if (existing == null || incomingVersion > existingVersion) {
          mergedById[levelId] = <String, dynamic>{
            'gameId': (item['gameId'] as String?) ?? gameId,
            'levelId': levelId,
            'version': incomingVersion,
            'definition': definition,
          };
          changed = true;
        }
      }

      if (changed && cacheStore != null) {
        final ordered = mergedById.values.toList()
          ..sort(
            (a, b) => (a['levelId'] as String).compareTo(b['levelId'] as String),
          );
        await cacheStore.writeCatalog(gameId, ordered);
      }
      return changed;
    } on ApiException {
      return false;
    }
  }

  @override
  Future<List<LevelDefinition<TPiece>>> listByGame(String gameId) async {
    final cacheStore = _cacheStore;
    if (cacheStore != null) {
      final cachedRaw = await cacheStore.readCatalog(gameId);
      if (cachedRaw != null && cachedRaw.isNotEmpty) {
        final levels = <LevelDefinition<TPiece>>[
          for (final item in cachedRaw)
            _parseAndCacheRecord(item, expectedGameId: gameId),
        ];
        return List<LevelDefinition<TPiece>>.unmodifiable(levels);
      }
      if (_fallbackRepository != null) {
        return _fallbackRepository.listByGame(gameId);
      }
    }

    try {
      final data = await _httpClient.getJson(
        '/levels',
        queryParameters: {'gameId': gameId},
      );
      if (data is! List<dynamic>) {
        throw const ApiException('Malformed levels list payload from server.');
      }

      if (data.isEmpty && _fallbackRepository != null) {
        return await _fallbackRepository.listByGame(gameId);
      }

      final levels = <LevelDefinition<TPiece>>[
        for (final item in data)
          _parseAndCacheRecord(item, expectedGameId: gameId),
      ];
      return List<LevelDefinition<TPiece>>.unmodifiable(levels);
    } on ApiException {
      if (_fallbackRepository != null) {
        return _fallbackRepository.listByGame(gameId);
      }
      rethrow;
    }
  }

  @override
  Future<LevelDefinition<TPiece>> get(String gameId, String levelId) async {
    final cacheStore = _cacheStore;
    if (cacheStore != null) {
      final cachedRaw = await cacheStore.readCatalog(gameId);
      if (cachedRaw != null) {
        for (final item in cachedRaw) {
          if (item['levelId'] == levelId) {
            return _parseAndCacheRecord(
              item,
              expectedGameId: gameId,
              expectedLevelId: levelId,
            );
          }
        }
      }
      if (_fallbackRepository != null) {
        return _fallbackRepository.get(gameId, levelId);
      }
    }

    try {
      final encodedId = Uri.encodeComponent(levelId);
      final data = await _httpClient.getJson(
        '/levels/$encodedId',
        queryParameters: {'gameId': gameId},
      );
      return _parseAndCacheRecord(
        data,
        expectedGameId: gameId,
        expectedLevelId: levelId,
      );
    } on ApiException {
      if (_fallbackRepository != null) {
        return _fallbackRepository.get(gameId, levelId);
      }
      rethrow;
    }
  }

  /// Exposes the cached revision number for `(gameId, levelId)`, if cached.
  int? cachedVersion(String gameId, String levelId) =>
      _cache[_cacheKey(gameId, levelId)]?.version;

  LevelDefinition<TPiece> _parseAndCacheRecord(
    dynamic raw, {
    required String expectedGameId,
    String? expectedLevelId,
  }) {
    if (raw is! Map<String, dynamic>) {
      throw const ApiException('Malformed level record from server.');
    }
    final recordGameId = (raw['gameId'] as String?) ?? expectedGameId;
    final recordLevelId = (raw['levelId'] as String?) ?? expectedLevelId;
    final version = (raw['version'] as num?)?.toInt() ?? 1;
    final definitionRaw = raw['definition'];

    if (recordLevelId == null ||
        recordLevelId.trim().isEmpty ||
        definitionRaw is! Map<String, dynamic>) {
      throw const ApiException('Incomplete level record from server.');
    }

    final key = _cacheKey(recordGameId, recordLevelId);
    final existing = _cache[key];
    if (existing != null && version <= existing.version) {
      return existing.level;
    }

    final merged = <String, dynamic>{
      ...definitionRaw,
      'gameId': recordGameId,
      'levelId': recordLevelId,
    };
    final parsed = _parser(merged);
    _cache[key] = _CachedLevel<TPiece>(version: version, level: parsed);
    return parsed;
  }

  static String _cacheKey(String gameId, String levelId) => '$gameId::$levelId';
}
