import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/ports/i_audio_service.dart';
import '../../config/providers.dart';
import '../../l10n/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/arcade_backdrop.dart';
import 'auth_screen.dart';
import 'hexa_fit_levels_screen.dart';
import 'hexa_lines_screen.dart';
import 'hexa_merge_screen.dart';
import 'hexa_sort_levels_screen.dart';
import 'leaderboard_screen.dart';
import 'settings_screen.dart';

/// Home screen selector linking all four HexaBlock variants and Settings.
final class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(ref.watch(appLanguageProvider));
    final variants = ref.watch(availableVariantsProvider);
    final selectVariant = ref.watch(selectVariantUseCaseProvider);
    final authState = ref.watch(authViewModelProvider);
    final session = authState.session;

    Future<void> onSelectVariant(String gameId) async {
      final audio = ref.read(audioServiceProvider);
      await audio.playEffect(AudioEffectIds.uiClick);
      await audio.startMusic();
      final selected = await selectVariant.execute(gameId);
      if (!context.mounted) return;
      final destination = _screenForVariant(selected.gameId);
      if (destination == null) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => destination),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Icon(Icons.hexagon_rounded, color: AppPalette.electricCyan),
            const SizedBox(width: 8),
            Text(
              strings.appTitle,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: strings.leaderboard,
            icon: const Icon(
              Icons.leaderboard_rounded,
              color: AppPalette.neonYellow,
            ),
            onPressed: () {
              final audio = ref.read(audioServiceProvider);
              audio.playEffect(AudioEffectIds.uiClick);
              audio.startMusic();
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const LeaderboardScreen(),
                ),
              );
            },
          ),
          IconButton(
            tooltip: strings.account,
            icon: Icon(
              session != null
                  ? Icons.person_rounded
                  : Icons.person_outline_rounded,
              color: session != null
                  ? AppPalette.neonMint
                  : AppPalette.hotPink,
            ),
            onPressed: () {
              final audio = ref.read(audioServiceProvider);
              audio.playEffect(AudioEffectIds.uiClick);
              audio.startMusic();
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const AuthScreen()),
              );
            },
          ),
          IconButton(
            tooltip: strings.settings,
            icon: const Icon(Icons.settings, color: AppPalette.electricCyan),
            onPressed: () {
              final audio = ref.read(audioServiceProvider);
              audio.playEffect(AudioEffectIds.uiClick);
              audio.startMusic();
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: ArcadeBackdrop(
        intensity: ArcadeBackdropIntensity.full,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  AppPalette.midnightPurple,
                  AppPalette.surfaceCard,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: AppPalette.hotPink.withValues(alpha: 0.55),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppPalette.laserPurple.withValues(alpha: 0.25),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        strings.subtitle,
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(
                              color: AppPalette.softWhite,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      key: const ValueKey('home-auth-pill'),
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const AuthScreen(),
                        ),
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: (session != null
                                  ? AppPalette.neonMint
                                  : AppPalette.hotPink)
                              .withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: (session != null
                                    ? AppPalette.neonMint
                                    : AppPalette.hotPink)
                                .withValues(alpha: 0.5),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              session != null
                                  ? Icons.verified_user_rounded
                                  : Icons.person_outline_rounded,
                              size: 14,
                              color: session != null
                                  ? AppPalette.neonMint
                                  : AppPalette.hotPink,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              session == null
                                  ? strings.guestMode
                                  : session.username ?? strings.account,
                              style: TextStyle(
                                color: session != null
                                    ? AppPalette.neonMint
                                    : AppPalette.softWhite,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Hexa Lines · Hexa Fit · Hexa Sort · Hexa Merge',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppPalette.electricCyan,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          for (final variant in variants)
            _VariantCard(
              title: _titleForVariant(variant.gameId, strings),
              subtitle: _descriptionForVariant(variant.gameId, strings),
              badge: variant.enabled ? strings.playLabel : strings.comingSoon,
              icon: _iconForVariant(variant.gameId),
              accentColor: AppPalette.variantAccent(variant.gameId),
              enabled: variant.enabled,
              onTap: variant.enabled
                  ? () => onSelectVariant(variant.gameId)
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  static Widget? _screenForVariant(String gameId) => switch (gameId) {
        'hexa-lines' => const HexaLinesScreen(),
        'hexa-fit' => const HexaFitLevelsScreen(),
        'hexa-sort' => const HexaSortLevelsScreen(),
        'hexa-merge' => const HexaMergeScreen(),
        _ => null,
      };

  static String _titleForVariant(String gameId, AppStrings strings) =>
      switch (gameId) {
        'hexa-lines' => strings.hexaLinesTitle,
        'hexa-merge' => strings.hexaMergeTitle,
        'hexa-fit' => strings.hexaFitTitle,
        'hexa-sort' => strings.hexaSortTitle,
        _ => gameId,
      };

  static String _descriptionForVariant(String gameId, AppStrings strings) =>
      switch (gameId) {
        'hexa-lines' => strings.hexaLinesDesc,
        'hexa-merge' => strings.hexaMergeDesc,
        'hexa-fit' => strings.hexaFitDesc,
        'hexa-sort' => strings.hexaSortDesc,
        _ => '',
      };

  static IconData _iconForVariant(String gameId) => switch (gameId) {
        'hexa-lines' => Icons.hexagon_outlined,
        'hexa-merge' => Icons.merge_type,
        'hexa-fit' => Icons.extension_outlined,
        'hexa-sort' => Icons.layers_outlined,
        _ => Icons.hexagon_rounded,
      };
}

final class _VariantCard extends StatelessWidget {
  const _VariantCard({
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.icon,
    required this.accentColor,
    required this.enabled,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final String badge;
  final IconData icon;
  final Color accentColor;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final borderColor = enabled
        ? accentColor.withValues(alpha: 0.65)
        : AppPalette.emptyHexBorder;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppPalette.surfaceCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: enabled ? 1.6 : 1.0),
        boxShadow: enabled
            ? [
                BoxShadow(
                  color: accentColor.withValues(alpha: 0.16),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ]
            : const [],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: enabled ? 0.16 : 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: accentColor.withValues(alpha: enabled ? 0.7 : 0.25),
                    ),
                  ),
                  child: Icon(
                    icon,
                    size: 28,
                    color: enabled
                        ? accentColor
                        : accentColor.withValues(alpha: 0.55),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: AppPalette.softWhite,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: AppPalette.softWhite.withValues(alpha: 0.78),
                          fontSize: 12.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: accentColor.withValues(
                            alpha: enabled ? 0.2 : 0.08,
                          ),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          badge,
                          style: TextStyle(
                            color: enabled
                                ? accentColor
                                : AppPalette.softWhite.withValues(alpha: 0.65),
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  enabled ? Icons.play_arrow_rounded : Icons.hourglass_bottom,
                  color: enabled
                      ? accentColor
                      : AppPalette.softWhite.withValues(alpha: 0.45),
                  size: 28,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
