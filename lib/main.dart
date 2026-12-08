import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'config/providers.dart';
import 'l10n/app_strings.dart';
import 'presentation/screens/home_screen.dart';
import 'presentation/theme/app_theme.dart';

void main() {
  runApp(const ProviderScope(child: HexaBlockApp()));
}

/// Root Material application shell configured with Riverpod DI and bilingual UI.
final class HexaBlockApp extends ConsumerWidget {
  const HexaBlockApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(ref.watch(appLanguageProvider));

    return MaterialApp(
      title: strings.appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkSynthwave(),
      home: const HomeScreen(),
    );
  }
}
