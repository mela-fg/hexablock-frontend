import 'package:flutter/material.dart';

import '../../l10n/app_strings.dart';

/// Shared compact metric badge used in variant HUD headers.
final class GameHudChip extends StatelessWidget {
  const GameHudChip({
    super.key,
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall,
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
        ],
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
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => AlertDialog(
      title: Text(won ? strings.victoryTitle : strings.gameOverTitle),
      content: Text(
        '${won ? strings.victoryMessage : strings.gameOverMessage}\n'
        '${strings.score}: $score',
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
