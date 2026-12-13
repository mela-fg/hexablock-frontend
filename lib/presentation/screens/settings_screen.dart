import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/ports/i_audio_service.dart';
import '../../config/providers.dart';
import '../../l10n/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/arcade_backdrop.dart';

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
      body: ArcadeBackdrop(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(
                      Icons.language,
                      color: AppPalette.electricCyan,
                    ),
                    title: Text(
                      strings.languageLabel,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    trailing: SegmentedButton<AppLanguage>(
                      segments: const [
                        ButtonSegment(value: AppLanguage.en, label: Text('EN')),
                        ButtonSegment(value: AppLanguage.es, label: Text('ES')),
                      ],
                      selected: {language},
                      onSelectionChanged: (selection) {
                        ref
                            .read(audioServiceProvider)
                            .playEffect(AudioEffectIds.uiClick);
                        ref.read(appLanguageProvider.notifier).state =
                            selection.first;
                      },
                    ),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: Icon(
                      muted ? Icons.volume_off : Icons.volume_up,
                      color: AppPalette.hotPink,
                    ),
                    title: Text(
                      strings.audioMutedLabel,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(strings.audioMutedHint),
                    value: muted,
                    onChanged: (value) async {
                      ref.read(audioMutedProvider.notifier).state = value;
                      final audio = ref.read(audioServiceProvider);
                      await audio.setMuted(value);
                      if (!value) {
                        await audio.playEffect(AudioEffectIds.uiClick);
                        await audio.startMusic();
                      }
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
