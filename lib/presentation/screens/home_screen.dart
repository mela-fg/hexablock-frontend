import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/providers.dart';
import '../../l10n/app_strings.dart';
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
        title: Text(strings.appTitle),
        actions: [
          IconButton(
            tooltip: strings.settings,
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            strings.subtitle,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),
          _VariantCard(
            title: strings.hexaLinesTitle,
            subtitle: strings.hexaLinesDesc,
            badge: strings.playLabel,
            icon: Icons.hexagon_outlined,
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
            enabled: false,
          ),
          _VariantCard(
            title: strings.hexaSortTitle,
            subtitle: strings.hexaSortDesc,
            badge: strings.comingSoon,
            icon: Icons.layers_outlined,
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
    required this.enabled,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final String badge;
  final IconData icon;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(icon, size: 32),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('$subtitle\n$badge'),
        isThreeLine: true,
        trailing: Icon(enabled ? Icons.play_arrow : Icons.hourglass_bottom),
        onTap: onTap,
      ),
    );
  }
}
