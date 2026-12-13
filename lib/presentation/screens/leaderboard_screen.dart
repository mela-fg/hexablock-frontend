import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/models/leaderboard_entry.dart';
import '../../application/ports/i_audio_service.dart';
import '../../config/providers.dart';
import '../../l10n/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/arcade_backdrop.dart';

/// Global & per-level leaderboard screen wired to [GetLeaderboardUseCase]
/// (`FR-048`, `UC-053`).
final class LeaderboardScreen extends ConsumerStatefulWidget {
  const LeaderboardScreen({
    super.key,
    this.initialGameId = 'hexa-lines',
  });

  final String initialGameId;

  @override
  ConsumerState<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends ConsumerState<LeaderboardScreen> {
  static const List<String> _variantIds = [
    'hexa-lines',
    'hexa-fit',
    'hexa-sort',
    'hexa-merge',
  ];

  late String _selectedGameId;
  String? _selectedLevelId;

  @override
  void initState() {
    super.initState();
    _selectedGameId = widget.initialGameId;
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref.watch(appLanguageProvider));
    final accent = AppPalette.variantAccent(_selectedGameId);
    final query = (gameId: _selectedGameId, levelId: _selectedLevelId);
    final entriesAsync = ref.watch(leaderboardEntriesProvider(query));
    final levelIds = _levelIdsForVariant(_selectedGameId);

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.leaderboard),
        actions: [
          IconButton(
            tooltip: strings.retry,
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref
                  .read(audioServiceProvider)
                  .playEffect(AudioEffectIds.uiClick);
              ref.invalidate(leaderboardEntriesProvider(query));
            },
          ),
        ],
      ),
      body: ArcadeBackdrop(
        child: Column(
          children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (final gameId in _variantIds)
                  ChoiceChip(
                    key: ValueKey('leaderboard-tab-$gameId'),
                    label: Text(_variantTitle(gameId, strings)),
                    selected: _selectedGameId == gameId,
                    selectedColor: AppPalette.variantAccent(gameId)
                        .withValues(alpha: 0.28),
                    onSelected: (_) {
                      ref
                          .read(audioServiceProvider)
                          .playEffect(AudioEffectIds.uiClick);
                      setState(() {
                        _selectedGameId = gameId;
                        _selectedLevelId = null;
                      });
                    },
                  ),
              ],
            ),
          ),
          if (levelIds.isNotEmpty)
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(strings.allLevels),
                      selected: _selectedLevelId == null,
                      onSelected: (_) {
                        ref
                            .read(audioServiceProvider)
                            .playEffect(AudioEffectIds.uiClick);
                        setState(() => _selectedLevelId = null);
                      },
                    ),
                  ),
                  for (final levelId in levelIds)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        key: ValueKey('leaderboard-level-$levelId'),
                        label: Text(levelId),
                        selected: _selectedLevelId == levelId,
                        onSelected: (_) {
                          ref
                              .read(audioServiceProvider)
                              .playEffect(AudioEffectIds.uiClick);
                          setState(() => _selectedLevelId = levelId);
                        },
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Expanded(
            child: entriesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        strings.leaderboardLoadError,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () {
                          ref
                              .read(audioServiceProvider)
                              .playEffect(AudioEffectIds.uiClick);
                          ref.invalidate(leaderboardEntriesProvider(query));
                        },
                        icon: const Icon(Icons.refresh),
                        label: Text(strings.retry),
                      ),
                    ],
                  ),
                ),
              ),
              data: (entries) {
                if (entries.isEmpty) {
                  return Center(
                    child: Text(
                      strings.emptyLeaderboard,
                      style: TextStyle(
                        color: AppPalette.softWhite.withValues(alpha: 0.72),
                      ),
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                  itemCount: entries.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, index) => _LeaderboardRowCard(
                    entry: entries[index],
                    accentColor: accent,
                    pointsLabel: strings.pointsLabel,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    ),
    );
  }

  List<String> _levelIdsForVariant(String gameId) {
    if (gameId == 'hexa-fit') {
      return ref
              .watch(fitLevelsProvider)
              .valueOrNull
              ?.map((level) => level.levelId)
              .toList() ??
          const [];
    }
    if (gameId == 'hexa-sort') {
      return ref
              .watch(sortLevelsProvider)
              .valueOrNull
              ?.map((level) => level.levelId)
              .toList() ??
          const [];
    }
    return const [];
  }

  static String _variantTitle(String gameId, AppStrings strings) =>
      switch (gameId) {
        'hexa-lines' => strings.hexaLinesTitle,
        'hexa-fit' => strings.hexaFitTitle,
        'hexa-sort' => strings.hexaSortTitle,
        'hexa-merge' => strings.hexaMergeTitle,
        _ => gameId,
      };
}

final class _LeaderboardRowCard extends StatelessWidget {
  const _LeaderboardRowCard({
    required this.entry,
    required this.accentColor,
    required this.pointsLabel,
  });

  final LeaderboardEntry entry;
  final Color accentColor;
  final String pointsLabel;

  @override
  Widget build(BuildContext context) {
    final badgeColor = switch (entry.rank) {
      1 => AppPalette.neonYellow,
      2 => AppPalette.electricCyan,
      3 => AppPalette.hotPink,
      _ => accentColor.withValues(alpha: 0.75),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppPalette.surfaceCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: badgeColor.withValues(alpha: entry.rank <= 3 ? 0.7 : 0.35),
          width: entry.rank <= 3 ? 1.4 : 1.0,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '#${entry.rank}',
              style: TextStyle(
                color: badgeColor,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.displayName,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppPalette.softWhite,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (entry.levelId != null)
                  Text(
                    entry.levelId!,
                    style: TextStyle(
                      color: AppPalette.softWhite.withValues(alpha: 0.65),
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ),
          Text(
            '${entry.score} $pointsLabel',
            style: TextStyle(
              color: badgeColor,
              fontWeight: FontWeight.w800,
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }
}
