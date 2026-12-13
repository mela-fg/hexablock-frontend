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

/// Generic HTTP adapter implementing [ILevelRepository] against
/// `GET /levels?gameId=...` and `GET /levels/:id?gameId=...` (`NFR-008`).
///
/// Caches parsed definitions by `(gameId, levelId)` + `version` and optionally
/// delegates to [fallbackRepository] when offline or when the remote catalog
/// is empty.
final class LevelApiAdapter<TPiece> implements ILevelRepository<TPiece> {
  LevelApiAdapter({
    required HttpClientDriver httpClient,
    required LevelDefinitionParser<TPiece> parser,
    ILevelRepository<TPiece>? fallbackRepository,
  })  : _httpClient = httpClient,
        _parser = parser,
        _fallbackRepository = fallbackRepository;

  final HttpClientDriver _httpClient;
  final LevelDefinitionParser<TPiece> _parser;
  final ILevelRepository<TPiece>? _fallbackRepository;
  final Map<String, _CachedLevel<TPiece>> _cache = {};

  @override
  Future<List<LevelDefinition<TPiece>>> listByGame(String gameId) async {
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
        for (final item in data) _parseAndCacheRecord(item, expectedGameId: gameId),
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
