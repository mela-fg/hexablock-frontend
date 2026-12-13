import 'package:flutter/material.dart';

import '../../l10n/app_strings.dart';
import '../theme/app_theme.dart';

/// Shared compact metric badge used in variant HUD headers.
final class GameHudChip extends StatelessWidget {
  const GameHudChip({
    super.key,
    required this.label,
    required this.value,
    this.accentColor = AppPalette.electricCyan,
  });

  final String label;
  final String value;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: AppPalette.midnightPurple,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.5),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: 0.14),
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label.toUpperCase(),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: accentColor,
                  letterSpacing: 0.8,
                  fontWeight: FontWeight.w600,
                ),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppPalette.softWhite,
                  fontWeight: FontWeight.bold,
                ),
          ),
        ],
      ),
    );
  }
}

/// Shared pause overlay displayed over the board while a session is paused.
final class GamePauseOverlay extends StatelessWidget {
  const GamePauseOverlay({
    super.key,
    required this.strings,
    required this.accentColor,
    required this.onResume,
  });

  final AppStrings strings;
  final Color accentColor;
  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppPalette.deepNavy.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              strings.pausedMessage,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: accentColor,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: onResume,
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(strings.resume),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shared Victory / Game Over modal dialog reused across variants.
Future<void> showGameEndDialog({
  required BuildContext context,
  required AppStrings strings,
  required bool won,
  required int score,
  required VoidCallback onRetry,
}) {
  final accent = won ? AppPalette.neonYellow : AppPalette.hotPink;

  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => AlertDialog(
      icon: Icon(
        won ? Icons.emoji_events_rounded : Icons.replay_circle_filled_rounded,
        color: accent,
        size: 40,
      ),
      title: Text(
        won ? strings.victoryTitle : strings.gameOverTitle,
        style: TextStyle(
          color: accent,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: Text(
        '${won ? strings.victoryMessage : strings.gameOverMessage}\n'
        '${strings.score}: $score',
        textAlign: TextAlign.center,
        style: const TextStyle(color: AppPalette.softWhite),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(dialogContext).pop();
            Navigator.of(context).pop();
          },
          child: Text(strings.backToMenu),
        ),
        FilledButton(
          onPressed: () {
            Navigator.of(dialogContext).pop();
            onRetry();
          },
          child: Text(strings.retry),
        ),
      ],
    ),
  );
}
