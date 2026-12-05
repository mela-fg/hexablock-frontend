import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/providers.dart';
import '../../l10n/app_strings.dart';

/// Settings screen providing language selection (`en`/`es`) and audio mute.
final class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(appLanguageProvider);
    final muted = ref.watch(audioMutedProvider);
    final strings = AppStrings.of(language);

    return Scaffold(
      appBar: AppBar(title: Text(strings.settings)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ListTile(
            leading: const Icon(Icons.language),
            title: Text(strings.languageLabel),
            trailing: SegmentedButton<AppLanguage>(
              segments: const [
                ButtonSegment(value: AppLanguage.en, label: Text('EN')),
                ButtonSegment(value: AppLanguage.es, label: Text('ES')),
              ],
              selected: {language},
              onSelectionChanged: (selection) {
                ref.read(appLanguageProvider.notifier).state = selection.first;
              },
            ),
          ),
          const Divider(),
          SwitchListTile(
            secondary: Icon(muted ? Icons.volume_off : Icons.volume_up),
            title: Text(strings.audioMutedLabel),
            subtitle: Text(strings.audioMutedHint),
            value: muted,
            onChanged: (value) {
              ref.read(audioMutedProvider.notifier).state = value;
            },
          ),
        ],
      ),
    );
  }
}
