import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../application/ports/i_level_cache_store.dart';

/// Local persistence adapter storing the lastly synced backend level catalog
/// per `gameId` as JSON in `SharedPreferences` (`ILevelCacheStore`, `NFR-008`).
final class SharedPreferencesLevelCacheStore implements ILevelCacheStore {
  SharedPreferencesLevelCacheStore({
    Future<SharedPreferences>? preferences,
  }) : _preferencesFuture = preferences ?? SharedPreferences.getInstance();

  static const String keyPrefix = 'hexablock_levels_cache_';
  final Future<SharedPreferences> _preferencesFuture;

  @override
  Future<List<Map<String, dynamic>>?> readCatalog(String gameId) async {
    final prefs = await _preferencesFuture;
    final raw = prefs.getString('$keyPrefix$gameId');
    if (raw == null || raw.isEmpty) {
      return null;
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List<dynamic>) {
        return null;
      }
      final records = <Map<String, dynamic>>[];
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          records.add(item);
        } else if (item is Map) {
          records.add(Map<String, dynamic>.from(item));
        }
      }
      return records.isEmpty ? null : records;
    } on FormatException {
      return null;
    }
  }

  @override
  Future<void> writeCatalog(
    String gameId,
    List<Map<String, dynamic>> records,
  ) async {
    final prefs = await _preferencesFuture;
    await prefs.setString('$keyPrefix$gameId', jsonEncode(records));
  }
}
