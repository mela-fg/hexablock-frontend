import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'config/providers.dart';
import 'l10n/app_strings.dart';
import 'presentation/screens/home_screen.dart';
import 'presentation/screens/title_screen.dart';
import 'presentation/theme/app_theme.dart';

void main() {
  runApp(const ProviderScope(child: HexaBlockApp()));
}

/// Root Material application shell configured with Riverpod DI, bilingual UI,
/// and app-lifecycle management for Synthwave background music.
final class HexaBlockApp extends ConsumerStatefulWidget {
  const HexaBlockApp({
    super.key,
    this.showTitleScreen = true,
  });

  final bool showTitleScreen;

  @override
  ConsumerState<HexaBlockApp> createState() => _HexaBlockAppState();
}

class _HexaBlockAppState extends ConsumerState<HexaBlockApp>
    with WidgetsBindingObserver {
  bool _resumeMusicOnForeground = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final audio = ref.read(audioServiceProvider);
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      if (audio.isMusicPlaying) {
        _resumeMusicOnForeground = true;
        audio.stopMusic();
      }
    } else if (state == AppLifecycleState.resumed) {
      if (_resumeMusicOnForeground && !ref.read(audioMutedProvider)) {
        _resumeMusicOnForeground = false;
        audio.startMusic();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref.watch(appLanguageProvider));
    // Trigger non-blocking startup level refresh from backend (offline-first).
    ref.watch(levelCatalogRefreshProvider);

    return MaterialApp(
      title: strings.appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkSynthwave(),
      home: widget.showTitleScreen ? const TitleScreen() : const HomeScreen(),
    );
  }
}
