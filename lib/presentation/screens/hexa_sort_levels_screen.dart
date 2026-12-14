import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/ports/i_audio_service.dart';
import '../../config/providers.dart';
import '../../domain/levels/level_definition.dart';
import '../../domain/variants/hexa_sort/color_stack.dart';
import '../../l10n/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/arcade_backdrop.dart';
import 'hexa_sort_screen.dart';

/// Level selector for Hexa Sort showing earned stars and locked levels (`FR-037`, `FR-039`).
final class HexaSortLevelsScreen extends ConsumerWidget {
  const HexaSortLevelsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(appLanguageProvider);
    final strings = AppStrings.of(language);
    final levelsAsync = ref.watch(sortLevelsProvider);
    final progressAsync = ref.watch(sortProgressProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('${strings.hexaSortTitle} · ${strings.levels}'),
      ),
      body: ArcadeBackdrop(
        child: levelsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Text(
            '$error',
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
        data: (levels) {
          final progress = progressAsync.valueOrNull;
          final completed = progress?.completedLevels ?? const <String>{};
          final starsByLevel = progress?.starsByLevel ?? const <String, int>{};
          final totalStars = starsByLevel.values.fold<int>(0, (a, b) => a + b);
          final maxStars = levels.length * 3;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppPalette.midnightPurple, AppPalette.surfaceCard],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppPalette.electricCyan.withValues(alpha: 0.55),
                    width: 1.4,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.hexaSortTitle,
                          style:
                              Theme.of(context).textTheme.titleLarge?.copyWith(
                                    color: AppPalette.electricCyan,
                                    fontWeight: FontWeight.w800,
                                  ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${completed.length} / ${levels.length} ${strings.levels}',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: AppPalette.softWhite
                                        .withValues(alpha: 0.8),
                                  ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          color: AppPalette.neonYellow,
                          size: 24,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '$totalStars / $maxStars',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: AppPalette.softWhite,
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: levels.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.88,
                ),
                itemBuilder: (context, index) {
                  final level = levels[index];
                  final isCompleted = completed.contains(level.levelId);
                  final previousCompleted = index == 0 ||
                      completed.contains(levels[index - 1].levelId);
                  final isUnlocked = isCompleted || previousCompleted;
                  final stars = starsByLevel[level.levelId] ?? 0;
                  final targetGoals = (level.goals['targetGoals'] as int?) ?? 3;

                  return _SortLevelTileCard(
                    index: index + 1,
                    level: level,
                    title: _localizedTitle(level, language),
                    targetGoals: targetGoals,
                    stars: stars,
                    unlocked: isUnlocked,
                    completed: isCompleted,
                    lockedTooltip: strings.lockedLabel,
                    goalsLabel: strings.goals,
                    onTap: isUnlocked
                        ? () async {
                            final audio = ref.read(audioServiceProvider);
                            await audio.playEffect(AudioEffectIds.uiClick);
                            await audio.startMusic();
                            if (!context.mounted) return;
                            await Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => HexaSortScreen(
                                  levelId: level.levelId,
                                  allLevelIds: [
                                    for (final item in levels) item.levelId,
                                  ],
                                ),
                              ),
                            );
                            ref.invalidate(sortProgressProvider);
                          }
                        : () => ref
                            .read(audioServiceProvider)
                            .playEffect(AudioEffectIds.moveRejected),
                  );
                },
              ),
            ],
          );
        },
      ),
    ),
    );
  }

  static String _localizedTitle(
    LevelDefinition<ColorStack> level,
    AppLanguage language,
  ) {
    final key = language == AppLanguage.es ? 'titleEs' : 'titleEn';
    return (level.goals[key] as String?) ?? level.levelId;
  }
}

final class _SortLevelTileCard extends StatelessWidget {
  const _SortLevelTileCard({
    required this.index,
    required this.level,
    required this.title,
    required this.targetGoals,
    required this.stars,
    required this.unlocked,
    required this.completed,
    required this.lockedTooltip,
    required this.goalsLabel,
    this.onTap,
  });

  final int index;
  final LevelDefinition<ColorStack> level;
  final String title;
  final int targetGoals;
  final int stars;
  final bool unlocked;
  final bool completed;
  final String lockedTooltip;
  final String goalsLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final accent = completed
        ? AppPalette.neonMint
        : unlocked
            ? AppPalette.electricCyan
            : AppPalette.emptyHexBorder;

    return Tooltip(
      message: unlocked ? '$title · $targetGoals $goalsLabel' : lockedTooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: ValueKey('sort-level-card-${level.levelId}'),
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppPalette.surfaceCard,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: accent.withValues(alpha: unlocked ? 0.75 : 0.4),
                width: unlocked ? 1.5 : 1.0,
              ),
              boxShadow: unlocked
                  ? [
                      BoxShadow(
                        color: accent.withValues(alpha: 0.14),
                        blurRadius: 10,
                      ),
                    ]
                  : const [],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (!unlocked)
                  Icon(
                    Icons.lock_outline_rounded,
                    color: AppPalette.softWhite.withValues(alpha: 0.45),
                    size: 24,
                  )
                else
                  Text(
                    '$index',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: accent,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                const SizedBox(height: 2),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppPalette.softWhite.withValues(
                          alpha: unlocked ? 0.9 : 0.45,
                        ),
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$targetGoals $goalsLabel',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontSize: 10,
                        color: accent.withValues(alpha: unlocked ? 0.85 : 0.4),
                      ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 1; i <= 3; i++)
                      Icon(
                        i <= stars
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        size: 15,
                        color: i <= stars
                            ? AppPalette.neonYellow
                            : AppPalette.softWhite.withValues(alpha: 0.3),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
