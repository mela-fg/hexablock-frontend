import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/providers.dart';
import '../../l10n/app_strings.dart';
import '../theme/app_theme.dart';
import 'hexa_lines_screen.dart';
import 'hexa_merge_screen.dart';
import 'settings_screen.dart';

/// Home screen selector linking all four HexaBlock variants and Settings.
final class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(ref.watch(appLanguageProvider));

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
            tooltip: strings.settings,
            icon: const Icon(Icons.settings, color: AppPalette.electricCyan),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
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
                Text(
                  strings.subtitle,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: AppPalette.softWhite,
                        fontWeight: FontWeight.w800,
                      ),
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
          const SizedBox(height: 18),
          _VariantCard(
            title: strings.hexaLinesTitle,
            subtitle: strings.hexaLinesDesc,
            badge: strings.playLabel,
            icon: Icons.hexagon_outlined,
            accentColor: AppPalette.variantAccent('hexa-lines'),
            enabled: true,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const HexaLinesScreen()),
            ),
          ),
          _VariantCard(
            title: strings.hexaMergeTitle,
            subtitle: strings.hexaMergeDesc,
            badge: strings.playLabel,
            icon: Icons.merge_type,
            accentColor: AppPalette.variantAccent('hexa-merge'),
            enabled: true,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const HexaMergeScreen()),
            ),
          ),
          _VariantCard(
            title: strings.hexaFitTitle,
            subtitle: strings.hexaFitDesc,
            badge: strings.comingSoon,
            icon: Icons.extension_outlined,
            accentColor: AppPalette.variantAccent('hexa-fit'),
            enabled: false,
          ),
          _VariantCard(
            title: strings.hexaSortTitle,
            subtitle: strings.hexaSortDesc,
            badge: strings.comingSoon,
            icon: Icons.layers_outlined,
            accentColor: AppPalette.variantAccent('hexa-sort'),
            enabled: false,
          ),
        ],
      ),
    );
  }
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
