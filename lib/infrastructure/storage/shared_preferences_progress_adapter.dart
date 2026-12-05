import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../application/ports/i_progress_repository.dart';
import '../../domain/engine/player_progress.dart';

/// Local persistence adapter storing per-variant [PlayerProgress] as JSON.
final class SharedPreferencesProgressAdapter implements IProgressRepository {
  SharedPreferencesProgressAdapter({
    Future<SharedPreferences>? preferences,
  }) : _preferencesFuture = preferences ?? SharedPreferences.getInstance();

  static const String _keyPrefix = 'hexablock_progress_';
  final Future<SharedPreferences> _preferencesFuture;

  @override
  Future<void> save(PlayerProgress progress) async {
    final prefs = await _preferencesFuture;
    final payload = jsonEncode({
      'gameId': progress.gameId,
      'bestScore': progress.bestScore,
      'completedLevels': progress.completedLevels.toList(),
      'starsByLevel': progress.starsByLevel,
    });
    await prefs.setString('$_keyPrefix${progress.gameId}', payload);
  }

  @override
  Future<PlayerProgress?> findByGame(String gameId) async {
    final prefs = await _preferencesFuture;
    final raw = prefs.getString('$_keyPrefix$gameId');
    if (raw == null || raw.isEmpty) {
      return null;
    }
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final levels = (decoded['completedLevels'] as List<dynamic>? ?? const [])
        .map((item) => item.toString())
        .toSet();
    final starsRaw = decoded['starsByLevel'] as Map<String, dynamic>? ?? const {};
    final stars = <String, int>{
      for (final entry in starsRaw.entries)
        entry.key: (entry.value as num).toInt(),
    };
    return PlayerProgress(
      gameId: decoded['gameId'] as String? ?? gameId,
      bestScore: (decoded['bestScore'] as num?)?.toInt() ?? 0,
      completedLevels: levels,
      starsByLevel: stars,
    );
  }
}
