import 'package:flutter/material.dart';

import '../../l10n/app_strings.dart';
import '../theme/app_theme.dart';

/// Shared compact arcade metric badge with tabular digits used in HUD headers.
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
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppPalette.surfaceCard,
            AppPalette.midnightPurple,
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.65),
          width: 1.3,
        ),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: 0.18),
            blurRadius: 12,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 24,
            height: 2.5,
            margin: const EdgeInsets.only(bottom: 4),
            decoration: BoxDecoration(
              color: accentColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Text(
            label.toUpperCase(),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: accentColor,
                  letterSpacing: 0.9,
                  fontWeight: FontWeight.w700,
                ),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppPalette.softWhite,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// Shared Synthwave arcade cabinet frame surrounding every game board.
final class ArcadeBoardFrame extends StatelessWidget {
  const ArcadeBoardFrame({
    super.key,
    required this.accentColor,
    required this.child,
  });

  final Color accentColor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppPalette.midnightPurple,
            AppPalette.deepNavy,
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.72),
          width: 1.8,
        ),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: 0.22),
            blurRadius: 22,
            spreadRadius: 1,
          ),
          BoxShadow(
            color: AppPalette.laserPurple.withValues(alpha: 0.14),
            blurRadius: 32,
          ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: AppPalette.softWhite.withValues(alpha: 0.08),
          ),
        ),
        child: Stack(
          children: [
            child,
            Positioned(
              top: 8,
              left: 8,
              child: _CornerLed(color: accentColor),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: _CornerLed(color: accentColor),
            ),
            Positioned(
              bottom: 8,
              left: 8,
              child: _CornerLed(color: accentColor),
            ),
            Positioned(
              bottom: 8,
              right: 8,
              child: _CornerLed(color: accentColor),
            ),
          ],
        ),
      ),
    );
  }
}

final class _CornerLed extends StatelessWidget {
  const _CornerLed({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: 6,
        height: 6,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.85),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.65),
              blurRadius: 6,
            ),
          ],
        ),
      ),
    );
  }
}

/// Finite animated floating neon callout displayed briefly on combos/merges/clears.
final class ArcadeCalloutOverlay extends StatefulWidget {
  const ArcadeCalloutOverlay({
    super.key,
    required this.calloutId,
    required this.text,
    this.accentColor = AppPalette.neonYellow,
  });

  final int calloutId;
  final String? text;
  final Color accentColor;

  @override
  State<ArcadeCalloutOverlay> createState() => _ArcadeCalloutOverlayState();
}

class _ArcadeCalloutOverlayState extends State<ArcadeCalloutOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
      value: widget.calloutId > 0 ? 0.0 : 1.0,
    );
    if (widget.calloutId > 0 && widget.text != null) {
      _controller.forward(from: 0.0);
    }
  }

  @override
  void didUpdateWidget(covariant ArcadeCalloutOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.calloutId != oldWidget.calloutId &&
        widget.text != null &&
        widget.calloutId > 0) {
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.text;
    if (label == null || label.isEmpty || widget.calloutId <= 0) {
      return const SizedBox.shrink();
    }

    return IgnorePointer(
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.only(top: 14),
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              if (_controller.isCompleted) {
                return const SizedBox.shrink();
              }
              final t = _controller.value;
              final opacity = t < 0.2
                  ? (t / 0.2)
                  : (t > 0.65 ? (1.0 - t) / 0.35 : 1.0);
              final dy = -26.0 * Curves.easeOutCubic.transform(t);
              final scale = t < 0.18
                  ? 0.72 + 0.38 * (t / 0.18)
                  : 1.05 - 0.05 * ((t - 0.18) / 0.82);

              return Opacity(
                opacity: opacity.clamp(0.0, 1.0),
                child: Transform.translate(
                  offset: Offset(0, dy),
                  child: Transform.scale(scale: scale, child: child),
                ),
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: AppPalette.midnightPurple.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: widget.accentColor, width: 1.6),
                boxShadow: [
                  BoxShadow(
                    color: widget.accentColor.withValues(alpha: 0.45),
                    blurRadius: 16,
                  ),
                ],
              ),
              child: Text(
                label,
                style: TextStyle(
                  color: widget.accentColor,
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                  letterSpacing: 1.1,
                ),
              ),
            ),
          ),
        ),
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
        color: AppPalette.deepNavy.withValues(alpha: 0.84),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.45),
        ),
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
